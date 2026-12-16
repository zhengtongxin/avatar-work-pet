#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) xp=$(defaults read $D game.xp 2>&1 | tail -1 | cut -c1-12) fed=$(defaults read $D game.fedUntil 2>&1 | tail -1 | cut -c1-12) now=$(date +%s) daily=$(defaults read $D game.daily 2>&1 | tr -d '\n ' | cut -c1-60)"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 100; defaults write $D game.tab Pet
open /Applications; sleep 2; open "$app"; sleep 4; build/click 1651 152; sleep 3; shot 1-hungry; g start
for x in 1560 1570 1585; do for y in 630 638 646; do build/click $x $y; sleep 0.3; done; done; sleep 1; shot 2-fed; g fed
pkill -x AvatarWorkPet; sleep 1; defaults write $D game.tab Gomoku; open "$app"; sleep 4; build/click 1651 152; sleep 3; shot 3-gomoku
for y in 640 650 660 670 680; do build/click 1670 $y; sleep 0.3; done; sleep 0.5
for p in "1670 480" "1694 480" "1718 480" "1742 480" "1766 480" "1646 480" "1622 480" "1670 504" "1694 528"; do build/click $p; sleep 0.9; done; shot 4-gomoku-play; g gomoku
pkill -x AvatarWorkPet; sleep 1; defaults write $D game.tab 2048; defaults write $D AppleLanguages -array zh-Hans; open "$app"; sleep 4; build/click 1651 152; sleep 3; shot 5-2048-zh; defaults delete $D AppleLanguages
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 800 540 --cropOffset 20 1380 -s format jpeg -s formatOptions 85 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
