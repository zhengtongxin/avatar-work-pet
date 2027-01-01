# Avatar Work Pet

A floating desktop pet for macOS that tracks your workday, helps you build healthy breaks, and gives you a small collection of games and a pet-run shop. Your game coins are virtual and have no cash value.

![The pet card](docs/card.jpg)

## Current source update

The current release is **8.0.0 (build 114)**. The integrated growth release unifies cafe challenges, expanded shops, care journal, event reward collection, Courier Trail, Lantern Flip hints, high-balance safety, the event collection and keyboard navigation. Coin credits, casino payouts and interrupted refunds preserve nonnegative balances and deposit only the representable amount at the signed 64-bit limit (9,223,372,036,854,775,807 coins). Existing players choose once: **keep all game progress and add 88T virtual coins**, or **reset game progress and start with 188T coins**. A reset requires confirmation and preserves app settings and work records. New players start with 188T coins.

Daily World Events replace fortune draws and generic missions: ten campaigns track completed casino and mini-game challenges, award collectible chests, and offer direct Play shortcuts. The Events and Games screens include a bilingual How to play guide.

Shop investment now earns its nominal cost back over 240 accrued operating hours before bonuses, with existing owned upgrades included. Every three shop levels increase active game rewards by an additional 1×, up to +120× at level 360, on top of lifetime spending milestones. Casino table earnings no longer have a daily profit cap. Feeding remains limited to five times per day, and feeding energy can exceed 30.

Blackjack now applies special hands equally to the dealer and player, and neither can draw more than five cards.

Play now has a separate back-navigation row, scrollable pages, a roomier shop scene with dedicated display and product areas, and separate Pet Care and Luxury Collection views.

Texas Hold’em now has five hidden opponent personalities with different risk tolerances, bluff tendencies and bet sizes. Bet and raise offer 1×, 2× and 3× opening-wager options. There is one All-in button, with a single Check/Call button, Fold, and automatic showdown after river betting. Updates no longer grant bonus energy; saved bonus energy and normal earning sources remain available.

Play screens now prioritize one-screen gameplay. Blackjack, Texas Hold’em and Player / Banker open separately from the Casino menu without a shared mode switcher. Texas Hold’em uses three separate card rows: opponent, five community cards with street and pot, and player. The dealer button, contributions and call amount are shown; the opening wager controls disappear during a hand. Other casino hands sit side by side; all betting controls remain accessible and long rules open on demand. Shop has Overview, Cafe shift, Upgrades and Staff & decor views; Events separates missions from collections and badges. The luxury collection and prize board use compact grids. A scrolling fallback remains for unusually short displays.

## Install

