import Foundation
import CoreGraphics
import AppKit

// Private CoreGraphics (SkyLight) calls used to read Mission Control's Spaces.
// They are read-only and need no special permissions.
@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> Int32

@_silgen_name("CGSGetActiveSpace")
private func CGSGetActiveSpace(_ cid: Int32) -> Int

@_silgen_name("CGSCopyManagedDisplaySpaces")
private func CGSCopyManagedDisplaySpaces(_ cid: Int32) -> CFArray

struct Space {
    let id: Int            // ManagedSpaceID
    let uuid: String       // stable across reboots (empty for the very first desktop)
    let index: Int         // 1-based position on its display, as Mission Control numbers it
    let displayIndex: Int  // 1-based display number
    let displayID: String  // display UUID from Mission Control ("Main" on some setups)
    let isFullscreen: Bool
    let appName: String?   // for full-screen desktops: the app(s) shown, e.g. "Microsoft Outlook"
    let isCurrent: Bool          // the focused space (where you're working)
    let isVisibleOnDisplay: Bool // the space currently shown on its display

    /// Key used to store the name. The first desktop has no uuid, so it gets a fixed key.
    var storageKey: String { uuid.isEmpty ? "main-desktop-\(displayIndex)" : uuid }

    var defaultName: String {
        isFullscreen ? (appName ?? "Fullscreen App \(index)") : "Desktop \(index)"
    }

    /// The NSScreen this space lives on.
    var screen: NSScreen? {
        if displayID == "Main" { return NSScreen.screens.first }
        return NSScreen.screens.first { screenUUID($0) == displayID }
            ?? NSScreen.screens[safe: displayIndex - 1]
    }
}

private func screenUUID(_ screen: NSScreen) -> String? {
    guard let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
          let uuid = CGDisplayCreateUUIDFromDisplayID(num.uint32Value)?.takeRetainedValue() else { return nil }
    return CFUUIDCreateString(nil, uuid) as String
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

enum Spaces {
    static func all() -> [Space] {
        let cid = CGSMainConnectionID()
        let active = CGSGetActiveSpace(cid)
        guard let displays = CGSCopyManagedDisplaySpaces(cid) as? [[String: Any]] else { return [] }

        var result: [Space] = []
        for (d, display) in displays.enumerated() {
            let displayID = display["Display Identifier"] as? String ?? ""
            let shown = (display["Current Space"] as? [String: Any])?["ManagedSpaceID"] as? Int
            let spaces = display["Spaces"] as? [[String: Any]] ?? []
            var desktopCount = 0
            var fullscreenCount = 0
            for s in spaces {
                let id = (s["ManagedSpaceID"] as? Int) ?? (s["id64"] as? Int) ?? 0
                let fullscreen = (s["type"] as? Int ?? 0) == 4
                let idx: Int
                if fullscreen { fullscreenCount += 1; idx = fullscreenCount }
                else { desktopCount += 1; idx = desktopCount }
                result.append(Space(
                    id: id,
                    uuid: s["uuid"] as? String ?? "",
                    index: idx,
                    displayIndex: d + 1,
                    displayID: displayID,
                    isFullscreen: fullscreen,
                    appName: fullscreen ? appName(of: s) : nil,
                    isCurrent: id == active,
                    isVisibleOnDisplay: id == shown
                ))
            }
        }
        return result
    }

    /// Name of the app(s) in a full-screen desktop; split view gives "App A + App B".
    private static func appName(of space: [String: Any]) -> String? {
        let tiles = (space["TileLayoutManager"] as? [String: Any])?["TileSpaces"] as? [[String: Any]] ?? []
        var names: [String] = []
        for tile in tiles {
            let name = tile["appName"] as? String
                ?? (tile["pid"] as? Int).flatMap { NSRunningApplication(processIdentifier: pid_t($0))?.localizedName }
            if let name, !names.contains(name) { names.append(name) }
        }
        return names.isEmpty ? nil : names.joined(separator: " + ")
    }

    static func current() -> Space? { all().first { $0.isCurrent } }
}

enum Names {
    private static let key = "spaceNames"
    private static var store: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func customName(for space: Space) -> String? { store[space.storageKey] }

    static func name(for space: Space) -> String {
        store[space.storageKey] ?? space.defaultName
    }

    static func setName(_ name: String?, for space: Space) {
        var s = store
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        s[space.storageKey] = trimmed.isEmpty ? nil : trimmed
        store = s
    }
}

enum Settings {
    static var missionControlNames: Bool {
        get { UserDefaults.standard.object(forKey: "missionControlNames") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "missionControlNames") }
    }
}
