#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) basket=$(defaults read $D game.basket 2>&1 | tr -d '\n ' | cut -c1-70) fish=$(defaults read $D game.fish 2>&1 | tr -d '\n ' | cut -c1-70)"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 859 300 172 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 0; defaults write $D game.tab Fishing; defaults write $D game.fish -dict "🐟" -int 3 "🦀" -int 1
open /Applications; sleep 2; open "$app"; sleep 4
read X Y W H _ < <(defaults read $D "$K"); T=$((1080 - Y - H))
build/click $((X+55)) $((T+103)); sleep 3; shot idle; g "old catch should be in the basket"
build/click 1697 580; sleep 1.5; g "after selling (expect 12 coins, empty basket)"; shot sold
g "after casting"; echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 760 460 --cropOffset 20 1460 -s format jpeg -s formatOptions 80 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