[Download the latest release](https://github.com/zhengtongxin/avatar-work-pet/releases/latest).

Requires macOS 12 or later. Open **Terminal**, paste this command block, and press Return. The replacement is downloaded and validated before the current app is closed, and the old app is restored if the replacement cannot open:

```sh
work="$(mktemp -d "${TMPDIR:-/tmp}/AvatarWorkPetUpdate.XXXXXX")"
if [ -n "$work" ] && curl -fL https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip -o "$work/pet.zip" &&
   ditto -x -k "$work/pet.zip" "$work" &&
   test -x "$work/Avatar Work Pet.app/Contents/MacOS/AvatarWorkPet" &&
   test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$work/Avatar Work Pet.app/Contents/Info.plist")" = "com.zhengtongxin.avatar-work-pet" &&
   codesign --verify --strict "$work/Avatar Work Pet.app"; then
    pkill -x AvatarWorkPet || :
    /bin/zsh -c 'work="$1"
app="$2"
opener="$3"
sleep "${4:-2}"
candidate="$work/Avatar Work Pet.app"
if [ ! -d "$candidate" ]; then
    [ ! -d "$app" ] || "$opener" -g "$app"
    rm -rf "$work"
    exit 1
fi
backup="$(mktemp -d "${app%/*}/.AvatarWorkPet-backup.XXXXXX")" || {
    [ ! -d "$app" ] || "$opener" -g "$app"
    rm -rf "$work"
    exit 1
}
old="$backup/Avatar Work Pet.app"
if [ -e "$app" ] && ! mv "$app" "$old"; then
    rmdir "$backup"
    "$opener" -g "$app"
    rm -rf "$work"
    exit 1
fi
if mv "$candidate" "$app" && "$opener" -g "$app"; then
    rm -rf "$backup" "$work"
    exit 0
fi
rm -rf "$app"
if [ -e "$old" ]; then
    if ! mv "$old" "$app"; then
        printf "Could not restore the old app. Backup retained at %s\n" "$old" >&2
        exit 1
    fi
    "$opener" -g "$app" || :
fi
rmdir "$backup"
rm -rf "$work"
exit 1' zsh "$work" '/Applications/Avatar Work Pet.app' /usr/bin/open 2
else
    [ -z "$work" ] || rm -rf "$work"
    echo "Download or verification failed; the existing app has not been changed." >&2
fi
```

The app has no Dock icon. Look for the floating pet or the **paw in the menu bar**. On first launch, choose **Play now** to open Mini Games (including the free Lantern Flip puzzle), **Set Salary…** for optional work tracking, or **Later**. Returning players do not see the welcome screen again.

## The desktop pet

- Click the pet to open or collapse its card. Drag the pet or card to move it.
- The card shows your estimated earnings for today. Click the eye to hide the amount, including from screen-reader announcements. The coin button sits on a dedicated bottom row and gives the exact virtual balance and energy in your chosen language, even for very large balances.
- Log water, walks and toilet breaks with the buttons. Each count can be undone with **−**; counts reset daily.
- The pet can remind you to drink water or take a walk during work. Set the interval in **Water & Walk Reminders**.
- Click **Draw today’s event** to reveal one of ten world events. Complete the missions and claim the rewards from **Events**.
- Right-click the pet or click the menu bar paw to change avatars, choose a language, open settings or quit.
- The app supports English and Chinese. It follows your Mac's language until you choose one yourself.

## Play

Click the combined **💰 coins / ⚡ energy** balance on the pet to open Play. The sections are **Shop**, **Pet**, **Games**, **Events** and **Week**. Use **Go to…** in the pet or menu-bar menu to jump directly to any section, including Mini Games or Casino. The labeled Back button returns to the originating event checklist or guide entry point, or to the appropriate game category. The Pet care wardrobe shows the equipped accessory on the actual avatar silhouette or photo, an ownership count, and explicit buy/equip/remove feedback. Re-equipping an owned accessory is free.

![Play, attached to the card](docs/play.jpg)

### Coins and energy

- **Coins** pay for pet snacks, accessories, shop upgrades and casino bets. Earn them from games and shop income.
- **Energy** is the play resource. The ordinary energy pool is capped at 30, with feeding overflow and saved bonus energy able to exceed it. Software updates no longer grant energy. A new day starts with 10 energy plus pet-level bonuses. It naturally restores 1 every 10 minutes up to the natural-recovery limit; a full pet restores it twice as quickly.
- Logging water, a walk or a toilet break can earn 1 energy, with a shared 30-minute cooldown and up to 15 successful activity rewards per day. Check-in, event rewards and successful games use the 30-energy pool cap. Feeding can add bonus energy above that cap.
- Feeding is limited to 5 times per day. Snacks can award up to 40 energy in total across those feedings. Any amount above the 30-energy pool is stored as bonus energy. A snack also adds pet XP and keeps the pet full for 6, 12 or 30 hours, depending on the snack.
- A full pet boosts active game rewards and passive shop income, and doubles natural energy recovery. Pet levels add daily energy and improve fishing luck.
- The new **Care journal** lets you brush your pet once per local day, keep a care-day total and streak, and earn cosmetic companionship titles at 3, 7, 30 and 100 days. Brushing does not award coins, energy or XP, or change feeding limits.

### Games

Game tiles respond to arrow keys and open with Return or Space; a visible focus outline identifies the active tile. The compact mini-game grid reduces vertical space. The Games page has exactly two destinations: **Casino** and **Mini Games**. The mini-game tiles show whether play requires energy, is practice-only, or is free. Fishing requires 1 energy before casting. 2048 and Lantern Flip do not consume energy. Lucky Dice uses 1 energy for every roll.

#### Mini Games

| Game | How it works |
| --- | --- |
| **Mine** | Drop the swinging claw during a 30-second dig. Catch gold or diamonds for coins; rocks and misses break your combo. Without energy, the round is practice and pays no coins. |
| **Fishing** | Cast, wait for the bite, then reel quickly. A faster reaction gives more chances to catch a valuable fish. Sell the catch for coins. Fishing requires energy. |
| **Snake** | Guide your pet to treats without hitting the walls or itself. It waits for your first direction key and pauses when Play closes. Every fifth treat is golden. |
| **Match** | Turn over cards to find matching pairs. Consecutive matches can build a combo. |
| **Sudoku / Mewdoku** | Place one pet in every row, column and coloured region. Pets cannot touch, even at the corners. The cat gets Mewdoku and the shiba gets Dogdoku. Boards have one logically deducible solution; use undo or a logical hint if needed. |
| **Gomoku** | Play against a rival and try to make five in a row. |
| **Snack Grab** | Tap the treats that appear and avoid bombs. A streak of five treats earns a bonus; a miss or bomb breaks the streak. |
| **Sleepy Moles** | Reveal the field without waking the ten hidden moles. Each number tells you how many moles are in neighbouring squares. |
| **2048** | Slide matching tiles together. Rewards are paid at the 512, 1024 and 2048 milestones, subject to the daily reward limit. |
| **Lantern Flip** | Turn all nine lanterns off. Each click flips that lantern and its orthogonal neighbors. Undo or retry freely, display the exact minimum remaining moves and request a hint without changing the board. Each of the 84 starting puzzles saves your shortest solution. No energy or coins are used or awarded. |
| **Courier Trail** | Plan a non-repeating route on a 4×4 board, collect three parcels and reach home without crossing walls. Play 24 layouts, undo or retry freely, and save the shortest delivery route for each layout. No energy or coins are used or awarded. |

#### Casino

The Casino page shows six games directly: **Blackjack**, **Texas Hold’em**, **Player / Banker**, **Deal or No Deal**, **Higher or Lower** and **Lucky Dice**.

- **Blackjack:** both sides use the same special-hand rules and stop at five cards. The dealer stands on 17. Opening blackjack beats a pair; matching opening bonuses tie. At showdown, five-card 21 beats five cards below 21, followed by four-card 21 and ordinary hands. Equal ordinary or five-card-below-21 hands compare points. Player wins return 2.5× for natural blackjack, 2× for a pair or four-card 21, 3× for five cards below 21 and 5× for five-card 21. A dealer win loses only the original wager. In a three-card hand, Ace counts as 1 or 10.
- **Texas Hold’em:** play heads-up over four streets. Each hand randomly selects an Aggressor, Safe player, Trapper, Loose caller or Balanced player. The style is revealed after settlement; the rival estimates equity without seeing your hidden cards and varies bets, calls, raises, folds and bluffs. Both players ante the opening wager and dealer-button position alternates between hands during play. The button acts first pre-flop and last on later streets. Bet 1×, 2× or 3× the opening wager, or raise by 1×, 2× or 3× the last full raise plus any outstanding call. All-in commits the maximum available wager within the round cap and runs out the board if called. Check or call to complete the final betting round; showdown happens automatically. Both players are capped at 10× the opening wager per round. There is no daily casino profit cap; unfinished wagers still receive refunds.
- **Player / Banker:** choose a side and wager. The buttons use the selected amount; if your balance is below the default wager, the amount adjusts to fit your available coins.
- **Deal or No Deal:** choose a case, then open the others. The prize board crosses out amounts as they are revealed. The expert makes offers; accept one or continue. At the end, keep your case or swap it, then see the amount inside. One round is free each day; every additional round costs 10 energy.
- **Higher or Lower:** guess whether the next card is higher or lower. The screen shows your current card, correct guesses and energy; the round result shows your coin reward.
- **Lucky Dice:** spend 1 energy to roll. The screen shows the possible payout before you play and the result after the roll.
Casino bets use virtual coins, not energy. You can wager any positive whole number up to your current coin balance, including amounts above 1T. Use Max bet to enter the exact available balance. Comma grouping is accepted and large integers are not rounded; invalid or unaffordable wagers leave the typed amount intact and cannot be placed. Wins return coins and losses remove the wager. If the app closes before a casino round settles, its outstanding wager is refunded once when the app next starts. Successful game rewards can increase with shop stars and pet care; some reward sources have daily limits.
### Shop

Your pet runs a food shop with six stations, from a lemonade stand to a tea bar. Each station can now reach level 60. Existing level-50 stations retain all their progress, and the shop gains two new rank targets at 330 and 360 total levels (Culinary dynasty and Legendary restaurateur). The Upgrades page shows total progress, maxed stations, next rank and the cheapest remaining upgrade.

- Stations earn passive coins while you work. Passive income and cashier sales keep accumulating until collected, even after days away. The cleaner adds two seconds of customer patience.
- Choose a Quick (25-second, 4-order), Classic (45-second, 8-order) or Rush (60-second, 12-order) shift to prepare customer orders in sequence. Rush has longer orders and shorter patience; Classic keeps its previous rules. The parrot still adds two orders and the other staff keep their benefits. Serve quickly to build combos and earn tips. The shift costs one energy for rewards; practice remains free with no coin reward. Personal bests for orders and combos are saved separately for each challenge, including practice.
- Upgrade stations, teach signature dishes, hire a hamster cashier, raccoon cleaner or parrot greeter, and decorate the shop.
- A **rush** triples shop income for 15 minutes.
- Serving a customer or playing a game starts 10 minutes of double passive shop income. Every game extends the active window, up to one hour.

### Daily goals and weekly history

- **Check-in:** collect a rising daily coin reward and energy; every seventh streak day gives a larger energy reward.
- **Events:** draw one of ten world events each day. Complete its four specific game missions, claim the individual rewards and then collect the event chest. The Events page shows claimed/ready counts and a one-click **Claim ready rewards** action, which also collects the chest when unlocked. The usual individual claims still work. Locked missions and insufficient energy have explanatory tooltips. Progress resets at local midnight; collected trophies remain.
- **Badges:** collect achievements for milestones such as catching a whale or reaching a 2048 tile.
- **Week:** review the last seven days of water, walk and toilet-break counts, your water streak and game records.

## Salary Dashboard

Right-click the pet and choose **Salary Dashboard…**. Enter your monthly salary in SGD, work hours and lunch break, then click **Save**.

- Earnings count on weekdays and pause during lunch and Singapore public holidays.
- Enter a price to estimate how long you would work to earn that amount.
- These figures are estimates, not a payslip.

## Reminders

Right-click the pet and choose **My Reminders…** to add reminders such as “15:00 Go for a walk” or “10:00 Meeting.” Set one to repeat daily, on weekdays or once. The pet waves and shows the reminder; a notification appears if you allow notifications.

## Avatars and accessories

The cat is included with the app. Other avatars are downloaded from [avatar-work-pet-avatars](https://github.com/zhengtongxin/avatar-work-pet-avatars) when the app is online. New avatars added there can appear in the Avatar menu without an app update. Pet accessories are placed over the selected avatar.

## Updates

Automatic updates are on by default. The app checks for a new version and installs it when available. Toggle **Automatic updates** in the menu bar menu. If automatic updates are off, choose **Update Now** when the app offers a release. Your salary, counts and avatar are kept.

## Privacy

Salary, activity counts, pet progress, coins and game state are stored on your Mac. The app connects to GitHub to check for releases, download updates and load the optional avatar collection.

Mac only. There is no Windows version.

### Event collection

Open Events → Event collection to view every event and its named chest, collection count and total progress. The separate Badges tab keeps achievements visible without crowding the event list.
