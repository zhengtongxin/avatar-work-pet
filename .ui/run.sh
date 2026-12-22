#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; swiftc .ui/rclick.swift -o build/rclick
shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D game.guided -bool true
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.tab Games
open /Applications; sleep 2; open "$app"; sleep 6; shot 1-pet
echo "STATE frames: $(defaults read $D 2>/dev/null | grep -i 'NSWindow Frame' | tr -d '\n' | cut -c1-200)"
osascript -e 'tell application "System Events" to tell process "AvatarWorkPet" to get {position, size} of every window' 2>&1 | cut -c1-200
build/click 1681 12; sleep 1.5; shot 2-menu
build/click 1700 134; sleep 1.2; shot 3-settings
build/click 40 700; sleep 0.8; build/click 40 700; sleep 0.8
build/click 1681 12; sleep 1.2; build/click 1700 156; sleep 1.2; shot 3b-more
build/click 40 700; sleep 0.8; build/click 40 700; sleep 0.8
build/click 1681 12; sleep 1.2; build/click 1700 36; sleep 3.5; shot 4-play
build/click 1681 12; sleep 1.2; build/click 1700 80; sleep 2.5; shot 5-reminders
for f in shots/*.png; do sips -Z 1280 -s format jpeg -s formatOptions 75 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
