import Cocoa
import CoreGraphics

// MARK: - CGS private API for background cursor hiding
//
// By default, CGDisplayHideCursor only hides the cursor while this process
// is the frontmost/key application. Setting the "SetsCursorInBackground"
// property on this process's CGS connection (an undocumented flag) lets
// CGDisplayHideCursor / CGDisplayShowCursor keep working even while this
// app is running in the background as a menu-bar-only agent.

@_silgen_name("CGSMainConnectionID")
func CGSMainConnectionID() -> Int32

@_silgen_name("CGSSetConnectionProperty")
func CGSSetConnectionProperty(_ cid: Int32, _ targetCID: Int32, _ key: CFString, _ value: CFTypeRef) -> Int32

func enableBackgroundCursorHiding() {
    let cid = CGSMainConnectionID()
    let key = "SetsCursorInBackground" as CFString
    let result = CGSSetConnectionProperty(cid, cid, key, kCFBooleanTrue)
    if result != 0 {
        print("Warning: CGSSetConnectionProperty failed with code \(result)")
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var cursorHidden = false
    private var enabled = true

    // NOTE: exact default values from the original build weren't
    // recoverable from the binary (literals aren't preserved as
    // strings) — these are reasonable stand-ins. Adjust freely.
    private var idleThreshold: Double = 3.0
    private var thresholds: [Double] = [1, 2, 3, 5, 10, 15, 30]

    private let enabledDefaultsKey = "enabled"
    private let thresholdDefaultsKey = "idleThreshold"

    func applicationDidFinishLaunching(_ notification: Notification) {
        enableBackgroundCursorHiding()

        let defaults = UserDefaults.standard
        if defaults.object(forKey: enabledDefaultsKey) != nil {
            enabled = defaults.bool(forKey: enabledDefaultsKey)
        }
        if defaults.object(forKey: thresholdDefaultsKey) != nil {
            let saved = defaults.double(forKey: thresholdDefaultsKey)
            if saved > 0 { idleThreshold = saved }
        }

        setupStatusItem()
        startTimer()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem?.button?.image = NSImage(
            systemSymbolName: "cursorarrow.slash",
            accessibilityDescription: "Cursor Idle Hider"
        )
        rebuildMenu()
    }

    private func rebuildMenu() {
        let menu = NSMenu()

        let toggleItem = NSMenuItem(
            title: enabled ? "Disable" : "Enable",
            action: #selector(toggleEnabled(_:)),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        for value in thresholds {
            let item = NSMenuItem(
                title: "\(formatted(value)) s",
                action: #selector(setThreshold(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = value
            item.state = (value == idleThreshold) ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        statusItem?.menu = menu
    }

    private func formatted(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
    }

    @objc private func toggleEnabled(_ sender: NSMenuItem) {
        enabled.toggle()
        UserDefaults.standard.set(enabled, forKey: enabledDefaultsKey)
        if !enabled {
            showCursor()
        }
        rebuildMenu()
    }

    @objc private func setThreshold(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? Double else { return }
        idleThreshold = value
        UserDefaults.standard.set(idleThreshold, forKey: thresholdDefaultsKey)
        rebuildMenu()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkIdle()
        }
    }

    private func checkIdle() {
        guard enabled else { return }
        let idleSeconds = CGEventSource.secondsSinceLastEventType(
            .combinedSessionState,
            eventType: .mouseMoved
        )
        if idleSeconds >= idleThreshold {
            hideCursor()
        } else {
            showCursor()
        }
    }

    private func hideCursor() {
        guard !cursorHidden else { return }
        CGDisplayHideCursor(CGMainDisplayID())
        cursorHidden = true
    }

    private func showCursor() {
        guard cursorHidden else { return }
        CGDisplayShowCursor(CGMainDisplayID())
        cursorHidden = false
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu-bar-only, no Dock icon
app.run()
