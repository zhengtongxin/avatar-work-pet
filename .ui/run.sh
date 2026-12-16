#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 859 300 172 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 12; defaults write $D game.tab Mine
open /Applications; sleep 2; open "$app"; sleep 4
read X Y W H _ < <(defaults read $D "$K"); T=$((1080 - Y - H)); echo "STATE frame $X $Y $W $H top=$T"
shot a; build/click $((X+150)) $((T+128)); sleep 0.7; shot b; sleep 3; shot c; echo "STATE daily=$(defaults read $D game.daily | tr -d '\n ')"
build/click $((X+250)) $((T+165)); sleep 3; shot d; build/click $((X+55)) $((T+103)); sleep 3; shot e
pkill -x AvatarWorkPet; sleep 1; defaults write $D language zh; open "$app"; sleep 4; shot f
for f in shots/*.png; do sips -c 800 460 --cropOffset 20 1460 -s format jpeg -s formatOptions 82 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
