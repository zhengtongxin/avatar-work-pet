#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; swiftc .ui/key.swift -o build/key; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
g(){ echo "STATE $1 | coins=$(defaults read $D game.coins 2>&1 | tail -1) daily=$(defaults read $D game.daily 2>&1 | tr -d '\n ')"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 0
open /Applications; sleep 2
read X T <<< "1596 49"
n=0; run(){ n=$((n+1)); defaults write $D game.tab $1; defaults write $D avatar $2; open "$app"; sleep 4; build/click $((X+55)) $((T+103)); sleep 3; shot "$n-$1-idle"; }
run Snake cat; build/click 1672 663; sleep 0.5; build/key 125; sleep 0.4; shot Snake-play; sleep 5; shot Snake-end; g snake; pkill -x AvatarWorkPet; sleep 1
run Match shiba; build/click 1672 663; sleep 0.8; for p in "1562 390" "1635 390" "1708 390" "1781 390" "1562 463" "1635 463"; do build/click $p; sleep 1; done; shot Match-play; g match; pkill -x AvatarWorkPet; sleep 1
run Sudoku panda; build/click 1670 677; sleep 1; shot Sudoku-new
for c in "1556 381" "1602 381" "1648 381" "1694 381" "1740 381" "1786 381" "1556 427" "1602 427"; do build/click $c; sleep 0.3; for x in 1558 1603 1648 1693 1738 1783; do build/click $x 650; sleep 0.25; done; done; shot Sudoku-play; g sudoku
defaults write $D avatar cat; pkill -x AvatarWorkPet; sleep 1
defaults write $D AppleLanguages -array zh-Hans; run Sudoku cat; defaults delete $D AppleLanguages; pkill -x AvatarWorkPet; sleep 1
run Fishing rabbit; pkill -x AvatarWorkPet; sleep 1
run Mine penguin; echo "STATE running=$(pgrep -x AvatarWorkPet | wc -l)"
for f in shots/*.png; do sips -c 800 500 --cropOffset 20 1420 -s format jpeg -s formatOptions 82 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
