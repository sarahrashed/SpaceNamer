import AppKit

/// Shows your desktop names along the top of each screen while Mission Control is open.
/// macOS doesn't announce Mission Control, so this checks the Dock's windows a few
/// times a second: when Mission Control opens the Dock adds full-screen windows at layer 18.
final class MissionControlOverlay {
    private var timer: Timer?
    private var panels: [NSPanel] = []
    private var isOpen = false

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.check() }
    }

    private func check() {
        let open = Settings.missionControlNames && Self.missionControlIsOpen()
        guard open != isOpen else { return }
        isOpen = open
        open ? show() : hide()
    }

    static func missionControlIsOpen() -> Bool {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return false }
        return list.contains {
            ($0["kCGWindowOwnerName"] as? String) == "Dock" && ($0["kCGWindowLayer"] as? Int) == 18
        }
    }

    private func show() {
        hide()
        let byDisplay = Dictionary(grouping: Spaces.all(), by: \.displayIndex)
        for (_, spaces) in byDisplay.sorted(by: { $0.key < $1.key }) {
            guard let screen = spaces.first?.screen else { continue }
            panels.append(makePanel(spaces: spaces, screen: screen))
        }
    }

    private func hide() {
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
    }

    private func makePanel(spaces: [Space], screen: NSScreen) -> NSPanel {
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)

        for space in spaces {
            let label = NSTextField(labelWithString: Names.name(for: space))
            label.font = .systemFont(ofSize: 15, weight: space.isVisibleOnDisplay ? .bold : .medium)
            label.textColor = .white
            let pill = NSView()
            pill.wantsLayer = true
            pill.layer?.cornerRadius = 8
            pill.layer?.backgroundColor = space.isVisibleOnDisplay
                ? NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor
                : NSColor(white: 1, alpha: 0.12).cgColor
            label.translatesAutoresizingMaskIntoConstraints = false
            pill.addSubview(label)
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 12),
                label.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -12),
                label.topAnchor.constraint(equalTo: pill.topAnchor, constant: 5),
                label.bottomAnchor.constraint(equalTo: pill.bottomAnchor, constant: -5),
            ])
            stack.addArrangedSubview(pill)
        }

        let size = stack.fittingSize
        let bg = NSView(frame: NSRect(origin: .zero, size: size))
        bg.wantsLayer = true
        bg.layer?.backgroundColor = NSColor(white: 0.1, alpha: 0.8).cgColor
        bg.layer?.cornerRadius = 14
        stack.frame = bg.bounds
        bg.addSubview(stack)

        // Just below Mission Control's row of desktops at the top of the screen.
        let frame = NSRect(x: screen.frame.midX - size.width / 2,
                           y: screen.frame.maxY - size.height - 110,
                           width: size.width, height: size.height)
        let p = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.level = .popUpMenu
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        p.contentView = bg
        p.orderFrontRegardless()
        return p
    }
}
