# Avatar Work Pet

A floating macOS companion for shift earnings and daily habits. Moyu’s salary tools are built into the pet with Swift and AppKit. The entire app works offline: no Electron, embedded website, account, server, or external packages.

## Build and launch

On macOS 12 or later with Xcode Command Line Tools installed, run from the project directory:

```sh
./build.sh
open 'build/Avatar Work Pet.app'
```

The build creates a standalone, locally signed app for your Mac's architecture. You can move it to Applications. It has no Dock icon: **right-click the pet** or click the **paw in the macOS menu bar** for settings or to quit.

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
