import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let overlay = MissionControlOverlay()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(spaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        refreshTitle()
        overlay.start()
    }

    @objc private func spaceChanged() {
        refreshTitle()
    }

    @objc private func refreshTitle() {
        let title = Spaces.current().map(Names.name(for:)) ?? "Desktop"
        statusItem.button?.title = title
    }

    // Rebuild the menu every time it opens so it reflects added/removed desktops.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let spaces = Spaces.all()
        let multiDisplay = Set(spaces.map(\.displayIndex)).count > 1

        let rename = NSMenuItem(title: "Rename This Desktop…", action: #selector(renameCurrent), keyEquivalent: "r")
        rename.target = self
        menu.addItem(rename)
        menu.addItem(.separator())

        var lastDisplay = 0
        for space in spaces {
            if multiDisplay && space.displayIndex != lastDisplay {
                lastDisplay = space.displayIndex
                let header = NSMenuItem(title: "Display \(space.displayIndex)", action: nil, keyEquivalent: "")
                header.isEnabled = false
                menu.addItem(header)
            }
            let item = NSMenuItem(title: Names.name(for: space), action: #selector(renameFromMenu(_:)), keyEquivalent: "")
            item.target = self
            item.state = space.isCurrent ? .on : .off
            item.representedObject = space.storageKey
            item.toolTip = "Click to rename"
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let mc = NSMenuItem(title: "Show Names in Mission Control", action: #selector(toggleMC), keyEquivalent: "")
        mc.target = self
        mc.state = Settings.missionControlNames ? .on : .off
        menu.addItem(mc)

        menu.addItem(.separator())
        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Quit SpaceNamer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func renameCurrent() {
        if let s = Spaces.current() { promptRename(s) }
    }

    @objc private func renameFromMenu(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String,
              let s = Spaces.all().first(where: { $0.storageKey == key }) else { return }
        promptRename(s)
    }

    private func promptRename(_ space: Space) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Rename \(space.defaultName)"
        alert.informativeText = "Leave empty to reset to the default name."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = Names.name(for: space) == space.defaultName ? "" : Names.name(for: space)
        field.placeholderString = space.defaultName
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn {
            Names.setName(field.stringValue, for: space)
            refreshTitle()
            }
    }

    @objc private func toggleMC() { Settings.missionControlNames.toggle() }


    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            let a = NSAlert(error: error)
            a.informativeText = "Open at Login only works when running the bundled SpaceNamer.app."
            a.runModal()
        }
    }
}

// CLI: `SpaceNamer list` prints spaces and exits; otherwise run the menu bar app.
if CommandLine.arguments.dropFirst().first == "list" {
    for s in Spaces.all() {
        print("\(s.isCurrent ? "*" : " ") display \(s.displayIndex)  \(s.defaultName.padding(toLength: 18, withPad: " ", startingAt: 0))  \(Names.name(for: s))")
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
