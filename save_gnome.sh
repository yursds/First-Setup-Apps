#!/bin/bash
# Update gnome/settings.ini and the Burn My Windows profile from this computer.
# Review the result with "git diff" before committing.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=gnome/common.sh disable=SC1091
source "$ROOT/gnome/common.sh"

# Keys that are personal, temporary or tied to one computer
EXCLUDE='^(colors-history|user-enabled|last-extension-version|preferred-monitor|preferred-monitor-by-connector)='

command -v dconf > /dev/null || fail "dconf not found: sudo apt install dconf-cli"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

mapfile -t sections < <(sed -n 's/^\[\(.*\)\]$/\1/p' "$SETTINGS")
for section in "${sections[@]}"; do
    echo "[$section]"
    if [[ $section == org/gnome/shell/extensions/* ]]; then
        # Extensions: save every customized key of the section itself.
        # Sensors named after specific hardware (_fan_...) are dropped.
        dconf dump "/$section/" | awk '/^\[/ { keep = ($0 == "[/]"); next } keep && NF' \
            | { grep -vE "$EXCLUDE" || true; } \
            | sed -E "/^hot-sensors=/ { s/, '_[a-z][^']*'//g; s/\['_[a-z][^']*', /[/ }"
    else
        # Desktop: refresh only the keys already listed
        while IFS=$'\t' read -r key _; do
            [[ ${key%/*} == "/$section" ]] || continue
            value="$(dconf read "$key")"
            [[ -z $value ]] || echo "${key##*/}=$value"
        done < <(ini_to_tsv "$SETTINGS")
    fi
    echo
done | sed '$d' > "$tmp"

cat "$tmp" > "$SETTINGS"
info "Saved gnome/settings.ini"

profiles=("${XDG_CONFIG_HOME:-$HOME/.config}"/burn-my-windows/profiles/*.conf)
if [[ -f ${profiles[0]} ]]; then
    [[ ${#profiles[@]} -eq 1 ]] || warn "Several Burn My Windows profiles found, saving only ${profiles[0]##*/}"
    cat "${profiles[0]}" > "$BMW_PROFILE"
    info "Saved gnome/burn-my-windows.conf"
fi

echo "Check the changes with: git diff gnome/"
