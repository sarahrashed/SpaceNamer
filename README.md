# SpaceNamer

A tiny macOS menu-bar app that lets you name your desktops (Spaces).

macOS doesn't let apps change the "Desktop 1, Desktop 2" labels in Mission Control, so SpaceNamer shows your names in two places instead:

- **Menu bar:** the name of the desktop you're on. Click it to rename any desktop.
- **Mission Control:** a row of your desktop names below the desktops bar at the top of each screen, with the current desktop highlighted.

Full-screen desktops are named after their app (for example "Microsoft Outlook", or "Safari + Notes" in split view) unless you rename them.

## Install

Requires macOS 13 or later and the Swift toolchain (Xcode or Command Line Tools).

```bash
git clone https://github.com/sarahrashed/SpaceNamer.git
cd SpaceNamer
./build-app.sh --install
open ~/Applications/SpaceNamer.app
```

Turn on **Open at Login** in its menu to start it automatically.

## Use

Click the name in the menu bar:

- **Rename This Desktop…** (⌘R) names the desktop you're on. Leave it empty to reset.
- Click any desktop in the list to rename it.
- **Show Names in Mission Control** turns the Mission Control row on or off.

To print your desktops and their names in Terminal:

```bash
~/Applications/SpaceNamer.app/Contents/MacOS/SpaceNamer list
```

## How it works

SpaceNamer reads your Spaces with private, read-only CoreGraphics calls (`CGSCopyManagedDisplaySpaces`, `CGSGetActiveSpace`). It needs no special permissions and doesn't change any system settings. Names are stored per desktop in the app's preferences (`local.spacenamer`), so they survive reboots. If you delete a desktop and make a new one, the new one starts with its default name.

macOS has no notification for Mission Control opening, so SpaceNamer checks the Dock's windows a few times a second and shows the names when Mission Control's windows appear.
