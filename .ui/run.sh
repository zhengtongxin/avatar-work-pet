#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
echo 'import AppKit
print("STATE reduceMotion=\(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)")' > build/rm.swift; swiftc build/rm.swift -o build/rm && build/rm
open /Applications; sleep 2; open "$app"; sleep 0.9
for i in 01 02 03 04 05; do shot "a$i"; done
sleep 2; build/click 1653 213; sleep 0.15; shot b1; shot b2; sleep 1.5
build/click 1748 213; sleep 0.15; shot c1; shot c2; sleep 1.5
build/click 1842 213; sleep 0.15; shot d1; shot d2
for i in $(seq 10 69); do shot "e$i"; done
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 140 140 --cropOffset 25 1590 -s format jpeg -s formatOptions 85 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
