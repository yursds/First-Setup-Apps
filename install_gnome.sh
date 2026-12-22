#!/bin/bash
# Install the GNOME extensions, themes and settings stored in ./gnome
# Run with --help for the options.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=gnome/common.sh disable=SC1091
source "$ROOT/gnome/common.sh"

LIST="$ROOT/gnome/extensions.txt"
EGO='https://extensions.gnome.org'
USER_EXT="${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions"
SYSTEM_EXT='/usr/share/gnome-shell/extensions'
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/first-setup-gnome"

# Sweet follows the latest GNOME: older shells use the last version known to work
SWEET_OLD_REF='76991f09a6778aab9fb515e3525a28c8aeb9ee33'
SWEET_OLD_MAX=47

DRY_RUN=false
THEMES=true

usage() {
    cat <<'EOF'
Usage: ./install_gnome.sh [option]

  --dry-run         Check that everything is available, change nothing
  --no-themes       Skip the Sweet shell theme and the candy-icons icons
  --restore [FILE]  Put back the settings saved before the last run (or in FILE)
  --help            Show this message
EOF
}

# Write "/key<TAB>value" lines to dconf, an empty value resets the key
apply_tsv() {
    local key value
    while IFS=$'\t' read -r key value; do
        if [[ -n $value ]]; then dconf write "$key" "$value"; else dconf reset "$key"; fi
    done < "$1"
}

restore() {
    local file="${1:-}"
    if [[ -z $file ]]; then
        file="$(find "$BACKUP_DIR" -name '*.tsv' 2> /dev/null | sort | tail -n 1)"
    fi
    [[ -f $file ]] || fail "No backup found in $BACKUP_DIR"
    apply_tsv "$file"
    info "Restored $file"
    echo "Installed extensions and themes were not removed. Log out and back in to finish."
}

