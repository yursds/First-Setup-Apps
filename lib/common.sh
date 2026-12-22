#!/bin/bash
# Functions shared by all the scripts of this repository
# shellcheck disable=SC2034 # variables are used by the scripts that source this file

RED='\033[0;31m'
YELLOW='\033[33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

APPS_LIST="$ROOT/apt_apps.txt"
EXTENSIONS_LIST="$ROOT/gnome/extensions.txt"
SETTINGS="$ROOT/gnome/settings.ini"
BMW_PROFILE="$ROOT/gnome/burn-my-windows.conf"
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/first-setup-gnome"

info() { echo -e "${GREEN}$*${NC}"; }
warn() { echo -e "${YELLOW}$*${NC}"; }
error() { echo -e "${RED}$*${NC}" >&2; }
fail() { error "$*"; exit 1; }

# --- LISTS ---

# Print a list file as "id<TAB>description<TAB>category<TAB>link" lines
read_list() {
    awk '
        /^[ \t]*$/ { next }
        /^#/ { sub(/^#[ \t]*/, ""); category = $0; next }
        {
            i = index($0, ":")
            id = substr($0, 1, i - 1); text = substr($0, i + 1); link = ""
            i = index(text, " | ")
            if (i) { link = substr(text, i + 3); text = substr(text, 1, i - 1) }
            gsub(/^[ \t]+|[ \t]+$/, "", id); gsub(/^[ \t]+|[ \t]+$/, "", text)
            printf "%s\t%s\t%s\t%s\n", id, text, category, link
        }
    ' "$1"
}

# Print an ini file as "/dconf/path/key<TAB>value" lines
ini_to_tsv() {
    awk '
        /^\[.*\]$/ { section = substr($0, 2, length($0) - 2); next }
        /^[^#=]+=/ { i = index($0, "="); printf "/%s/%s\t%s\n", section, substr($0, 1, i - 1), substr($0, i + 1) }
    ' "$1"
}

# --- WINDOWS ---

has_gui() {
    [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]] && command -v zenity > /dev/null
}

# Show a window, hiding the warnings that GTK prints in the terminal
ui() { zenity "$@" 2> /dev/null; }

# Make text safe for the windows that support markup
escape() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' <<< "$1"; }

# Menu: ui_menu "title", prints the chosen id. Input lines: id, action (separated by a tab)
ui_menu() {
    local id action rows=()
    while IFS=$'\t' read -r id action; do rows+=("$id" "$action"); done
    ui --list --title="$1" --text="" --width=420 --height=330 \
        --column="id" --column="What do you want to do?" --hide-column=1 --print-column=1 \
        --ok-label="Open" --cancel-label="Quit" "${rows[@]}"
}

# List with ticks: ui_choose "title" "text", prints the chosen ids.
# Input lines: id, ticked (0/1), available (0/1), name, description, status (separated by tabs).
# The status is last because "read" drops empty fields in the middle.
# Rows that are not available go to the end and are ignored if ticked.
ui_choose() {
    local id ticked available name status what rows=() last=() selected chosen
    local -A usable
    while IFS=$'\t' read -r id ticked available name what status; do
        [[ $ticked == 1 ]] && ticked=TRUE || ticked=FALSE
        if [[ $available == 1 ]]; then
            usable[$id]=1
            rows+=("$ticked" "$id" "$name" "$status" "$what")
        else
            last+=("$ticked" "$id" "$name" "$status" "$what")
        fi
    done
    while true; do
        selected="$(ui --list --checklist --title="$1" --text="$(escape "$2")" --width=740 --height=520 \
            --column=" " --column="id" --column="Name" --column="Status" --column="What it does" \
            --hide-column=2 --print-column=2 --separator=$'\n' \
            --ok-label="Continue" --cancel-label="Back" "${rows[@]}" "${last[@]}")" || return 1
        chosen=''
        while read -r id; do
            [[ -z $id || -z ${usable[$id]:-} ]] || chosen+="$id"$'\n'
        done <<< "$selected"
        [[ -z $chosen ]] || { printf '%s' "$chosen"; return 0; }
        ui_message "$1" "Nothing new selected."
    done
}

# Print the lines $1 for ui_choose with only the ids $2 ticked, to keep the choice when going back
keep_ticks() {
    awk -F '\t' -v OFS='\t' -v ids="$2" '
        BEGIN { n = split(ids, list, "\n"); for (i = 1; i <= n; i++) ticked[list[i]] = 1 }
        { $2 = ($1 in ticked) ? 1 : 0; print }' <<< "${1%$'\n'}"
}

# Text with two buttons: ui_confirm "title" "text" "button"
ui_confirm() {
    ui --text-info --title="$1" --width=480 --height=380 --ok-label="$3" --cancel-label="Back" <<< "$2"
}

# Text with one button: ui_message "title" "text"
ui_message() {
    ui --info --title="$1" --width=420 --text="$(escape "$2")" > /dev/null || true
}

# Progress window: progress_start "title", then progress PERCENT "text", then progress_end
PROGRESS_FD=''
progress_start() {
    has_gui || return 0
    exec {PROGRESS_FD}> >(ui --progress --title="$1" --width=460 --auto-close --no-cancel --text="Starting...")
}
progress() {
    [[ -n $PROGRESS_FD ]] || return 0
    # The window may have been closed: keep working without it
    (trap '' PIPE; printf '%s\n# %s\n' "$1" "$(escape "$2")" >&"$PROGRESS_FD") 2> /dev/null || true
}
progress_end() {
    [[ -n $PROGRESS_FD ]] || return 0
    progress 100 "Done"
    exec {PROGRESS_FD}>&-
    PROGRESS_FD=''
}

# --- APT ---

is_app_installed() {
    [[ $(dpkg-query -W -f='${db:Status-Status}' "$1" 2> /dev/null) == installed ]]
}

# Print the applications, among the given ones, that are already here:
# from apt, Flatpak, Snap or installed by hand
present_apps() {
    local id flatpaks
    flatpaks="$(flatpak list --app --columns=application 2> /dev/null | tr '[:upper:]' '[:lower:]' | sed 's/.*\.//' || true)"
    for id in "$@"; do
        if is_app_installed "$id" || command -v "$id" > /dev/null || [[ -d /snap/$id ]] \
            || grep -qxF "$id" <<< "$flatpaks"; then
            echo "$id"
        fi
    done
}

# Print the applications, among the given ones, that apt can install. One request for all: it is slow.
available_apps() {
    LC_ALL=C apt-cache policy "$@" 2> /dev/null | awk '
        /^[^ ]/ { name = $1; sub(/:$/, "", name) }
        /Candidate:/ && $2 != "(none)" { print name }'
}

# Ask before installing the packages this program needs: install_tools package...
install_tools() {
    local answer
    if has_gui; then
        ui --question --title="First Setup" --width=420 --ok-label="Install" --cancel-label="Cancel" \
            --text="These tools are needed to continue:"$'\n\n'"$*" || return 1
    else
        read -r -p "These tools are needed: $*. Install them? [y/N] " answer || return 1
        [[ $answer == [yY]* ]] || return 1
    fi
    ask_password && sudo apt-get install -y "$@"
}

# Ask for the password once, before opening the progress window
ask_password() {
    sudo -n true 2> /dev/null && return
    warn "Type your password here in the terminal:"
    sudo -v
}
