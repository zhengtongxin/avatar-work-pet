#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) streak=$(defaults read $D game.streak 2>&1 | tail -1 | cut -c1-20) badges=$(defaults read $D game.badges 2>&1 | tr -d '\n ' | cut -c1-60)"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 120; defaults write $D game.record.snake -int 16; defaults write $D game.record.mine -int 9; defaults write $D game.fish -dict "🐟" -int 2
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 5; build/click 1651 152; sleep 3; shot "$1-0"; }
run Games
run Tasks; build/click 1748 360; sleep 0.4; build/click 1748 368; sleep 1.5; shot Tasks-1; g checkin
for x in 1470 1540 1610 1680 1750 1820; do for y in 590 600 610 650 660; do build/click $x $y; done; done; sleep 1.5; shot Tasks-2; g badges
run Pet
defaults write $D AppleLanguages -array zh-Hans; run Tasks; defaults delete $D AppleLanguages
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 780 540 --cropOffset 20 1380 -s format jpeg -s formatOptions 85 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
