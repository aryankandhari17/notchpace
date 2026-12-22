import AppKit
import PaceCore
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let model = NotchModel()
    private let listener = Listener()
    private var window: NotchWindow!
    private var status: NSStatusItem!
    private var watch: Timer?
    private var problem: String?
    private var manual = false
    private var previewing = false
    private let defaults = UserDefaults.standard

    private var auto: Bool {
        get { defaults.bool(forKey: "auto") }
        set { defaults.set(newValue, forKey: "auto") }
    }
    private var ignoreOthers: Bool {
        get { defaults.bool(forKey: "ignoreOthers") }
        set { defaults.set(newValue, forKey: "ignoreOthers") }
    }
    private var limit: Double {
        get { defaults.double(forKey: "limit") }
        set { defaults.set(newValue, forKey: "limit") }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        defaults.register(defaults: ["auto": true, "limit": Rules.limit, "ignoreOthers": true])
        model.limit = limit
        listener.ignoreOthers = ignoreOthers
        window = NotchWindow(model: model)
        window.orderFrontRegardless()

        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        updateIcon()

        listener.onReading = { [weak self] r in
            guard let self, !self.previewing else { return }
            // Redraw only on a visible change; readings arrive about 20 times a second.
            let pace = r.pace.map { $0.rounded() }
            if self.model.pace != pace { self.model.pace = pace }
            if self.model.tooFast != r.tooFast { self.model.tooFast = r.tooFast }
            let voice = (r.voice * 25).rounded() / 25
            if self.model.voice != voice { self.model.voice = voice }
        }
        listener.onProblem = { [weak self] text in
            self?.problem = text
            self?.manual = false
            self?.showState()
        }

        // Test hook: --file <recording> runs a recording instead of the mic.
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--file"), args.count > i + 1 {
            do { try listener.startFile(URL(fileURLWithPath: args[i + 1]), limit: limit) }
            catch { NSLog("Could not open test file: \(error)") }
            showState()
            return
        }
        // Test hook: --others prints how loud the Mac's own sound is, then quits.
        if args.contains("--others") {
            let others = OthersAudio()
            print("started:", others.start())
            Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in print("\(Int(others.level)) dB, \(others.slices) slices"); fflush(stdout) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { others.stop(); print("stopped"); exit(0) }
            return
        }
        watch = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.sync() }
        sync()
    }

    /// Listen when asked to, or when another app is using the mic.
    private func sync() {
        let wanted = manual || (auto && !CallWatcher.appsUsingMic().isEmpty)
        if !wanted { problem = nil }
        if wanted, !listener.running, problem == nil { listener.start(limit: limit) }
        if !wanted, listener.running { listener.stop() }
        showState()
    }

    private func showState() {
        let on = listener.running || previewing
        if model.visible != on { model.visible = on }
        if !on { model.pace = nil; model.tooFast = false; model.voice = 0 }
        updateIcon()
    }

    private func updateIcon() {
        let name = problem != nil ? "mic.slash" : listener.running ? "gauge.with.dots.needle.50percent" : "gauge.with.dots.needle.0percent"
        status.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "Notchpace")
        status.button?.appearsDisabled = !listener.running && problem == nil
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let state = problem ?? (listener.running ? "Listening" : auto ? "Waiting for a call" : "Off")
        menu.addItem(withTitle: state, action: nil, keyEquivalent: "")
        if problem != nil { add(menu, "Open Microphone Settings…", #selector(openMicSettings)) }
        menu.addItem(.separator())
        add(menu, "Listen Now", #selector(toggleManual), on: manual)
        add(menu, "Listen Automatically During Calls", #selector(toggleAuto), on: auto)
        add(menu, "Ignore Other People's Voices", #selector(toggleOthers), on: ignoreOthers)
        menu.addItem(.separator())
        let speeds = NSMenu()
        for (name, value) in [("Strict (150 words a minute)", 150.0), ("Recommended (160)", 160), ("Relaxed (180)", 180)] {
            let item = NSMenuItem(title: name, action: #selector(setLimit), keyEquivalent: "")
            item.target = self
            item.tag = Int(value)
            item.state = limit == value ? .on : .off
            speeds.addItem(item)
        }
        let parent = menu.addItem(withTitle: "Tell Me to Slow Down", action: nil, keyEquivalent: "")
        parent.submenu = speeds
        add(menu, "Preview", #selector(preview))
        add(menu, "Open at Login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Notchpace", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, on: Bool = false) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
    }

    @objc private func toggleManual() { manual.toggle(); problem = nil; sync() }
    @objc private func toggleAuto() { auto.toggle(); problem = nil; sync() }
    @objc private func toggleOthers() {
        ignoreOthers.toggle()
        listener.ignoreOthers = ignoreOthers
        if listener.running { listener.stop(); sync() }
    }
    @objc private func setLimit(_ item: NSMenuItem) {
        limit = Double(item.tag)
        model.limit = limit
        if listener.running { listener.stop(); sync() }
    }
    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSLog("Open at login failed: \(error)") }
    }
    @objc private func openMicSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!)
    }

    /// Walks through on track, slow, drifting, too fast, and back.
    @objc private func preview() {
        guard !previewing else { return }
        previewing = true
        showState()
        let steps: [(Double, Double, Bool)] = [(0.8, 135, false), (2.5, 92, false), (5, 135, false), (6.5, 165, false), (8, 175, true), (12, 135, false)]
        for (delay, pace, fast) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self.model.pace = pace; self.model.tooFast = fast }
        }
        // A stand-in voice, so the glow moves the way it does when you talk.
        let start = Date()
        let voice = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { _ in
            let t = Date().timeIntervalSince(start)
            self.model.voice = min(max(0, 0.5 + 0.35 * sin(t * 9) + 0.2 * sin(t * 23)), VoicePulse.strength)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 14) { voice.invalidate(); self.previewing = false; self.showState() }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
