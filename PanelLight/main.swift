import Cocoa
import Carbon
import IOKit

// MARK: - Hardware Backlight Controller (targets built-in AppleBacklightDisplay only)

final class BacklightController {
    private let key = "bklt" as CFString
    let minLevel: Float = 0.05
    let maxLevel: Float = 1.0
    let step: Float = 0.0625 // 1/16, matching macOS brightness steps

    private func builtInDisplayService() -> io_service_t {
        var iter: io_iterator_t = 0
        guard let matching = IOServiceMatching("IODisplayConnect") else { return 0 }
        let kr = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter)
        guard kr == KERN_SUCCESS else { return 0 }
        defer { IOObjectRelease(iter) }

        while true {
            let svc = IOIteratorNext(iter)
            if svc == 0 { break }
            var child: io_service_t = 0
            if IORegistryEntryGetChildEntry(svc, kIOServicePlane, &child) == KERN_SUCCESS {
                let isBuiltIn = IOObjectConformsTo(child, "AppleBacklightDisplay") != 0
                IOObjectRelease(child)
                if isBuiltIn {
                    return svc
                }
            }
            IOObjectRelease(svc)
        }
        return 0
    }

    func get() -> Float {
        let svc = builtInDisplayService()
        guard svc != 0 else { return 1.0 }
        defer { IOObjectRelease(svc) }
        var val: Float = 1.0
        if IODisplayGetFloatParameter(svc, 0, key, &val) == kIOReturnSuccess {
            return max(minLevel, min(maxLevel, val))
        }
        return 1.0
    }

    @discardableResult
    func set(_ value: Float) -> Float {
        let clamped = max(minLevel, min(maxLevel, value))
        let svc = builtInDisplayService()
        guard svc != 0 else { return clamped }
        defer { IOObjectRelease(svc) }
        IODisplaySetFloatParameter(svc, 0, key, clamped)
        UserDefaults.standard.set(clamped, forKey: "lastBrightness")
        return clamped
    }
}

// MARK: - Transient HUD Overlay

final class BrightnessHUD {
    private var window: NSPanel?
    private var levelBar = NSProgressIndicator()
    private var percentLabel = NSTextField(labelWithString: "100%")
    private var hideTimer: Timer?

    private func ensureWindow() -> NSPanel {
        if let w = window { return w }
        let width: CGFloat = 220
        let height: CGFloat = 68
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .fullScreenAuxiliary]

        let fx = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        fx.material = .hudWindow
        fx.state = .active
        fx.wantsLayer = true
        fx.layer?.cornerRadius = 14
        fx.layer?.masksToBounds = true

        let icon = NSImageView(frame: NSRect(x: 16, y: 34, width: 22, height: 22))
        icon.image = NSImage(systemSymbolName: "sun.max.fill", accessibilityDescription: "Brightness")
        icon.contentTintColor = .labelColor
        fx.addSubview(icon)

        let title = NSTextField(labelWithString: "Display Brightness")
        title.frame = NSRect(x: 44, y: 35, width: 120, height: 18)
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.textColor = .labelColor
        fx.addSubview(title)

        percentLabel.frame = NSRect(x: width - 56, y: 35, width: 42, height: 18)
        percentLabel.alignment = .right
        percentLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        percentLabel.textColor = .secondaryLabelColor
        fx.addSubview(percentLabel)

        levelBar.frame = NSRect(x: 16, y: 15, width: width - 32, height: 12)
        levelBar.isIndeterminate = false
        levelBar.minValue = 0
        levelBar.maxValue = 1
        levelBar.style = .bar
        fx.addSubview(levelBar)

        panel.contentView = fx
        window = panel
        return panel
    }

    func show(level: Float) {
        let panel = ensureWindow()
        levelBar.doubleValue = Double(level)
        percentLabel.stringValue = "\(Int((level * 100).rounded()))%"

        if let screen = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main {
            let f = screen.visibleFrame
            let x = f.midX - panel.frame.width / 2
            let y = f.minY + 90
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        panel.alphaValue = 1.0
        panel.orderFrontRegardless()

        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: 1.1, repeats: false) { [weak panel] _ in
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.25
                panel?.animator().alphaValue = 0.0
            }, completionHandler: {
                panel?.orderOut(nil)
            })
        }
    }
}

// MARK: - Launch Agent Helper

enum LoginItem {
    static let label = "local.panellight"
    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    static func setEnabled(_ enable: Bool) {
        if enable {
            let dir = plistURL.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let execPath = Bundle.main.executablePath ?? "/Applications/PanelLight.app/Contents/MacOS/PanelLight"
            let dict: [String: Any] = [
                "Label": label,
                "ProgramArguments": [execPath],
                "RunAtLoad": true,
                "KeepAlive": false
            ]
            if let data = try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0) {
                try? data.write(to: plistURL, options: .atomic)
            }
        } else {
            try? FileManager.default.removeItem(at: plistURL)
        }
    }
}

// MARK: - App Delegate

private weak var globalDelegate: AppDelegate?

