#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click
shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) levels=$(defaults read $D game.shop.levels 2>&1 | tr -d '\n ' | cut -c1-30) dishes=$(defaults read $D game.shop.dishes 2>&1 | tr -d '\n ' | cut -c1-30) staff=$(defaults read $D game.shop.staff 2>&1 | tr -d '\n ' | cut -c1-20) decor=$(defaults read $D game.shop.decor 2>&1 | tr -d '\n ' | cut -c1-20)"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D game.guided -bool true
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
now=$(date +%s)
defaults write $D game.coins -int 2000; defaults write $D game.shop.levels -array -int 3 -int 3 -int 1 -int 0 -int 0 -int 0
defaults write $D game.shop.since -int $((now - 2 * 3600)); defaults write $D game.shop.orders -int $((now - 2 * 3600))
open /Applications; sleep 2
run(){ pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $1; open "$app"; sleep 6; build/click 1681 12; sleep 1.2; build/click 1700 36; sleep 3.5; shot "$2"; }
defaults write $D game.coins -int 45800
run Shop A-start
defaults write $D game.shop.levels -array -int 6 -int 5 -int 4 -int 3 -int 2 -int 1
defaults write $D game.shop.dishes -array -bool true -bool true -bool false -bool false -bool false -bool false
defaults write $D game.shop.staff -array -bool false -bool true -bool true
defaults write $D game.shop.decor -array -bool true -bool true -bool true -bool true -bool true -bool true
run Shop B-grown
defaults write $D game.shop.staff -array -bool true -bool true -bool true
defaults write $D game.shop.rush -int $(date +%s)
defaults write $D AppleLanguages -array zh-Hans; run Shop C-rush-zh; defaults delete $D AppleLanguages
defaults delete $D game.shop.levels; defaults delete $D game.shop.staff; defaults delete $D game.shop.decor; defaults delete $D game.shop.dishes
run Shop D-empty
run Tasks E-tasks
for f in shots/*.png; do sips -Z 1600 -s format jpeg -s formatOptions 80 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