install_dependencies() {
    local missing=()
    command -v wget > /dev/null || missing+=(wget)
    command -v dconf > /dev/null || missing+=(dconf-cli)
    command -v glib-compile-schemas > /dev/null || missing+=(libglib2.0-bin)
    command -v python3 > /dev/null || missing+=(python3)
    [[ ${#missing[@]} -gt 0 ]] || return 0
    if [[ $DRY_RUN == true ]]; then
        warn "Missing packages: ${missing[*]}"
    else
        info "Installing ${missing[*]}..."
        sudo apt-get install -y "${missing[@]}"
    fi
}

# Print the version tag of extension $1 for this GNOME version, nothing if unsupported
find_version() {
    wget -qO- --timeout=20 --tries=2 "$EGO/extension-info/?uuid=$1" | python3 -c '
import json, sys
versions = json.load(sys.stdin)["shell_version_map"]
print(versions.get(sys.argv[1], {}).get("pk", ""))' "$SHELL_MAJOR"
}

# True if extension $1 is already there and supports this GNOME version
is_installed() {
    [[ -f $SYSTEM_EXT/$1/metadata.json ]] && return 0
    [[ -f $USER_EXT/$1/metadata.json ]] || return 1
    python3 -c '
import json, sys
versions = json.load(open(sys.argv[1]))["shell-version"]
sys.exit(sys.argv[2] not in [v.split(".")[0] for v in versions])' "$USER_EXT/$1/metadata.json" "$SHELL_MAJOR"
}

# Some extensions ship only the compiled schemas: compile just when needed
compile_schemas() {
    if [[ ! -f $1/gschemas.compiled ]] && compgen -G "$1/*.gschema.xml" > /dev/null; then
        glib-compile-schemas "$1"
    fi
}

install_extension() {
    local uuid="$1" tag
    if is_installed "$uuid"; then
        warn "$uuid is already installed."
        available+=("$uuid")
        return
    fi
    if ! tag="$(find_version "$uuid")"; then
        echo -e "${RED}$uuid: not found on extensions.gnome.org${NC}"
        failed+=("$uuid")
        return
    fi
    if [[ -z $tag ]]; then
        warn "$uuid does not support GNOME $SHELL_MAJOR, skipped."
        skipped+=("$uuid")
        return
    fi
    if [[ $DRY_RUN == true ]]; then
        info "$uuid is available."
        available+=("$uuid")
        return
    fi
    local zip="$TMP/$uuid.zip" new="$TMP/$uuid"
    if wget -qO "$zip" --timeout=30 --tries=2 "$EGO/download-extension/$uuid.shell-extension.zip?version_tag=$tag" \
        && python3 -m zipfile -e "$zip" "$new" && [[ -f $new/metadata.json ]] \
        && compile_schemas "$new/schemas"; then
        mkdir -p "$USER_EXT"
        # An old, incompatible version is replaced
        rm -rf "${USER_EXT:?}/$uuid"
        mv "$new" "$USER_EXT/$uuid"
        info "$uuid installed."
        available+=("$uuid")
    else
        echo -e "${RED}$uuid: download failed${NC}"
        failed+=("$uuid")
    fi
}

# Download GitHub repository $1 at reference $2 into folder $3
install_theme() {
    if [[ -e $3 ]]; then
        warn "${3##*/} is already installed."
    elif [[ $DRY_RUN == true ]]; then
        if wget -q --spider --timeout=30 "https://github.com/$1/archive/$2.tar.gz"; then
            info "$1 is available."
        else
            failed+=("$1")
        fi
    elif mkdir -p "$TMP/$1" && wget -qO- --timeout=60 "https://github.com/$1/archive/$2.tar.gz" \
        | tar -xz -C "$TMP/$1" --strip-components=1; then
        mkdir -p "$(dirname "$3")"
        mv "$TMP/$1" "$3"
        info "${3##*/} installed."
    else
        echo -e "${RED}$1: download failed${NC}"
        failed+=("$1")
    fi
}

# Add or remove extensions in a dconf list: edit_list KEY "to add" "to remove"
edit_list() {
    python3 -c '
import ast, sys
old, add, remove = sys.argv[1].replace("@as ", "") or "[]", sys.argv[2].split(), sys.argv[3].split()
items = [i for i in ast.literal_eval(old) if i not in remove]
items += [i for i in add if i not in items]
print(items or "@as []")' "$(dconf read "$1")" "$2" "$3"
}

apply_settings() {
    local wanted="$TMP/wanted.tsv" current="$TMP/current.tsv" key uuids="${available[*]}" ubuntu_dock=''
    # Dash to Dock replaces Ubuntu Dock: running both causes conflicts
    [[ " $uuids " != *' dash-to-dock@micxgx.gmail.com '* ]] || ubuntu_dock='ubuntu-dock@ubuntu.com'

    ini_to_tsv "$SETTINGS" > "$wanted"
    if [[ $THEMES == false ]]; then
        sed -i -e '/\/icon-theme\t/d' -e '/\/user-theme\/name\t/d' "$wanted"
    fi
    {
        printf '%s\t%s\n' /org/gnome/shell/enabled-extensions \
            "$(edit_list /org/gnome/shell/enabled-extensions "$uuids" "$ubuntu_dock")"
        printf '%s\t%s\n' /org/gnome/shell/disabled-extensions \
            "$(edit_list /org/gnome/shell/disabled-extensions "$ubuntu_dock" "$uuids")"
        printf '%s\t%s\n' /org/gnome/shell/disable-user-extensions false
    } >> "$wanted"

    while IFS=$'\t' read -r key _; do
        printf '%s\t%s\n' "$key" "$(dconf read "$key")"
    done < "$wanted" > "$current"

    if cmp -s "$wanted" "$current"; then
        warn "Settings are already up to date."
        return
    fi
    mkdir -p "$BACKUP_DIR"
    local backup
    backup="$BACKUP_DIR/$(date +%Y%m%d-%H%M%S).tsv"
    cp "$current" "$backup"
    apply_tsv "$wanted"
    info "Settings applied. Previous values saved in $backup"
}

install_bmw_profile() {
    local dir="${XDG_CONFIG_HOME:-$HOME/.config}/burn-my-windows/profiles"
    if compgen -G "$dir/*.conf" > /dev/null; then
        warn "Burn My Windows already has a profile, left unchanged."
    else
        mkdir -p "$dir"
        cp "$BMW_PROFILE" "$dir/first-setup.conf"
        info "Burn My Windows profile installed."
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=true ;;
        --no-themes) THEMES=false ;;
        --restore) restore "${2:-}"; exit 0 ;;
        --help | -h) usage; exit 0 ;;
        *) usage; fail "Unknown option: $1" ;;
    esac
    shift
done

[[ $EUID -ne 0 ]] || fail "Run this script as your user, not with sudo."

# GNOME_MAJOR lets you check another version: GNOME_MAJOR=50 ./install_gnome.sh --dry-run
SHELL_MAJOR="${GNOME_MAJOR:-$(gnome-shell --version 2> /dev/null | grep -oE '[0-9]+' | head -n 1 || true)}"
[[ -n $SHELL_MAJOR ]] || fail "GNOME Shell not found."
info "GNOME $SHELL_MAJOR"

install_dependencies

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
available=() skipped=() failed=()

echo -e "\nExtensions"
mapfile -t uuids < <(grep -vE '^\s*(#|$)' "$LIST" | cut -d ':' -f 1 | xargs -n 1)
for uuid in "${uuids[@]}"; do install_extension "$uuid"; done

if [[ $THEMES == true ]]; then
    echo -e "\nThemes"
    sweet_ref=master
    [[ $SHELL_MAJOR -gt $SWEET_OLD_MAX ]] || sweet_ref="$SWEET_OLD_REF"
    install_theme EliverLara/Sweet "$sweet_ref" "$HOME/.themes/Sweet-master"
    install_theme EliverLara/candy-icons master "$HOME/.icons/candy-icons"
fi

if [[ $DRY_RUN == false ]]; then
    echo -e "\nSettings"
    install_bmw_profile
    apply_settings
fi

echo
[[ ${#skipped[@]} -eq 0 ]] || warn "Skipped, not compatible: ${skipped[*]}"
[[ ${#failed[@]} -eq 0 ]] || fail "Failed: ${failed[*]}"
if [[ $DRY_RUN == true ]]; then
    info "Dry run completed, nothing was changed."
else
    info "Done. Log out and back in to load the extensions."
fi
