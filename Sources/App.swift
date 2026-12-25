import SwiftUI

@main struct PerdeApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = Coordinator()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor final class Coordinator: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    var studio: Studio!
    var main: NSWindow!
    var status: NSStatusItem!
    var barMenu = NSMenu()
    var playback = NSMenu(title: "Oynatma")
    var incoming: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        studio = Studio()
        setupMenus()
        main = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 730),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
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
        main.setFrameAutosaveName("PerdeMain")
        studio.start()
        show()
        if !incoming.isEmpty {
            studio.insert(incoming)
            incoming = []
        }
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
        add(app, "Perde’yi göster", #selector(show))
        add(app, "Ayarlar…", #selector(settings), ",")
        app.addItem(.separator())
        add(app, "Perde’yi gizle", #selector(NSApplication.hide(_:)), "h", target: NSApp)
        add(app, "Perde’den çık", #selector(NSApplication.terminate(_:)), "q", target: NSApp)
        let file = NSMenu(title: "Dosya")
        root.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = file
        add(file, "Video ekle…", #selector(insert), "o")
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
        add(playback, "Sonraki video", #selector(next), String(UnicodeScalar(NSRightArrowFunctionKey)!))
        add(playback, "Masaüstünü kapat", #selector(stop))
        add(playback, "Kilit ekranı…", #selector(lock))
        NSApp.mainMenu = root
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "play.rectangle", accessibilityDescription: "Perde")
        status.button?.toolTip = "Perde"
        barMenu.delegate = self
        status.menu = barMenu
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === barMenu else { return }
        menu.removeAllItems()
        add(menu, "Perde’yi göster", #selector(show))
        add(menu, "Video ekle…", #selector(insert))
        menu.addItem(.separator())
        if let m = studio.active {
            menu.addItem(withTitle: String(m.title.prefix(40)), action: nil, keyEquivalent: "")
            if let reason = studio.pauseReason { menu.addItem(withTitle: reason, action: nil, keyEquivalent: "") }
            add(menu, studio.prefs.paused ? "Sürdür" : "Duraklat", #selector(pause))
            add(menu, "Sonraki video", #selector(next))
            add(menu, "Masaüstünü kapat", #selector(stop))
        } else {
            add(menu, "Masaüstünde başlat", #selector(pause))
        }
        add(menu, "Kilit ekranı…", #selector(lock))
        add(menu, "Ayarlar…", #selector(settings))
        menu.addItem(.separator())
        add(menu, "Perde’den çık", #selector(NSApplication.terminate(_:)), "q", target: NSApp)
    }
    func application(_ sender: NSApplication, open urls: [URL]) {
        guard let studio else {
            incoming += urls
            return
        }
        show()
        studio.insert(urls)
    }
    @objc func close() { main.performClose(nil) }
    @objc func insert() {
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
        guard let main else { return }
        NSApp.activate(ignoringOtherApps: true)
        if main.isMiniaturized { main.deminiaturize(nil) }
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