private func hotKeyHandler(
    nextHandler: EventHandlerCallRef?,
    event: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    if status == noErr {
        DispatchQueue.main.async {
            if hotKeyID.id == 1 || hotKeyID.id == 3 {
                globalDelegate?.stepBrightness(-1)
            } else if hotKeyID.id == 2 || hotKeyID.id == 4 {
                globalDelegate?.stepBrightness(1)
            }
        }
    }
    return noErr
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let backlight = BacklightController()
    private let hud = BrightnessHUD()
    private var statusItem: NSStatusItem!
    private var slider: NSSlider!
    private var valueLabel: NSTextField!
    private var loginItemMenu: NSMenuItem!
    private var hotKeyRefs: [EventHotKeyRef?] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        globalDelegate = self

        let initial: Float
        if UserDefaults.standard.object(forKey: "lastBrightness") != nil {
            initial = backlight.set(UserDefaults.standard.float(forKey: "lastBrightness"))
        } else {
            initial = backlight.get()
        }

        setupMenuBar(initial: initial)
        registerHotKeys()
    }

    private func setupMenuBar(initial: Float) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = NSImage(systemSymbolName: "sun.max.fill", accessibilityDescription: "Brightness")
            btn.image?.isTemplate = true
        }

        let menu = NSMenu()

        // Custom slider row
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 60))

        let title = NSTextField(labelWithString: "Built-in Display")
        title.frame = NSRect(x: 14, y: 36, width: 150, height: 16)
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.textColor = .labelColor
        container.addSubview(title)

        valueLabel = NSTextField(labelWithString: "\(Int((initial * 100).rounded()))%")
        valueLabel.frame = NSRect(x: 176, y: 36, width: 50, height: 16)
        valueLabel.alignment = .right
        valueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        valueLabel.textColor = .secondaryLabelColor
        container.addSubview(valueLabel)

        let dimIcon = NSImageView(frame: NSRect(x: 14, y: 12, width: 16, height: 16))
        dimIcon.image = NSImage(systemSymbolName: "sun.min", accessibilityDescription: nil)
        dimIcon.contentTintColor = .secondaryLabelColor
        container.addSubview(dimIcon)

        slider = NSSlider(value: Double(initial), minValue: Double(backlight.minLevel), maxValue: 1.0, target: self, action: #selector(sliderChanged(_:)))
        slider.frame = NSRect(x: 34, y: 9, width: 172, height: 22)
        slider.isContinuous = true
        container.addSubview(slider)

        let brightIcon = NSImageView(frame: NSRect(x: 210, y: 12, width: 16, height: 16))
        brightIcon.image = NSImage(systemSymbolName: "sun.max.fill", accessibilityDescription: nil)
        brightIcon.contentTintColor = .secondaryLabelColor
        container.addSubview(brightIcon)

        let sliderItem = NSMenuItem()
        sliderItem.view = container
        menu.addItem(sliderItem)

        menu.addItem(.separator())

        let hintItem = NSMenuItem(title: "Keys: ⌥F9 / ⌥F10  or  ⌃⌥- / ⌃⌥=", action: nil, keyEquivalent: "")
        hintItem.isEnabled = false
        menu.addItem(hintItem)

        let fullItem = NSMenuItem(title: "Set to 100%", action: #selector(setFull), keyEquivalent: "")
        fullItem.target = self
        menu.addItem(fullItem)

        menu.addItem(.separator())

        loginItemMenu = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
        loginItemMenu.target = self
        loginItemMenu.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(loginItemMenu)

        let quitItem = NSMenuItem(title: "Quit PanelLight", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func registerHotKeys() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(GetApplicationEventTarget(), hotKeyHandler, 1, &eventType, nil, nil)

        let bindings: [(UInt32, UInt32, UInt32)] = [
            // id, keyCode, modifiers
            (1, UInt32(kVK_F9), UInt32(optionKey)),                     // ⌥F9  down
            (2, UInt32(kVK_F10), UInt32(optionKey)),                    // ⌥F10 up
            (3, UInt32(kVK_ANSI_Minus), UInt32(controlKey | optionKey)), // ⌃⌥- down
            (4, UInt32(kVK_ANSI_Equal), UInt32(controlKey | optionKey)), // ⌃⌥= up
        ]

        let sig = OSType(0x504C4754) // 'PLGT'
        for (id, keyCode, mods) in bindings {
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: sig, id: id)
            let status = RegisterEventHotKey(keyCode, mods, hkID, GetApplicationEventTarget(), 0, &ref)
            if status == noErr {
                hotKeyRefs.append(ref)
            }
        }
    }

    @objc private func sliderChanged(_ sender: NSSlider) {
        let level = backlight.set(Float(sender.doubleValue))
        valueLabel.stringValue = "\(Int((level * 100).rounded()))%"
    }

    func stepBrightness(_ direction: Int) {
        let current = backlight.get()
        let target = backlight.set(current + Float(direction) * backlight.step)
        slider.doubleValue = Double(target)
        valueLabel.stringValue = "\(Int((target * 100).rounded()))%"
        hud.show(level: target)
    }

    @objc private func setFull() {
        let level = backlight.set(1.0)
        slider.doubleValue = Double(level)
        valueLabel.stringValue = "100%"
        hud.show(level: level)
    }

    @objc private func toggleLogin() {
        let next = !LoginItem.isEnabled
        LoginItem.setEnabled(next)
        loginItemMenu.state = next ? .on : .off
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
