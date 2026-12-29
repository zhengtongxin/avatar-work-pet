# Avatar Work Pet

A small floating pet for your Mac that shows what you have earned today and counts your toilet breaks, walks and water.

![The pet card](docs/card.jpg)

## Install

Needs macOS 12 or later. Open **Terminal**, paste this line and press Return:

```sh
curl -fL https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip -o /tmp/pet.zip && { pkill -x AvatarWorkPet; sleep 1; rm -rf '/Applications/Avatar Work Pet.app'; ditto -x -k /tmp/pet.zip /Applications && open '/Applications/Avatar Work Pet.app'; }
```

The pet opens when it finishes. There is no Dock icon: look for the floating card or the **paw in the menu bar**.

## Use

- **Desktop pet:** the full-body character floats directly on your desktop, without a circle or card. Click it to open the work card; click the character again to return. Your last choice is remembered. Custom photos keep their portrait crop.
- **Move:** drag the card or the avatar.
- **Count:** click 🚽, 🚶 or 💧 to add one. Click **−** to take one off. Counts reset each day.
- **Reminders:** while you are at work, the pet reminds you to drink water or take a walk every hour. Change this under **Water & Walk Reminders** in the menu.
- **Hide earnings:** click the eye beside the amount.
- **Fortune:** click **🥠 Draw today's fortune** under the avatar. It stays on the card for the day and gives 2 energy. There are 128 fortunes, with no repeats within the last 30 draws.
- **End of work:** the pet celebrates and shows what you earned that day.
- **Menu:** right-click the pet or click the paw to change the avatar, start at login or quit.
- **Language · 语言:** English or 中文, under **Language · 语言** in the menu. It follows your Mac until you choose.

## Play

Click the **💰 coins and ⚡ energy** on the avatar. Play opens right under the card, with four sections: **Pet**, **Games**, **Tasks** and **Week**.

![Play, attached to the card](docs/play.jpg)

- **Energy:** logging water, a walk or a toilet break gives 1 energy, at most once every 30 minutes and 15 a day. Start each day with 10 (plus pet level bonuses); naturally recover 1 every 10 minutes up to 12 plus level bonuses, or every 5 minutes when fed. Earn 1 extra energy for every two successful game rewards, up to 6 daily.
- **Mine:** a 30-second dig costs 1 energy. With no energy you can still dig, for half the coins. Drop the swinging claw on gold and diamonds; rocks only waste time. This is the main way to earn coins.
- **Fishing:** a cast costs 1 energy; with none, the catch sells for half. Wait for the bite and reel in; the faster you reel, the better the fish. Then sell your catch for coins.
- **Shop:** your pet runs a little food shop. Buy and upgrade six stations, from a lemonade stand to a tea bar. It earns a reduced passive income while you work; the till holds 8 hours. Run a 45-second service challenge: prepare orders in sequence, earn tips and build customer combos. Manage upgrades, employees and decorations on a separate screen. Teach each station its signature dish, hire a hamster cashier (auto-service and +2 base coins per cafe order), a raccoon cleaner (12-hour till and +2 seconds of customer patience), and a parrot greeter (faster arrivals and 10 orders per shift), and decorate. Call a rush for 15 minutes of triple income. A little picture shows your pet at the counter, what is on sale, who is waiting and how full the till is. Serve waiting customers or play any game for 10 minutes of double passive income. Active game rewards scale with shop stars (up to ×12).
- **Sleepy Moles:** uncover the field without waking the ten moles hidden under it. Numbers tell you how many are next door.
- **Pet:** snacks restore 2, 4 or 8 energy, keep your pet full (6, 12 or 30 hours) and level it up. A full pet makes games pay 50% more, passive income 20% more, and doubles energy recovery; a hungry one shows 🍽️ and naps. Each level up to 6 gives 1 more energy every morning and better luck at the pond. Save up for a bow, hat or crown.
- **Snake, Match and Mewdoku:** three more ways to earn coins, 1 energy a game. Every game follows your avatar: a cat plays Mewdoku and a shiba plays Dogdoku: put one pet in every row, every column and every coloured patch, without touching at the corners. Original 4, 6, 8, 10 and 20-wide boards each have one logically deducible solution. Click to cross out, double-click to place, and use undo or a logical hint. You have three hearts. Snake waits for your first key and pauses when you close Play; every fifth treat is golden. Matching pairs in a row and consecutive valuable mining finds earn combo bonuses.
- **Gomoku:** five in a row against a rival. A win pays 8 coins.
- **Snack Grab:** tap the treats that pop up for 25 seconds and leave the bombs. Every five consecutive treats earns a bonus; misses and bombs break the combo.
- **Check-in and badges:** check in every day for a rising coin reward and 3 energy (5 on every seventh streak day), and collect 12 badges for things like catching a whale or making 2048.
- **Tasks:** four small tasks a day, different every day (water, walks, games, feeding, fishing and more). Collect coins and 1 energy for each, and 6 coins plus 3 extra energy for all four. A 🎁 on the card means something is ready to collect.
- **2048:** the classic number puzzle. Every game pays at 512, 1024 and 2048.
- **Week:** your last 7 days of toilet breaks, walks and water, your water streak and your records in every game.

## Salary Dashboard

Right-click the pet and choose **Salary Dashboard…**. Enter your monthly salary in SGD (for example `2000`), your work hours and lunch break, then click **Save**.

- Earnings count on weekdays only and pause during lunch and Singapore public holidays (2025–2027).
- Enter a price to see how long you work to pay for it.
- The amounts are estimates, not a payslip.

## Reminders

Right-click the pet and choose **My Reminders…** to set your own, such as "15:00 Go for a walk" or "10:00 Meeting", every day, on weekdays or just once. At that time the pet waves and shows the reminder, and a notification appears if you allow them.

## Avatars

The cat comes with the app. The other avatars are downloaded from [avatar-work-pet-avatars](https://github.com/zhengtongxin/avatar-work-pet-avatars) the first time the app is online, and new ones added there appear in the Avatar menu without an app update.

## Update

The pet checks for a new version once a day. Click **Update Now** when it asks.

## Uninstall

Quit the pet and move **Avatar Work Pet** from Applications to the Trash.

## Privacy

Your salary, counts and avatar stay on your Mac. The only connection is the daily version check.

Mac only. There is no Windows version.
