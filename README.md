# Avatar Work Pet

A floating desktop pet for macOS that tracks your workday, helps you build healthy breaks, and gives you a small collection of games and a pet-run shop. Your game coins are virtual and have no cash value.

![The pet card](docs/card.jpg)

## Current source update

The current release is **6.25.7 (build 84)**. Shop stations can now upgrade beyond level 10, with higher prices and visible rank milestones. The Luxury collection has three high-cost display pieces that appear on the shop scene, and the collection shows owned progress and selected display items.

Mini games, Lucky Dice, Deal or No Deal, and Higher or Lower use reward multipliers that rise with lifetime coins spent, with shop progression adding up to two more multipliers. At 61T spent, the new spending milestones give ×13, with shop progression adding up to two more multipliers for ×15 before the full-pet bonus. Spending continues to scale up to ×18 at 1P. Table-game net winnings are capped at 1T coins per day so mini games remain a worthwhile way to earn. The cap starts from the first round after this update; earlier daily results remain visible and do not block new payouts. Existing coin and energy balances are preserved.

Existing installations receive a one-time 100T coin gift in v6.25.6 and an additional one-time 50T coin gift in v6.25.7, while saved balances are preserved. Casino daily net profit is capped at 1T coins. Feeding is limited to five times per day; its energy reward can exceed the 30-point base pool. The v6.25.1 release adds permanent spending-based game multipliers, extends them beyond 50T, and displays the current multiplier and next spending milestone in the Luxury collection.
## Install

[Download the latest release](https://github.com/zhengtongxin/avatar-work-pet/releases/tag/v6.25.7).

Requires macOS 12 or later. Open **Terminal**, paste this line, and press Return:

```sh
curl -fL https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip -o /tmp/pet.zip && { pkill -x AvatarWorkPet; sleep 1; rm -rf '/Applications/Avatar Work Pet.app'; ditto -x -k /tmp/pet.zip /Applications && open '/Applications/Avatar Work Pet.app'; }
```

The app has no Dock icon. Look for the floating pet or the **paw in the menu bar**.

## The desktop pet

- Click the pet to open or collapse its card. Drag the pet or card to move it.
- The card shows your estimated earnings for today. Click the eye to hide the amount.
- Log water, walks and toilet breaks with the buttons. Each count can be undone with **−**; counts reset daily.
- The pet can remind you to drink water or take a walk during work. Set the interval in **Water & Walk Reminders**.
- Click **🥠 Draw today's fortune** for a daily fortune and 2 energy.
- Right-click the pet or click the menu bar paw to change avatars, choose a language, open settings or quit.
- The app supports English and Chinese. It follows your Mac's language until you choose one yourself.

## Play

Click the **💰 coins** or **⚡ energy** on the pet to open Play. The sections are **Shop**, **Pet**, **Games**, **Tasks** and **Week**.

![Play, attached to the card](docs/play.jpg)

### Coins and energy

- **Coins** pay for pet snacks, accessories, shop upgrades and casino bets. Earn them from games and shop income.
- **Energy** is the play resource. The overall energy pool is capped at 30. A new day starts with 10 energy plus pet-level bonuses. It naturally restores 1 every 10 minutes up to the natural-recovery limit; a full pet restores it twice as quickly.
- Logging water, a walk or a toilet break can earn 1 energy, with a shared 30-minute cooldown and up to 15 successful activity rewards per day. Check-in, tasks, fortunes and successful games use the 30-energy pool cap. Feeding can add bonus energy above that cap.
- Feeding is limited to 5 times per day. Snacks can award up to 40 energy in total across those feedings. Any amount above the 30-energy pool is stored as bonus energy. A snack also adds pet XP and keeps the pet full for 6, 12 or 30 hours, depending on the snack.
- A full pet boosts active game rewards and passive shop income, and doubles natural energy recovery. Pet levels add daily energy and improve fishing luck.

### Games

The Games page has exactly two destinations: **Casino** and **Mini Games**. Most mini games use 1 energy. When energy is empty, games that allow practice do not pay coins. Lucky Dice uses 1 energy for every roll.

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

#### Casino

The Casino page shows six games directly: **Blackjack**, **Texas Hold’em**, **Player / Banker**, **Deal or No Deal**, **Higher or Lower** and **Lucky Dice**.

- **Blackjack:** beat the dealer without going over 21. The dealer stands on 17. Natural blackjack pays 3:2; a matching first two cards returns 2×; four-card 21 returns 2×; five cards below 21 return 3×; five-card 21 returns 5×. In a three-card hand, Ace counts as 1 or 10. Multipliers include the original wager.
- **Texas Hold’em:** play heads-up over four streets. The rival estimates its hand equity by simulating unknown hole cards and future community cards, then weighs that estimate against pot odds before calling, raising, betting or folding. The rival can fold at any stake when its estimated equity does not justify the call. All-in stays visible on every street and is capped at 10× the opening wager for the round. The cards, actions and wager summary stay in fixed positions on the screen.
- **Player / Banker:** choose a side and wager. The buttons use the selected amount; if your balance is below the default wager, the amount adjusts to fit your available coins.
- **Deal or No Deal:** choose a case, then open the others. The prize board crosses out amounts as they are revealed. The expert makes offers; accept one or continue. At the end, keep your case or swap it, then see the amount inside. One round is free each day; every additional round costs 10 energy.
- **Higher or Lower:** guess whether the next card is higher or lower. The screen shows your current card, correct guesses and energy; the round result shows your coin reward.
- **Lucky Dice:** spend 1 energy to roll. The screen shows the possible payout before you play and the result after the roll.
Casino bets use virtual coins, not energy. You can wager up to your current coin balance; wins return coins and losses remove the wager. If the app closes before a casino round settles, its outstanding wager is refunded once when the app next starts. Successful game rewards can increase with shop stars and pet care; some reward sources have daily limits.
### Shop

Your pet runs a food shop with six stations, from a lemonade stand to a tea bar.

- Stations earn passive coins while you work. Collect them from the till before it fills; staff can extend its capacity.
- A 45-second service shift asks you to prepare customer orders in sequence. Serve quickly to build combos and earn tips.
- Upgrade stations, teach signature dishes, hire a hamster cashier, raccoon cleaner or parrot greeter, and decorate the shop.
- A **rush** triples shop income for 15 minutes.
- Serving a customer or playing a game starts 10 minutes of double passive shop income. Every game extends the active window, up to one hour.

### Daily goals and weekly history

- **Check-in:** collect a rising daily coin reward and energy; every seventh streak day gives a larger energy reward.
- **Tasks:** complete four rotating tasks, such as logging water, walking, feeding, fishing or playing. Claim each reward, then claim a completion bonus after all four.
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
