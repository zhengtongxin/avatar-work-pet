#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
open /Applications; sleep 2; defaults write $D avatar rabbit; open "$app"; sleep 12
build/click 1653 213; sleep 1.6; build/click 1842 213; sleep 2.5; build/click 1500 500; sleep 0.5; shot rabbit
for a in penguin frog cat panda shiba; do pkill -x AvatarWorkPet; sleep 0.8; defaults write $D avatar $a; open "$app"; sleep 7; shot "$a"; done
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 230 320 --cropOffset 37 1586 -s format jpeg -s formatOptions 90 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
