# Avatar Work Pet

A floating macOS companion for shift earnings and daily habits. Built with Swift and AppKit; no Electron or external packages. The pet works offline. The optional Moyu window uses Apple's WebKit to open the hosted Moyu app.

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
- **Open Moyu…** opens the hosted Moyu app in a separate window. It needs an internet connection; sign in there if you use a Moyu account. Desktop counters, avatar and pay settings are not sent to Moyu, and Moyu salary data is not imported.

## Your pet and shift

- **Choose Avatar…** imports a PNG or JPEG. The pet keeps a scaled local copy, so you can move the original. **Restore Default Avatar** removes the copy.
- **Pay & Shift…** sets hourly pay in your local currency and a daily start and end time. The default is 25 per hour, 09:00–17:00. An end earlier than the start means an overnight shift.
- Earnings count only scheduled time elapsed since local midnight, including the morning portion of an overnight shift. Before a shift, the timer points to its scheduled end; after a daytime shift, it stops at zero. The estimate excludes breaks, overtime premiums and taxes. Changing settings recalculates today's estimate immediately.
- Settings and window position use macOS preferences under `com.zhengtongxin.avatar-work-pet`. The custom image lives in `~/Library/Application Support/AvatarWorkPet/avatar.png`. Neither is part of the repository.

## Check shift calculations

```sh
mkdir -p build/module-cache
xcrun swiftc -module-cache-path build/module-cache Sources/Shift.swift Tests/main.swift -o build/shift-tests
build/shift-tests
xcrun swiftc -module-cache-path build/module-cache Sources/ActivityLog.swift Tests/ActivityTests.swift -o build/activity-tests
build/activity-tests
```
