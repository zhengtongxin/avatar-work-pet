#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; swiftc .ui/key.swift -o build/key; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) tab=$(defaults read $D game.tab 2>&1 | tail -1) daily=$(defaults read $D game.daily 2>&1 | tr -d '\n ' | cut -c1-90) rec=$(defaults read $D 2>/dev/null | grep record | tr -d '\n ')"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 40
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 4; build/click 1651 152; sleep 3; shot "$1-0"; }
run Games; build/click 1569 400; sleep 2; shot Tile-1; g tile
run Grab; build/click 1666 677; sleep 0.5; for r in 1 2 3 4 5 6 7 8 9 10 11 12; do for p in "1569 410" "1666 410" "1765 410" "1569 507" "1666 507" "1765 507" "1569 606" "1666 606" "1765 606"; do build/click $p; done; [ $r = 2 ] && shot Grab-1; done; sleep 14; shot Grab-2; g grab
build/click 1474 292; sleep 1.5; shot Back-1; g back
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do case "$f" in *card*) c="-c 222 316 --cropOffset 41 1588";; *) c="-c 780 540 --cropOffset 20 1380";; esac
sips $c -s format jpeg -s formatOptions 88 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
