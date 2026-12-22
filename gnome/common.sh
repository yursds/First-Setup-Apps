#!/bin/bash
# Shared by install_gnome.sh and save_gnome.sh
# shellcheck disable=SC2034 # variables are used by the scripts that source this file

RED='\033[0;31m'
YELLOW='\033[33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

SETTINGS="$ROOT/gnome/settings.ini"
BMW_PROFILE="$ROOT/gnome/burn-my-windows.conf"

info() { echo -e "${GREEN}$*${NC}"; }
warn() { echo -e "${YELLOW}$*${NC}"; }
fail() { echo -e "${RED}$*${NC}" >&2; exit 1; }

# Print an ini file as "/dconf/path/key<TAB>value" lines
ini_to_tsv() {
    awk '
        /^\[.*\]$/ { section = substr($0, 2, length($0) - 2); next }
        /^[^#=]+=/ { i = index($0, "="); printf "/%s/%s\t%s\n", section, substr($0, 1, i - 1), substr($0, i + 1) }
    ' "$1"
}
