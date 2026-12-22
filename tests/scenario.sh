#!/bin/bash
# Runs inside the container: goes through every menu entry and checks the result
# shellcheck disable=SC2016,SC2034,SC2329 # the checks are evaluated later by check()

export OUT=/output DISPLAY=:9 LANG=C.UTF-8 PATH="$HOME/bin:$PATH"
EXT="$HOME/.local/share/gnome-shell/extensions"
failures=0
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; failures=$((failures + 1)); fi; }

mkdir -p ~/bin
cp -R /repo ~/repo
cp /repo/tests/fake-zenity ~/bin/zenity
# A program installed without apt
printf '#!/bin/sh\n' > ~/bin/rclone
printf '#!/bin/sh\necho "GNOME Shell %s.0"\n' "$GNOME" > ~/bin/gnome-shell
chmod +x ~/bin/*

sudo apt-get update -qq
Xvfb :9 -screen 0 1100x760x24 > /dev/null 2>&1 &
sleep 1
openbox > /dev/null 2>&1 &
sleep 1

# Print a column of application $2 in the list window $1:
# -1 is the tick, 2 the status, 3 the description
column() { awk -v id="$2" -v n="$3" '{ line[NR] = $0 } $0 == id && !first { first = NR } END { print line[first + n] }' "$OUT/$1.txt"; }

# Run the menu with one scripted answer for each window
scenario() {
    printf '%s\n' "$@" > "$OUT/answers.txt"
    echo 0 > "$OUT/answer-number.txt"
    timeout 80 ~/repo/first-setup >> "$OUT/program.log" 2>&1
}

dconf write /org/gnome/desktop/interface/icon-theme "'Before'"
before="$(dconf dump /)"

STEP=1-install scenario apps "htop tree" YES YES NO
check "only the recommended applications are ticked" 'grep -B 1 -x vlc "$OUT/1-install-2.txt" | grep -qx TRUE && grep -B 1 -x gimp "$OUT/1-install-2.txt" | grep -qx FALSE'
check "descriptions are in their column" '[[ $(column 1-install-2 vlc 3) == "Plays almost"* ]]'
check "applications are installed" 'dpkg -s htop tree > /dev/null 2>&1'

STEP=2-gnome scenario gnome "dash-to-dock@micxgx.gmail.com Vitals@CoreCoding.com look sweet" YES YES NO
check "chosen extensions are installed" '[[ -f $EXT/dash-to-dock@micxgx.gmail.com/metadata.json && -f $EXT/Vitals@CoreCoding.com/metadata.json ]]'
check "other extensions are not installed" '[[ ! -e $EXT/caffeine@patapon.info ]]'
check "themes start unticked" '[[ $(column 2-gnome-2 look -1) == TRUE && $(column 2-gnome-2 sweet -1) == FALSE && $(column 2-gnome-2 icons -1) == FALSE ]]'
check "Sweet brings User Themes with it" '[[ -d $EXT/user-theme@gnome-shell-extensions.gcampax.github.com && -d ~/.themes/Sweet-master ]]'
check "settings of the chosen items are applied" '[[ $(dconf read /org/gnome/shell/extensions/dash-to-dock/dock-position) == "'"'BOTTOM'"'" ]]'
check "settings of the other items are kept" '[[ $(dconf read /org/gnome/desktop/interface/icon-theme) == "'"'Before'"'" ]]'

STEP=3-undo scenario undo YES YES NO
check "undo puts back the exact settings" '[[ $(dconf dump /) == "$before" ]]'

STEP=4-remove scenario remove tree YES YES NO
check "only the chosen application is removed" '! dpkg -s tree > /dev/null 2>&1 && dpkg -s htop > /dev/null 2>&1'

STEP=5-installed scenario apps "htop" YES NO NO
check "installed applications are shown as installed" '[[ $(column 5-installed-2 htop 2) == Installed ]]'
check "programs installed without apt are recognized" '[[ $(column 5-installed-2 rclone 2) == Installed ]]'
check "an installed application is not installed again" 'grep -qx -- --info "$OUT/5-installed-3.txt"'
~/repo/first-setup apps rclone htop < /dev/null > "$OUT/terminal.txt" 2>&1
check "the terminal recognizes them too, without asking" 'grep -qx "Already installed: rclone htop" "$OUT/terminal.txt" && ! grep -q Continue "$OUT/terminal.txt"'

check "the whole list can be checked, a wrong name is an error" '"$HOME/repo/first-setup" apps --dry-run > "$OUT/dry-run.txt" 2>&1 && ! "$HOME/repo/first-setup" apps --dry-run no-such-app > /dev/null 2>&1'

touch "$OUT/before-help"
for command in apps remove gnome undo save; do ~/repo/first-setup "$command" --help; done > "$OUT/help.txt" 2>&1
check "--help only shows the help" '[[ $(grep -c "^Usage: " "$OUT/help.txt") == 5 && -z $(find ~/repo ~/.local/state -type f -newer "$OUT/before-help") ]]'

STEP=6-extra scenario apps "gimp vlc" NO NO NO
check "the choice is kept when going back" '[[ $(column 6-extra-4 gimp -1) == TRUE && $(column 6-extra-4 terminator -1) == FALSE ]]'
check "extra packages are listed before installing" 'grep -q "^Extra packages they need: [1-9]" "$OUT/6-extra-3.txt"'
check "nothing is installed without consent" '! dpkg -s vlc > /dev/null 2>&1 && ! echo n | ~/repo/first-setup apps vlc > /dev/null 2>&1 && ! dpkg -s vlc > /dev/null 2>&1'
check "every window opened" '[[ ! -s $OUT/broken-windows.txt ]]'

exit "$failures"
