import AVFoundation
import AppKit
import ScreenSaver
import SwiftUI

func require(_ ok: Bool, _ reason: String) throws {
    if !ok { throw PerdeError(reason) }
}

@main struct Check {
    @MainActor static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        DispatchQueue.main.async { Task { @MainActor in await runChecks() } }
        application.run()
    }
    @MainActor static func runChecks() async {
        do {
            let application = NSApplication.shared
            try require(
                Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true, "Dock agent flag")
            try require(application.activationPolicy() == .accessory, "Unexpected Dock policy")
            application.appearance = NSAppearance(named: .darkAqua)
            let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
            try Storage.ensure(folder)
            let root = folder.appendingPathComponent(UUID().uuidString)
            try Storage.ensure(root)
            let studio = Studio(testRoot: root)
            if CommandLine.arguments.contains("--updates") {
                try require(Bundle.main.bundleIdentifier?.hasPrefix("local.perde.tests.updater.") == true,
                            "Run the isolated update test via test-update.sh")
                let controller = Coordinator()
                controller.start(studio)
                let updates = studio.updates
                updates.start()
                for _ in 0..<100 where updates.pending == nil {
                    try await Task.sleep(nanoseconds: 100_000_000)
                }
                try require(updates.automatic && updates.pending != nil && updates.canCheck, "Update missing")
                try require(controller.status.button?.toolTip?.contains(updates.pending!) == true,
                            "Missing menu bar badge")
                try require(!application.windows.contains { $0.isVisible && $0.canBecomeKey }, "Unexpected alert")
                updates.check()
                try await Task.sleep(nanoseconds: 500_000_000)
                try require(application.windows.contains { $0.isVisible && $0.canBecomeKey }, "No install prompt")
                print("PASS signed test feed, automatic check, badge and manual update prompt")
                exit(0)
            }
            try await performance(studio, root: root)
            try await picture(studio, at: folder)
            try await menuTest(studio, at: folder)
            guard !CommandLine.arguments.contains("--ui") else { exit(0) }
            try await check(studio, root: root)
            print("OK", root.path)
            exit(0)
        } catch {
            print("FAIL", error.localizedDescription)
            exit(1)
        }
    }
    @MainActor static func performance(_ studio: Studio, root: URL) async throws {
        let app = Backdrop(root: root)
        let original = DesktopImage(url: Movie.demos[2].poster, scaling: 3, clip: true, rgb: [1, 0.5, 0.1])
        var current = original
        var installs = 0
        func switchTo(_ owner: Backdrop, _ movie: Movie?) throws {
            try owner.update(id: "screen", movie: movie, scale: .fit, read: { current }) {
                installs += 1
                current = $0
            }
        }
        try switchTo(app, Movie.demos[0])
        let frame = current.url
        try require(try Data(contentsOf: frame) == Data(contentsOf: Movie.demos[0].poster), "Wrong frame")
        try switchTo(app, Movie.demos[0])
        try require(installs == 1 && current.clip == false, "Repeated background change")
        current = original
        try switchTo(app, Movie.demos[0])
        try require(installs == 1, "Do not force a background on ordinary playback events")
        func enteringSpace() throws {
            try app.update(id: "screen", movie: Movie.demos[0], scale: .fit, checkingSpace: true,
                           read: { current }) {
                installs += 1
                current = $0
            }
        }
        try enteringSpace()
        try enteringSpace()
        try require(current.url == frame && installs == 2, "Full-screen Space inherited previous wallpaper")
        current = DesktopImage(url: Movie.demos[3].poster)
        try enteringSpace()
        try require(installs == 2, "Space check replaced unrelated wallpaper")
        current = DesktopImage(url: frame)
        try switchTo(app, Movie.demos[1])
        try require(current.url != frame, "Video change did not change frame")
        let reopened = Backdrop(root: root)
        try switchTo(reopened, nil)
        try require(current == original, "Failed to recover previous wallpaper after restart")
        current = DesktopImage(url: frame)
        try switchTo(reopened, nil)
        try require(current == original, "Second Space did not recover after stop")
        try switchTo(reopened, Movie.demos[0])
        try switchTo(reopened, Movie.demos[1])
        try switchTo(reopened, Movie.demos[2])
        current = DesktopImage(url: frame)
        try reopened.update(id: "screen", movie: Movie.demos[2], scale: .fit, checkingSpace: true,
                            read: { current }) { current = $0 }
        try require(current.url.lastPathComponent == Movie.demos[2].poster.lastPathComponent,
                    "Space stayed on stale video after multiple switches")
        try switchTo(reopened, Movie.demos[0])
        current = DesktopImage(url: Movie.demos[3].poster)
        let replacement = current
        try switchTo(reopened, Movie.demos[1])
        try switchTo(reopened, nil)
        try require(current == replacement, "User wallpaper overwritten")
        try app.update(id: "no-image", movie: Movie.demos[0], scale: .fill, read: { nil }) { _ in
            throw PerdeError("Overwrote unknown wallpaper")
        }
        print("PASS isolated frame, video switch, recovery, user override, unavailable original")

        let rotation = RotationClock()
        var count = 0
        func play(_ playing: Bool) {
            rotation.update(id: "demo", interval: 0.4, playing: playing) { count += 1 }
        }
        rotation.update(id: "demo", interval: 0, playing: true) { count += 1 }
        try require(!rotation.scheduled, "Timer scheduled when disabled")
        play(true)
        try await Task.sleep(nanoseconds: 180_000_000)
        play(false)
        try await Task.sleep(nanoseconds: 420_000_000)
        try require(!rotation.scheduled && count == 0, "Timer fired while paused")
        play(true)
        try await Task.sleep(nanoseconds: 325_000_000)
        try require(count == 1 && rotation.scheduled, "Resume did not keep remaining time")
        rotation.stop()
        try require(!rotation.scheduled, "Shutdown")
        let originalPrefs = studio.prefs
        try require(originalPrefs.usesTransitionFrame, "Missing migration default")
        try originalPrefs.write()
        for i in 1...240 { studio.prefs.dim = Double(i) / 300 }
        try require(try Preferences.read().dim == originalPrefs.dim, "Unexpected write during drag")
        try await Task.sleep(nanoseconds: 360_000_000)
        try require(try Preferences.read().dim == 0.8, "Lost debounced settings")
        studio.prefs.volume = 0.6
        studio.shutdown()
        try require(try Preferences.read().volume == 0.6, "Lost final settings at shutdown")
        studio.prefs = originalPrefs
        studio.prefs.usesTransitionFrame = false
        try require(try !Preferences.read().usesTransitionFrame, "Frame toggle")
        studio.prefs = originalPrefs
        print("PASS rotation disabled, pause/resume, coalesced save and shutdown flush")
    }
    @MainActor static func menuTest(_ studio: Studio, at folder: URL) async throws {
        let controller = Coordinator()
        controller.start(studio)
        defer { studio.shutdown() }
        defer { NSStatusBar.system.removeStatusItem(controller.status) }
        guard let button = controller.status.button, let view = controller.panel.contentViewController?.view
        else {
            throw PerdeError("No status item")
        }
        try require(controller.main == nil && button.image?.isTemplate == true, "Unexpected initial window or icon")
        let icon = button.image!
        let preview = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 190, pixelsHigh: 170, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: preview)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 190, height: 170).fill()
        icon.draw(in: NSRect(x: 0, y: 0, width: 190, height: 170))
        NSGraphicsContext.restoreGraphicsState()
        try preview.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("status.png"))
        controller.updateStatus("2.0")
        try require(button.toolTip?.contains("2.0") == true, "Update reminder")
        controller.updateStatus(nil)
        try await Task.sleep(nanoseconds: 420_000_000)
        try require(controller.status.isVisible && button.window?.isVisible == true, "Status item missing")
        button.performClick(nil)
        try await Task.sleep(nanoseconds: 350_000_000)
        try require(
            controller.panel.isShown && controller.main == nil, "Menu bar click did not open only the popover")
        let original = studio.prefs
        studio.prefs.screen = "test-disconnected"
        studio.quickPlay()
        try require(studio.active == Movie.demos[0], "Start")
        studio.command("pause")
        try require(studio.prefs.paused,"URL pause failed")
        studio.command("play")
        try require(!studio.prefs.paused,"URL play failed")
        studio.command("previous")
        try require(studio.active == Movie.demos[3], "Previous")
        studio.command("next")
        studio.quickPlay()
        try require(studio.active == Movie.demos[0] && studio.prefs.paused, "Next or pause")
        studio.quickPlay()
        try require(!studio.prefs.paused, "Resume")
        studio.prefs.dim = 0.35
        studio.prefs.rate = 1.25
        studio.prefs.rotate = 15
        let saved = try Preferences.read()
        try require(saved.dim == 0.35 && saved.rate == 1.25 && saved.rotate == 15, "Quick settings")
        studio.stop()
        try require(studio.active == nil, "Stop")
        studio.prefs = original
        try await Task.sleep(nanoseconds: 100_000_000)
        view.layoutSubtreeIfNeeded()
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * 2,
            pixelsHigh: Int(view.bounds.height) * 2, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
            isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])!.write(
            to: folder.appendingPathComponent("quick.png"))
        button.performClick(nil)
        try await Task.sleep(nanoseconds: 350_000_000)
        try require(!controller.panel.isShown, "Menu bar click should close popover")
        button.performClick(nil)
        try await Task.sleep(nanoseconds: 180_000_000)
        try require(controller.panel.isShown, "Reopen popover")
        controller.open(.library)
        try await Task.sleep(nanoseconds: 200_000_000)
        try require(
            controller.main.isVisible && studio.visible && !controller.panel.isShown, "Library failed to open")
        controller.close()
        try require(!controller.main.isVisible && !studio.visible, "Library failed to close")
        try require(NSApp.activationPolicy() == .accessory, "Dock policy changed")
        print("PASS menu bar, no Dock, no startup window, panel open/close, controls, persistence", view.bounds)
    }
    @MainActor static func picture(_ studio: Studio, at folder: URL) async throws {
        studio.visible = false
        let host = NSHostingView(rootView: Root().environmentObject(studio))
        host.sizingOptions = []
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 740),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentView = host
        for page: Page in [.library, .desktop, .lock, .setup, .discover, .lab, .mine] {
            studio.page = page
            if page == .mine { window.setContentSize(NSSize(width: 955, height: 635)) }
            try await Task.sleep(nanoseconds: 100_000_000)
            host.layoutSubtreeIfNeeded()
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(host.bounds.width) * 2,
                pixelsHigh: Int(host.bounds.height) * 2,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0)!
            rep.size = host.bounds.size
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])!.write(
                to: folder.appendingPathComponent("\(page).png"))
        }
        studio.prefs.plus.language = "en"
        studio.page = .lab
        try await Task.sleep(nanoseconds:150_000_000)
        try require(studio.page.displayName == "Studio","English UI")
        host.layoutSubtreeIfNeeded()
        if let rep = host.bitmapImageRepForCachingDisplay(in:host.bounds) {
            host.cacheDisplay(in:host.bounds,to:rep)
            try rep.representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent("english.png"))
        }
        studio.prefs.extra = nil
        window.contentView = nil
        window.close()
        studio.page = .library
        print("PASS UI layouts")
    }
    @MainActor static func check(_ studio: Studio, root: URL) async throws {
        let sample = Movie.demos[0]
        for m in Movie.demos {
            let url = AVURLAsset(url: m.url)
            let d = try await url.load(.duration).seconds
            try require(abs(d - 12) < 0.01, "Duration")
            try require(try Prepare.temporal(m.url), "missing temporal samples")
            let gen = AVAssetImageGenerator(asset: url)
            let a = try await gen.image(at: .zero).image
            let b = try await gen.image(at: CMTime(seconds: 4, preferredTimescale: 600)).image
            try require(
                a.width == 1920 && a.height == 1080
                    && a.dataProvider!.data! as Data != b.dataProvider!.data! as Data, "Static or wrong size")
        }
        print("PASS all movies 1080p animated, 12s, tscl + tsas")
        let fixture = root.appendingPathComponent("Örnek.mp4")
        let export = AVAssetExportSession(
            asset: AVURLAsset(url: sample.url), presetName: AVAssetExportPreset1280x720)!
        export.outputURL = fixture
        export.outputFileType = .mp4
        export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 1.1, preferredTimescale: 600))
        await export.export()
        guard export.status == .completed else { throw export.error ?? PerdeError("Test video") }
        let file = try await Movie.copyFrom(fixture)
        try require(
            file.width == 1280 && file.height == 720 && file.length > 1 && file.url != fixture, "Import failed")
        try require(FileManager.default.fileExists(atPath: file.poster.path), "Poster missing")
        var fail = false
        do { _ = try await Movie.copyFrom(sample.poster) } catch { fail = true }
        try require(fail, "Invalid input accepted")
        studio.prefs.custom = [file]
        studio.like(file)
        studio.like(sample)
        studio.prefs.favoritesOnly = true
        studio.prefs.rate = 1.5
        let prefs = try Preferences.read()
        try require(prefs.favorites.count == 2 && prefs.custom == [file] && prefs.rate == 1.5, "Save")
        try require(prefs.next(after: sample.id) == file && prefs.next(after: file.id) == sample, "Rotation")
        studio.page = .hearts
        studio.query = "örnek"
        try require(studio.filtered == [file], "Search")
        print("PASS import MP4, posters, invalid file, settings, favorites, playlist, search")
        var copy = prefs
        copy.plus.collections["Mix"] = [sample.id,file.id]
        copy.plus.days[String(Calendar.current.component(.weekday,from:Date()))] = "Mix"
        copy.plus.monitors["second"] = file.id
        copy.plus.fps = 24
        copy.plus.looks[file.id] = Look(saturation:0.5,blur:2,start:0.2,end:0.8)
        let restored = try studio.restored(JSONEncoder().encode(copy))
        try require(restored == copy && restored.today == [sample.id,file.id],"Backup or playlist")
        try require(restored.onScreen("second",fallback:sample) == file,"Monitor override")
        let look = restored.look(file)
        try require(look.fps == 24 && restored.look(file,saving:true).fps == 15,"Battery saver")
        let output = root.appendingPathComponent("Edited.mov")
        try await MediaJobs.render(file.url,to:output,look:look,dim:0.15)
        let edited = AVURLAsset(url:output)
        let duration = try await edited.load(.duration).seconds
        let fps = try await edited.loadTracks(withMediaType:.video).first!.load(.nominalFrameRate)
        try require(abs(duration-0.6)<0.1 && abs(fps-24)<2,"Export duration or FPS \(duration) \(fps)")
        let opt = try await MediaJobs.importMovie(fixture,optimize:true)
        try require(opt.ext == "mov" && opt.length > 1,"HEVC optimization")
        let weather = Forecast(current:.init(weather_code:73),daily:.init(sunrise:[100],sunset:[200]))
        try require(weather.sky == "snow" && weather.light(140) == "day" && weather.light(210) == "night","Weather")
        if let packs = ProcessInfo.processInfo.environment["PERDE_PACKS"] {
            for id in ["neon","titan","vadi","sakura","sedef"] {
                let file = URL(fileURLWithPath:packs).appendingPathComponent(id+".mov")
                try MediaJobs.verify(file,id:id)
                let asset = AVURLAsset(url:file)
                let frame = try await AVAssetImageGenerator(asset:asset).image(at:.zero).image
                try require(frame.width == 3840 && frame.height == 2160,"Pack resolution")
            }
            print("PASS 5 catalog checksums and 4K decode")
        }
        print("PASS backup, playlist order, monitors, energy mode, weather, HEVC and filtered loop export")
        let prepared = root.appendingPathComponent("Lock.mov")
        try await Prepare.prepare(file, to: prepared) { _ in }
        let encoded = AVURLAsset(url: prepared)
        try require(try await encoded.loadTracks(withMediaType: .audio).isEmpty, "Unmuted lock file")
        try require(try Prepare.temporal(prepared), "Transcode temporal samples")
        let d = try await encoded.load(.duration).seconds
        try require(abs(file.length - d) < 0.08, "Transcode duration")
        print("PASS imported MP4 to HEVC MOV with temporal groups, length", d)
        let catalog = studio.catalog
        let png = try await Prepare.thumbnail(file)
        let base = root.appendingPathComponent("com.apple.wallpaper/aerials")
        try catalog.install(file, file: prepared, png: png)
        try catalog.install(file, file: prepared, png: png)
        let first = try catalog.entries()[0]
        try catalog.install(sample, file: sample.url, png: try await Prepare.thumbnail(sample))
        let all = try catalog.entries()
        try require(all.count == 2 && catalog.enabled, "Catalog add or dedupe")
        let manifest = base.appendingPathComponent("Perde/entries.json")
        let data = try Data(contentsOf: manifest)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let assets = json["assets"] as! [[String: Any]]
        try require(
            assets.count > 10 && assets.last?["shotID"] as? String == "PERDE_" + file.id, "Built-ins missing")
        let store = base.deletingLastPathComponent().appendingPathComponent("Store")
        try Storage.ensure(store)
        let index = store.appendingPathComponent("Index.plist")
        try Data(first.id.uuidString.utf8).write(to: index)
        fail = false
        do { try catalog.remove(first) } catch { fail = true }
        try require(fail, "Removed active wallpaper")
        try FileManager.default.removeItem(at: index)
        try catalog.remove(first)
        try catalog.remove(all[0])
        try require(
            !catalog.enabled && !FileManager.default.fileExists(atPath: manifest.path), "Override cleanup")
        for dir in ["videos", "thumbnails"] {
            try require(
                try FileManager.default.contentsOfDirectory(atPath: base.appendingPathComponent(dir).path)
                    .isEmpty, "Catalog leftovers")
        }
        try require(try Data(contentsOf: file.url) == Data(contentsOf: fixture), "Source changed")
        print("PASS isolated catalog add, deduplicate, retain originals, guard in-use, remove, restore")
        try require(studio.prefs.pinnedLockID == nil, "Lock follow default")
        studio.select(sample)
        studio.syncLockVideo(install: true)
        func waitForLock(_ movie: Movie) async throws {
            for _ in 0..<100 {
                if studio.lockStatus == "Hazır • " + movie.title { return }
                try await Task.sleep(for: .milliseconds(50))
            }
            throw PerdeError("Lock update failed " + studio.lockStatus)
        }
        try await waitForLock(sample)
        let link = try catalog.entries()[0]
        let linkedFile = base.appendingPathComponent("videos/" + link.id.uuidString + ".mov")
        try require(link.source == Catalog.linkedSource, "Missing linked entry")
        studio.select(Movie.demos[1])
        studio.select(Movie.demos[2])
        try await waitForLock(Movie.demos[2])
        try require(try Data(contentsOf: linkedFile) == Data(contentsOf: Movie.demos[2].url), "Stale lock file")
        studio.prefs.pinnedLockID = Movie.demos[2].id
        studio.prefs.screen = "test-disconnected"
        studio.activate(sample)
        try await Task.sleep(for: .milliseconds(450))
        try require(studio.lockMovie == Movie.demos[2], "Pinned video lost")
        studio.prefs.pinnedLockID = nil
        try await waitForLock(sample)
        try require(try Data(contentsOf: linkedFile) == Data(contentsOf: sample.url), "Unpin failed")
        try require(try catalog.entries().count == 1, "Duplicate follow entries")
        studio.uninstall(link)
        studio.stop()
        print("PASS isolated lock synchronization, latest selection, pin and unpin")
        let saver = root.appendingPathComponent("Perde.saver")
        let silent = root.appendingPathComponent("Silent.mov")
        try await Prepare.forSaver(file, to: silent)
        try require(
            try await AVURLAsset(url: silent).loadTracks(withMediaType: .audio).isEmpty, "Screen saver has audio")
        try Saver.create(from: silent, target: saver)
        let plugin = Bundle(url: saver)!
        try plugin.loadAndReturnError()
        guard let saverType = plugin.principalClass as? ScreenSaverView.Type,
            let view = saverType.init(frame: NSRect(x: 0, y: 0, width: 640, height: 360), isPreview: true)
        else {
            throw PerdeError("Cannot load screen saver")
        }
        view.startAnimation()
        try await Task.sleep(nanoseconds: 450_000_000)
        try require(
            view.layer?.sublayers?.contains(where: { ($0 as? AVPlayerLayer)?.player?.rate ?? 0 > 0 }) == true,
            "Saver did not play")
        view.stopAnimation()
        print("PASS standalone .saver load, play and stop")
        guard let screen = NSScreen.main else { throw PerdeError("No screen") }
        let background = BackgroundWindow(screen: screen)
        try require(
            !background.isVisible && background.ignoresMouseEvents && !background.canBecomeKey
                && background.collectionBehavior.contains([.canJoinAllSpaces, .fullScreenAuxiliary])
                && !background.canHide && !background.hidesOnDeactivate
                && background.level.rawValue > Int(CGWindowLevelForKey(.desktopWindow)) + 1
                && background.level.rawValue < Int(CGWindowLevelForKey(.desktopIconWindow)), "Wrong window level")
        let film = background.film
        film.configure(file.url, scale: .fill, rate: 1, dim: 0, volume: 0, playing: true)
        try require(film.showingCover && film.layer?.sublayers?.first?.contents != nil, "Missing first-frame cover")
        try await Task.sleep(nanoseconds: 750_000_000)
        try require(film.ready && !film.showingCover, "Cover did not yield to the video")
        try require(film.layer?.sublayers?.first?.frame == film.bounds, "Cover not sized to the desktop")
        let t = film.playbackTime
        try require(t > 0.15, "Playback stopped")
        try await Task.sleep(nanoseconds: 620_000_000)
        let next = film.playbackTime
        try require(next < t && next > 0, "Did not loop \(t) \(next)")
        film.configure(file.url, scale: .fit, rate: 1, dim: 0.4, volume: 0, playing: false)
        let paused = film.playbackTime
        try await Task.sleep(nanoseconds: 300_000_000)
        try require(abs(paused - film.playbackTime) < 0.05, "Pause")
        film.configure(file.url, scale: .fit, rate: 1.25, dim: 0, volume: 0, playing: true)
        try await Task.sleep(nanoseconds: 200_000_000)
        try require(film.playbackTime > paused + 0.1, "Resume")
        film.configure(sample.url, scale: .fill, rate: 1, dim: 0, volume: 0, playing: true)
        try require(film.showingCover && film.layer?.sublayers?.first?.contents != nil, "No cover on swap")
        try await Task.sleep(for: .milliseconds(450))
        let start = film.playbackTime
        film.configure(sample.url, scale: .fill, rate: 1, dim: 0, volume: 0, playing: false, temporarilyCovered: true)
        try await Task.sleep(for: .milliseconds(240))
        try require(film.playbackTime > start + 0.1, "Short occlusion paused player")
        film.configure(sample.url, scale: .fill, rate: 1, dim: 0, volume: 0, playing: true)
        try await Task.sleep(for: .milliseconds(920))
        try require(film.playbackTime > start + 1, "Deferred pause not canceled")
        film.configure(sample.url, scale: .fill, rate: 1, dim: 0, volume: 0, playing: false, temporarilyCovered: true)
        try await Task.sleep(for: .milliseconds(1050))
        let stopped = film.playbackTime
        try await Task.sleep(for: .milliseconds(180))
        try require(abs(film.playbackTime - stopped) < 0.05, "Covered desktop kept playing")
        print("PASS first frame, video switch, brief and sustained occlusion")
        background.dispose()
        print("PASS hidden desktop layer, click-through, playback, loop, pause, resume", t, next)
    }
}
