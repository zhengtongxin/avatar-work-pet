#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click
shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D game.guided -bool true
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D game.coins -int 195; defaults write $D game.fedUntil -int $(( $(date +%s) + 72000 ))
defaults write $D game.day "$(date +%Y-%m-%d)"; defaults write $D game.daily -dict energy -int 0 games -int 75 won -int 398 last -int $(( $(date +%s) - 600 ))
for r in mine:15 snake:27 match:12 sudoku:1 gomokuWon:3 grab:35; do defaults write $D game.record.${r%:*} -int ${r#*:}; done
open /Applications; sleep 2
for t in Games Tasks; do pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab $t; open "$app"; sleep 6; build/click 1681 12; sleep 1.2; build/click 1700 36; sleep 3.5; shot "$t"; done
defaults write $D AppleLanguages -array zh-Hans; pkill -x AvatarWorkPet; sleep 0.8; defaults write $D game.tab Games; open "$app"; sleep 6; build/click 1681 12; sleep 1.2; build/click 1700 36; sleep 3.5; shot Games-zh; defaults delete $D AppleLanguages
echo "STATE daily=$(defaults read $D game.daily | tr -d '\n ' | cut -c1-80)"
for f in shots/*.png; do sips -Z 1280 -s format jpeg -s formatOptions 78 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
