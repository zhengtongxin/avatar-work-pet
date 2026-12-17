#!/bin/bash
set -uo pipefail
D=com.zhengtongxin.avatar-work-pet; K="NSWindow Frame WorkPetPositionV3"; rm -rf shots; mkdir -p shots; app="$PWD/build/Avatar Work Pet.app"
swiftc .ui/click.swift -o build/click; shot(){ perl -e "alarm 15; exec @ARGV" screencapture -x "shots/$1.png"; }
C="$HOME/Library/Application Support/Avatar Work Pet/Avatars"
defaults write $D welcomed -bool true; defaults write $D nextUpdateCheck -float 1797500000; defaults write $D "$K" "1596 825 300 206 0 0 1920 1055 "
defaults write $D payroll.monthly.profile.v1 -dict pay -float 2000 start -int 1 end -int 1438 lunch -bool false breakStart -int 720 breakEnd -int 780
defaults write $D avatar shiba
ls "$app/Contents/Resources/Frames" | tr '\n' ' '; echo
open /Applications; sleep 2; open "$app"; sleep 2; shot 1-start; sleep 14; shot 2-after
echo "STATE cache: $(ls "$C" 2>&1 | tr '\n' ' ')"; echo "STATE shiba files: $(find "$C/shiba" -type f | wc -l) panda files: $(find "$C/panda" -type f | wc -l)"
build/click 1653 213; sleep 0.25; shot 3-hop; sleep 2
pkill -x AvatarWorkPet; sleep 1; defaults write $D avatar penguin; open "$app"; sleep 9; shot 4-penguin
echo "STATE penguin files: $(find "$C/penguin" -type f | wc -l) running=$(pgrep -x AvatarWorkPet | wc -l)"
pkill -x AvatarWorkPet; sleep 1; defaults write $D avatar cat; defaults write $D game.tab Sudoku; open "$app"; sleep 5; shot 5-cat
pkill -x AvatarWorkPet; sleep 1; defaults write $D avatar kirby; open "$app"; sleep 6; shot 6-unknown-falls-back
echo "STATE bundle frames: $(ls "$app/Contents/Resources/Frames" | tr '\n' ' ') size=$(du -sh "$app" | cut -f1) manifest ids: $(python3 -c "import json;print(' '.join(a['id'] for a in json.load(open('$C/manifest.json'))['avatars']))")"
for f in shots/*.png; do sips -c 230 320 --cropOffset 37 1586 -s format jpeg -s formatOptions 88 "$f" --out build/o.jpg >/dev/null; echo "IMG $(basename $f .png) $(base64 -i build/o.jpg | tr -d '\n' | fold -w 4000 | sed 's/^/B64 /' | sed '1s/^B64 //')"; done
