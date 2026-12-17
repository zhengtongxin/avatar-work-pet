#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) streak=$(defaults read $D game.streak 2>&1 | tail -1 | cut -c1-12) easy=$(defaults read $D game.gomokuEasy 2>&1 | tail -1 | cut -c1-12)"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 50; defaults write $D game.record.snake -int 9; defaults write $D game.guided -bool true; defaults write $D game.fedUntil -int $(( $(date +%s) + 72000 ))
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 5; build/click 1651 152; sleep 3; shot "$1-0"; }
run Tasks; build/click 1795 346; sleep 0.7; shot Tasks-1; g checkin; build/click 1540 610; sleep 1; shot Tasks-2
run Gomoku; build/click 1590 345; sleep 0.8; shot Gomoku-1; g easy
run Games
pkill -x AvatarWorkPet; sleep 0.8; open "$app"; sleep 9; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do shot "idle$i"; done
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do case "$f" in *idle*) c="-c 140 140 --cropOffset 25 1590";; *) c="-c 780 540 --cropOffset 20 1380";; esac
sips $c -s format jpeg -s formatOptions 85 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
