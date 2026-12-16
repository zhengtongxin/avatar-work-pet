#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
ls "$app/Contents/Resources/Frames" | tr '\n' ' '; du -sh "$app"
open /Applications; sleep 2; open "$app"; sleep 0.9
for i in 01 02 03 04 05; do shot "a$i"; done
sleep 2; build/click 1653 213; sleep 0.1; shot b1; shot b2; shot b3; sleep 1.2
build/click 1748 213; sleep 0.1; shot c1; shot c2; shot c3; sleep 1.2
build/click 1842 213; sleep 0.1; shot d1; shot d2; shot d3
for i in $(seq 10 59); do shot "e$i"; done
shot zfull-cat
for a in shiba panda rabbit bear frog penguin capybara; do pkill -x AvatarWorkPet; sleep 0.6; defaults write $D avatar $a; open "$app"; sleep 3.2; shot "zfull-$a"; done
defaults write $D game.tab Mine; build/click 1651 152; sleep 3; shot zzplay
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do case "$f" in *zzplay*) c="-c 800 500 --cropOffset 20 1420";; *zfull*) c="-c 230 320 --cropOffset 37 1586";; *) c="-c 140 140 --cropOffset 25 1590";; esac
sips $c -s format jpeg -s formatOptions 88 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
