#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; swiftc .ui/key.swift -o build/key; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797400000; defaults write $D "$K" "0 0 300 172 0 0 1024 743 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 70; defaults write $D game.xp -int 130; defaults write $D game.owned -array "👑"; defaults write $D game.wearing "👑"
defaults write $D game.board -array -int 0 -int 0 -int 2 -int 0 -int 0 -int 4 -int 0 -int 0 -int 8 -int 16 -int 4 -int 0 -int 64 -int 32 -int 8 -int 2 -int 420; defaults write $D game.best2048 -int 1260
n=0; for c in "2 1 5" "1 0 3" "3 2 6" "2 1 4" "2 1 4" "4 3 7"; do n=$((n+1)); defaults write $D "activityLog.v1.$(date -v-${n}d +1-%Y-%-m-%-d)" -array -int ${c% * *} -int $(echo $c | cut -d' ' -f2) -int ${c##* }; done
defaults write $D "activityLog.v1.$(date +1-%Y-%-m-%-d)" -array -int 2 -int 1 -int 3
open /Applications; sleep 2
for t in Pet Week 2048; do
  defaults write $D game.tab $t; open "$app"; sleep 3; build/click 787 12; sleep 1; build/click 800 85; sleep 2; shot "t-$t"; pkill -x AvatarWorkPet; sleep 1
done
defaults write $D "$K" "134 287 300 172 0 0 1024 743 "; open "$app"; sleep 4; shot card
for f in shots/*.png; do sips -s format jpeg -s formatOptions 92 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
