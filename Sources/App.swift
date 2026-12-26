import SwiftUI

#if !PERDE_TESTS
    @main struct PerdeApp {
        @MainActor static func main() {
            let app = NSApplication.shared
            let delegate = Coordinator()
            app.delegate = delegate
            app.setActivationPolicy(.accessory)
            withExtendedLifetime(delegate) { app.run() }
        }
    }

#endif

@MainActor final class Coordinator: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate, NSMenuItemValidation {
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        item.action != #selector(checkUpdates) || (studio.busy == nil && studio.updates.canCheck)
    }
    var studio: Studio!
    var main: NSWindow!
    var status: NSStatusItem!
    let panel = NSPopover()
    private let shortcuts = NSMenu()
    var playback = NSMenu(title: "Oynatma")
    var incoming: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        start(Studio())
    }
    func start(_ model: Studio) {
        studio = model
        setupMenus()
        studio.updates.beforeCheck = { [weak self] in self?.panel.close() }
        studio.updates.onPending = { [weak self] version in self?.updateStatus(version) }
        if !studio.testing { studio.updates.start() }
        studio.start()
        if !incoming.isEmpty {
            application(NSApp, open: incoming)
            incoming = []
        }
    }
    private func buildWindow() {
        main = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 740),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        main.title = "Perde"
        main.isReleasedWhenClosed = false
        main.titleVisibility = .hidden
        main.titlebarAppearsTransparent = true
        main.backgroundColor = NSColor(Color.night)
        main.isMovableByWindowBackground = true
        main.contentMinSize = NSSize(width: 955, height: 635)
        let host = NSHostingView(rootView: Root().environmentObject(studio))
        host.sizingOptions = []
        main.contentView = host
        main.delegate = self
        main.center()
        if !studio.testing { main.setFrameAutosaveName("PerdeMain") }
    }
    @discardableResult func add(
        _ menu: NSMenu, _ text: String, _ action: Selector, _ key: String = "", target: AnyObject? = nil
    ) -> NSMenuItem {
        let item = menu.addItem(withTitle: text, action: action, keyEquivalent: key)
        item.target = target ?? self
        return item
    }
    func setupMenus() {
        let root = NSMenu()
        let app = NSMenu(title: "Perde")
        root.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = app
        add(app, tr("Perde’yi göster","Show Perde"), #selector(show))
        add(app, tr("Ayarlar…","Settings…"), #selector(settings), ",")
        add(app, tr("Güncellemeleri denetle…","Check for updates…"), #selector(checkUpdates))
        app.addItem(.separator())
        add(app, "Perde’yi gizle", #selector(NSApplication.hide(_:)), "h", target: NSApp)
        add(app, tr("Perde’den çık","Quit Perde"), #selector(NSApplication.terminate(_:)), "q", target: NSApp)
        let file = NSMenu(title: "Dosya")
        root.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = file
        add(file, tr("Video ekle…","Add video…"), #selector(insert), "o")
        add(file, "Pencereyi kapat", #selector(close), "w")
        let edit = NSMenu(title: "Düzen")
        root.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        for (title, action, key) in [
            ("Geri al", "undo:", "z"), ("Kes", "cut:", "x"), ("Kopyala", "copy:", "c"),
            ("Yapıştır", "paste:", "v"), ("Tümünü seç", "selectAll:", "a"),
        ] {
            edit.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
        }
        root.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = playback
        add(playback, "Duraklat veya sürdür", #selector(pause), "p")
        add(playback, tr("Sonraki video","Next video"), #selector(next), String(UnicodeScalar(NSRightArrowFunctionKey)!))
        add(playback, tr("Masaüstünü kapat","Stop wallpaper"), #selector(stop))
        add(playback, tr("Kilit ekranı…","Lock screen…"), #selector(lock))
        NSApp.mainMenu = root
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        updateStatus(nil)
        status.button?.target = self
        status.button?.action = #selector(togglePanel)
        status.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        shortcuts.delegate = self
        panel.behavior = .transient
        panel.animates = false
        panel.appearance = NSAppearance(named: .darkAqua)
        let view = QuickPanel(
            open: { [weak self] page in
                self?.open(page)
            }, add: { [weak self] in self?.insert() }, quit: { NSApp.terminate(nil) })
        panel.contentViewController = NSHostingController(rootView: view.environmentObject(studio))
        panel.contentSize = QuickPanel.size
    }
    func updateStatus(_ version: String?) {
        let title = version.map { "Perde \($0) hazır" } ?? "Perde • Hızlı ayarlar"
        status.button?.image = version == nil ? MenuIcon.sunset()
            : NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: title)
        status.button?.setAccessibilityLabel(title)
        status.button?.image?.isTemplate = true
        status.button?.toolTip = title
    }
    @objc func checkUpdates() {
        guard studio.busy == nil else { return }
        studio.updates.check()
    }
    @objc func togglePanel() {
        guard let button = status.button else {
            show()
            return
        }
        if NSApp.currentEvent?.type == .rightMouseUp {
            panel.close()
            shortcuts.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
        } else if panel.isShown {
            panel.close()
        } else {
            panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            panel.contentViewController?.view.window?.makeKey()
        }
    }
    func open(_ page: Page) {
        studio.enlarged = false
        studio.page = page
        show()
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === shortcuts else { return }
        menu.removeAllItems()
        add(menu, tr("Perde’yi göster","Show Perde"), #selector(show))
        add(menu, tr("Video ekle…","Add video…"), #selector(insert))
        menu.addItem(.separator())
        if let m = studio.active {
            menu.addItem(withTitle: String(m.title.prefix(40)), action: nil, keyEquivalent: "")
            if let reason = studio.pauseReason { menu.addItem(withTitle: reason, action: nil, keyEquivalent: "") }
            add(menu, studio.prefs.paused ? tr("Sürdür","Resume") : tr("Duraklat","Pause"), #selector(pause))
            add(menu, tr("Sonraki video","Next video"), #selector(next))
            add(menu, tr("Masaüstünü kapat","Stop wallpaper"), #selector(stop))
        } else {
            add(menu, tr("Masaüstünde başlat","Start playback"), #selector(pause))
        }
        add(menu, tr("Kilit ekranı…","Lock screen…"), #selector(lock))
        add(menu, tr("Ayarlar…","Settings…"), #selector(settings))
        add(menu, studio.updates.actionTitle, #selector(checkUpdates))
        menu.addItem(.separator())
        add(menu, tr("Perde’den çık","Quit Perde"), #selector(NSApplication.terminate(_:)), "q", target: NSApp)
    }
    func application(_ sender: NSApplication, open urls: [URL]) {
        guard let studio else {
            incoming += urls
            return
        }
        for url in urls where url.scheme == "perde" { studio.command(url.host ?? "") }
        let files = urls.filter(\.isFileURL)
        guard !files.isEmpty else { return }
        studio.enlarged = false
        show()
        studio.insert(files)
    }
    @objc func close() { main?.performClose(nil) }
    @objc func insert() {
        studio.enlarged = false
        show()
        studio.choose()
    }
    @objc func settings() {
        studio.enlarged = false
        studio.page = .setup
        show()
    }
    @objc func lock() {
        studio.enlarged = false
        studio.openLock(studio.current)
        show()
    }
    @objc func pause() { studio.pause() }
    @objc func next() { studio.next() }
    @objc func stop() { studio.stop() }
    @objc func show() {
        panel.close()
        if main == nil { buildWindow() }
        NSApp.activate(ignoringOtherApps: true)

        main.makeKeyAndOrderFront(nil)
        studio.visible = true
    }
    func windowDidChangeOcclusionState(_ notification: Notification) {
        studio.visible = main.occlusionState.contains(.visible)
    }
    func windowWillClose(_ notification: Notification) { studio.visible = false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) { studio?.shutdown() }
}
