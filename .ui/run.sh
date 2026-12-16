#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; swiftc .ui/key.swift -o build/key; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) xp=$(defaults read $D game.xp 2>&1 | tail -1 | cut -c1-12) daily=$(defaults read $D game.daily 2>&1 | tr -d '\n ' | cut -c1-60) rec=$(defaults read $D 2>/dev/null | grep record | tr -d '\n ')"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 180; defaults write $D game.xp -int 130; defaults write $D game.fedUntil -int $(( $(date +%s) + 72000 ))
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 4; [ "$1" = Pet ] && shot card; build/click 1651 152; sleep 3; shot "$1-0"; }
run Snake; build/click 1657 663; sleep 1; build/key 126; build/click 1651 152; sleep 2.5; shot Snake-closed; build/click 1651 152; sleep 2.5; shot Snake-1; build/click 1657 663; sleep 0.25; shot Snake-2
pkill -x AvatarWorkPet; sleep 1; defaults write $D game.tab Snake; open "$app"; sleep 4; build/click 1651 152; sleep 3; build/click 1657 663; sleep 1; build/key 125; build/click 1500 900; sleep 3; build/click 1651 152; sleep 2.5; shot Snake-3
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do case "$f" in *card*|*card2*) c="-c 222 316 --cropOffset 41 1588";; *) c="-c 780 540 --cropOffset 20 1380";; esac
sips $c -s format jpeg -s formatOptions 88 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
