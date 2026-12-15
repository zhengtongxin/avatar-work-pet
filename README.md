# Avatar Work Pet

A floating macOS companion for salary earnings and daily habits. Moyu’s salary tools are built into the pet with Swift and AppKit. Everything works offline, with no account or server. The only connection it makes is a daily check for a new version.

### Install or update on a Mac

Open **Terminal** (press `⌘ Space` and type "Terminal"), paste this whole line and press Return:

```sh
curl -fL https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip -o /tmp/pet.zip && { pkill -x AvatarWorkPet; sleep 1; rm -rf '/Applications/Avatar Work Pet.app'; ditto -x -k /tmp/pet.zip /Applications && open '/Applications/Avatar Work Pet.app'; }
```

It downloads the latest version, puts it in Applications and opens it. If you already have the pet, it is replaced and your salary, counts and avatar are kept. Needs macOS 12 or later, on Apple silicon or Intel, and an administrator account.

Prefer not to use Terminal? [⬇️ Download the zip](https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip) and follow [Option 2](#option-2-download-the-zip).

## Install

| Your computer | Works? | What to do |
| --- | --- | --- |
| Mac, macOS 12 or later | Yes | Follow [Mac](#mac) below |
| Windows | Not yet | See [Windows](#windows) below |

### Mac

#### Option 1: Use Terminal

Use the [one-line command](#install-or-update-on-a-mac) at the top of this page. Files downloaded this way skip the macOS first-launch check, so only use the command from this page or from someone you trust.

#### Option 2: Download the zip

1. [Download Avatar-Work-Pet.zip](https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip) and unzip it.
2. Drag **Avatar Work Pet** into **Applications** and open it.
3. macOS blocks it the first time because the app is not notarized by Apple. If you trust this project, go to **System Settings → Privacy & Security** and click **Open Anyway**. On macOS 12, this is under **System Preferences → Security & Privacy → General**.

#### Option 3: Build it yourself

Run `xcode-select --install` in Terminal if you don't have Apple's developer tools yet. When that finishes:

```sh
cd ~ && git clone https://github.com/zhengtongxin/avatar-work-pet.git
cd avatar-work-pet && ./build.sh
mv 'build/Avatar Work Pet.app' /Applications/
open '/Applications/Avatar Work Pet.app'
```

#### Open, quit and start at login

- **Open:** press `⌘ Space` and type "Avatar Work Pet". There is no Dock icon while it runs; look for the floating card or the **paw in the menu bar**.
- **Settings or quit:** right-click the pet, or click the paw.
- **Start at login (macOS 13 or later):** right-click the pet and choose **Start at Login**. On macOS 12, add the app in **System Preferences → Users & Groups → Login Items**.

#### Update

From version 1.4, the pet checks GitHub once a day and tells you when a new version is out. You can also choose **Check for Updates…** in the menu. The check only reads the latest version number; your salary, counts and avatar are never sent.

- **Fastest:** click **Copy Terminal Command** in the reminder, paste it in Terminal and press Return.
- **Or** click **Download**, quit the pet, unzip the file, drag the app into **Applications** and choose **Replace**. You may need **Open Anyway** again.

If you built it yourself, quit the pet and run:

```sh
cd ~/avatar-work-pet && git pull && ./build.sh
rm -rf '/Applications/Avatar Work Pet.app'
mv 'build/Avatar Work Pet.app' /Applications/
open '/Applications/Avatar Work Pet.app'
```

#### Uninstall

Quit the pet, then move **Avatar Work Pet** from Applications to the Trash. To also erase its saved counts, salary settings and avatar:

```sh
defaults delete com.zhengtongxin.avatar-work-pet
rm -rf ~/Library/Application\ Support/AvatarWorkPet
```

### Windows

There is no Windows version yet. The app is built with AppKit, which only exists on macOS, so neither the app nor `build.sh` runs on Windows. Supporting Windows needs a separate version of the app.

## Daily activities and window controls

- **Click the avatar** to minimize the pet to just the avatar; click it again to expand. Drag the avatar to move it in either mode. The ring around the avatar shows how much of today's paid time is done. The pet remembers the mode, position and card size.
- Click 🚽, 🚶 or 💧 each time you take a toilet break, go for a walk or finish a bottle of water. Each click adds one. Clicked by mistake? Click the **−** to the left of the number. Counts are saved on this Mac and start at zero each day.
- Drag the card background to move it. Drag the bottom-right grip to change width and height independently.
- Choose **Hide Pet** to clear the desktop without quitting. Choose **Show Pet** from the menu-bar paw to bring it back.
- The card is translucent: Liquid Glass on macOS 26, frosted glass on older versions.
- Click the **eye** beside the amount to cover it when others can see your screen. Click it again to show it. The Salary Dashboard still shows it.

## Salary Dashboard (Moyu)

Right-click the pet or click the menu-bar paw and choose **Salary Dashboard…**. Enter a monthly salary in Singapore dollars (`4800` and `S$4,800` both work), set a daytime shift and optional unpaid lunch, then click **Save**. The floating pet uses the same calculation as the dashboard.

The dashboard shows live earnings, shift progress, the countdown, effective hourly and per-second pay, the month's scheduled workdays, and the next Singapore public holiday. Enter an item’s price to see how much **paid working time** it represents. Earnings pause during unpaid lunch and do not accrue on weekends or scheduled public holidays. The app uses Singapore time, regardless of the Mac’s time zone.

Monthly estimates split salary evenly across the month’s eligible workdays. They are not payslips and do not model CPF, overtime, leave or an employer’s individual holiday arrangements. Nothing is imported from the old Moyu account or uploaded. Enter your salary again on each Mac. Salary preferences are local, not a password-encrypted vault.

The offline calendar covers **2025–2027**, using [Singapore MOM’s public holiday dates](https://www.mom.gov.sg/employment-practices/public-holidays). It includes observed Mondays for a Sunday rest day, not employer-selected days off in lieu. Outside those years, the estimate excludes weekends only.

## Your avatar

- Right-click the pet and open **Avatar** to pick a cat, shiba, panda, rabbit, bear, frog, penguin or capybara.
- **Choose Photo…** uses your own PNG or JPEG. The pet keeps a scaled local copy, so you can move the original. **Delete My Photo** removes the copy.
- Settings and window position use macOS preferences under `com.zhengtongxin.avatar-work-pet`. The custom image lives in `~/Library/Application Support/AvatarWorkPet/avatar.png`. Neither is part of the repository.

## Run the offline tests

Run `./test.sh` for the activity and salary tests. In a logged-in macOS desktop session, run `./test.sh --desktop` to also exercise the native dashboard window and activity buttons. GitHub Actions runs all of them on a Mac for every push.

## Publish a new version

Raise `CFBundleShortVersionString` and `CFBundleVersion` in `Info.plist` and push to `main`. After the tests pass, GitHub Actions builds the app and publishes it as a release, and everyone's pet reminds them within a day.
