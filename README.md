# Avatar Work Pet

A small, draggable macOS companion that floats above regular windows and shows today's estimated gross earnings and the time until your shift ends. Built with Swift and AppKit; no Electron, network service or external packages.

## Build and launch

On macOS 12 or later with Xcode Command Line Tools installed, run from the project directory:

```sh
./build.sh
open 'build/Avatar Work Pet.app'
```

The build creates a standalone, locally signed app for your Mac's architecture. You can move it to Applications. It has no Dock icon: **right-click the pet** for settings or to quit. Drag the card to reposition it.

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
```
