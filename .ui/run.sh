#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
sw_vers -productVersion
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "134 487 300 172 0 0 1024 743 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.tab Mine; open "$app"; sleep 4
SH=$(system_profiler SPDisplaysDataType 2>/dev/null | grep -i resolution | head -1); echo "STATE display $SH"
read X Y W H _ < <(defaults read $D "$K"); T=$((768 - Y - H)); echo "STATE frame $X $Y top=$T"
build/click $((X+250)) $((T+131)); sleep 0.6; shot a
build/click $((X+55)) $((T+103)); sleep 3; shot b; sleep 2; shot c
echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -s format jpeg -s formatOptions 80 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
