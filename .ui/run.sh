#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click
shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D game.guided -bool true
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 60
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 6; build/click 1681 12; sleep 1.2; build/click 1700 36; sleep 3.5; shot "$2"; }
run Sudoku A-idle
# The board is 420 wide in a 480 window; find it from the window position.
P=$(osascript -e 'tell application "System Events" to tell process "AvatarWorkPet" to get position of every window' 2>/dev/null | tr -d ' ')
S=$(osascript -e 'tell application "System Events" to tell process "AvatarWorkPet" to get size of every window' 2>/dev/null | tr -d ' ')
echo "STATE windows pos=$P size=$S"
for f in shots/*.png; do sips -Z 1600 -s format jpeg -s formatOptions 82 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
