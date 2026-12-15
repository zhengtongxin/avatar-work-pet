# Avatar Work Pet

A floating macOS companion for shift earnings and daily habits. Moyu’s salary tools are built into the pet with Swift and AppKit. The entire app works offline: no Electron, embedded website, account, server, or external packages.

## Install

| Your computer | Works? | What to do |
| --- | --- | --- |
| Mac, macOS 12 or later | Yes | Follow [Mac](#mac) below |
| Windows | Not yet | See [Windows](#windows) below |

### Mac

#### Option 1: Install from GitHub

Works on Apple silicon and Intel Macs.

1. Open **Terminal** and install Apple's developer tools. Skip this if you already have them.

   ```sh
   xcode-select --install
   ```

2. When that finishes, download, build and open the app:

   ```sh
   cd ~ && git clone https://github.com/zhengtongxin/avatar-work-pet.git
   cd avatar-work-pet && ./build.sh
   mv 'build/Avatar Work Pet.app' /Applications/
   open '/Applications/Avatar Work Pet.app'
   ```

#### Option 2: Get a copy from a friend

The app only runs on the same type of chip it was built on: Apple silicon (M1 or later) or Intel. If yours is different, use Option 1.

1. Your friend right-clicks **Avatar Work Pet** in Applications, chooses **Compress**, and sends you the zip.
2. Unzip it and drag the app into **Applications**.
3. Open it. macOS blocks it the first time because the app is not notarized by Apple. If you trust the person who sent it, go to **System Settings → Privacy & Security** and click **Open Anyway**. On macOS 12, this is under **System Preferences → Security & Privacy → General**.

#### Open, quit and start at login

- **Open:** press `⌘ Space` and type "Avatar Work Pet". There is no Dock icon while it runs; look for the floating card or the **paw in the menu bar**.
- **Settings or quit:** right-click the pet, or click the paw.
- **Start at login (macOS 13 or later):** add the app in **System Settings → General → Login Items**. On macOS 12, use **System Preferences → Users & Groups → Login Items**.

#### Update

Quit the pet from the paw first. Your counts, settings and avatar are kept.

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

- **Click the avatar** to minimize the pet to just the avatar; click it again to expand. Drag the avatar to move it in either mode. The pet remembers the mode, position and card size.
- Click 🚽, 🚶 or 💧 to add one toilet visit, walk or bottle of water. The fill and number show progress to five for the current local day. Use **Undo One Today** if you clicked by mistake. Counts are saved on this Mac and start at zero each day.
- Drag the card background to move it. Drag the bottom-right grip to change width and height independently. **Restore Default Size** returns to the original proportions.
- Choose **Hide Pet** to clear the desktop without quitting. Choose **Show Pet** from the menu-bar paw to bring it back.

## Salary Dashboard (Moyu)

Right-click the pet or click the menu-bar paw and choose **Salary Dashboard…**. Enter a monthly salary in Singapore dollars, set a daytime shift and optional unpaid lunch, then click **Save & Use Monthly Pay**. The floating pet then uses the same salary calculation as the dashboard. **Use Hourly Pay** restores the pet’s original hourly schedule.

The dashboard shows live earnings, shift progress, the countdown, effective hourly and per-second pay, the month's scheduled workdays, and the next Singapore public holiday. Enter an item’s price to see how much **paid working time** it represents. Earnings pause during unpaid lunch and do not accrue on weekends or scheduled public holidays. Monthly mode uses Singapore time, regardless of the Mac’s time zone.

Monthly estimates split salary evenly across the month’s eligible workdays. They are not payslips and do not model CPF, overtime, leave or an employer’s individual holiday arrangements. Nothing is imported from the old Moyu account or uploaded. Enter your salary again on each Mac. Salary preferences are local, not a password-encrypted vault.

The offline calendar covers **2025–2027**, using [Singapore MOM’s public holiday dates](https://www.mom.gov.sg/employment-practices/public-holidays). It includes observed Mondays for a Sunday rest day, not employer-selected days off in lieu. Outside those years, the estimate excludes weekends only.

## Your pet and shift

- **Choose Avatar…** imports a PNG or JPEG. The pet keeps a scaled local copy, so you can move the original. **Restore Default Avatar** removes the copy.
- In hourly mode, **Hourly Pay & Shift…** sets hourly pay in your local currency and a daily start and end time. The default is 25 per hour, 09:00–17:00. An end earlier than the start means an overnight shift.
- Earnings count only scheduled time elapsed since local midnight, including the morning portion of an overnight shift. Before a shift, the timer points to its scheduled end; after a daytime shift, it stops at zero. The estimate excludes breaks, overtime premiums and taxes. Changing settings recalculates today's estimate immediately.
- Settings and window position use macOS preferences under `com.zhengtongxin.avatar-work-pet`. The custom image lives in `~/Library/Application Support/AvatarWorkPet/avatar.png`. Neither is part of the repository.

## Run the offline tests

Run `./test.sh` for the hourly shift, activity, and monthly payroll tests. In a logged-in macOS desktop session, run `./test.sh --desktop` to also exercise the native dashboard window and activity buttons.
