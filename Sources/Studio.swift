import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

enum Page: String, CaseIterable, Identifiable {
    case library = "Tüm videolar"
    case hearts = "Favoriler"
    case mine = "Eklediklerim"
    case desktop = "Masaüstü"
    case lock = "Kilit ekranı"
    case discover = "Keşfet"
    case lab = "Stüdyo"
    case setup = "Ayarlar"
    var id: Self { self }
    var symbol: String {
        switch self {
        case .library: return "square.grid.2x2"
        case .hearts: return "heart"
        case .mine: return "folder"
        case .desktop: return "display"
        case .lock: return "lock"
        case .discover: return "sparkles"
        case .lab: return "slider.horizontal.3"
        case .setup: return "gearshape"
        }
    }
    var collection: Bool { [.library, .hearts, .mine].contains(self) }
}

@MainActor final class Studio: ObservableObject {
    @Published var page: Page = .library {
        didSet {
            query = ""
            previewRunning = true
        }
    }
    @Published var query = ""
    @Published var previewRunning = true
    @Published var visible = false
    @Published var prefs: Preferences {
        didSet {
            guard prefs != oldValue else { return }
            Palette.english = prefs.plus.language == "en"
            if prefs.selected != oldValue.selected { Palette.update(selected) }
            if !testing && prefs.extra != oldValue.extra { automation.configure(self) }
            var adjusted = oldValue
            adjusted.dim = prefs.dim
            adjusted.volume = prefs.volume
            if adjusted == prefs {
                engine.adjustLevels(dim: prefs.dim, volume: prefs.volume)
                scheduleSave()
                return
            }
            save()
            if prefs.selected != oldValue.selected || prefs.pinnedLockID != oldValue.pinnedLockID {
                syncLockVideo()
            }
            if prefs.extra != oldValue.extra || prefs.active != oldValue.active || prefs.screen != oldValue.screen
                || prefs.paused != oldValue.paused || prefs.rate != oldValue.rate
                || prefs.scale != oldValue.scale || prefs.pauseBattery != oldValue.pauseBattery
                || prefs.lowPower != oldValue.lowPower || prefs.pauseHidden != oldValue.pauseHidden
                || prefs.dim != oldValue.dim || prefs.volume != oldValue.volume
                || prefs.rotate != oldValue.rotate || prefs.custom != oldValue.custom
                || prefs.usesTransitionFrame != oldValue.usesTransitionFrame {
                apply()
            }
        }
    }
    @Published var message: String?
    @Published var banner: String?
    @Published var pauseReason: String?
    @Published var screens: [NSScreen] = []
    @Published var entries: [Entry] = []
    @Published var lockStatus = ""
    private var lockTask: Task<Void, Never>?
    private var lastLockID: String?
    @Published var busy: String?
    @Published var fraction: Double?
    @Published var launch = false
    @Published var enlarged = false
    @Published var sleeping = false
    let updates = Updates()
    let automation = Automation()
    @Published var weatherStatus = ""
    @Published var musicTitle = ""
    let engine = Desktop()
    let catalog: Catalog
    private let backdrop: Backdrop?
    private var pendingSave: Timer?
    private var spaceCheck: Task<Void, Never>?
    private let rotation = RotationClock()
    var work: Task<Void, Never>?
    var persist = true
    let testing: Bool

    init(testRoot: URL? = nil) {
        testing = testRoot != nil
        catalog = Catalog(testRoot: testRoot)
        if let testRoot { Storage.root = testRoot.appendingPathComponent("Perde") }
        backdrop = testing ? nil : Backdrop(root: Storage.root)
        prefs = Preferences()
        do { prefs = try Preferences.read() } catch {
            persist = false
            message = "Ayar dosyası okunamadı. Dosyayı korumak için bu oturumdaki değişiklikler kaydedilmeyecek."
        }
        Palette.english = prefs.plus.language == "en"
        screens = NSScreen.screens
        if !testing { launch = SMAppService.mainApp.status == .enabled }
        loadCatalog()
    }
    var movies: [Movie] { prefs.custom + Movie.demos }
    private func movie(id: String) -> Movie? {
        Movie.demos.first { $0.id == id } ?? prefs.custom.first { $0.id == id }
    }
    var selected: Movie { movie(id: prefs.selected) ?? Movie.demos[0] }
    var active: Movie? { prefs.active.flatMap { movie(id: $0) } }
    var filtered: [Movie] {
        movies.filter { m in
            (page != .hearts || prefs.favorites.contains(m.id)) && (page != .mine || !m.included)
                && (query.isEmpty
                    || m.title.range(
                        of: query, options: [.caseInsensitive, .diacriticInsensitive],
                        locale: Locale(identifier: "tr")) != nil)
        }
    }
    var current: Movie {
        if page.collection {
            if page == .library && query.isEmpty { return selected }
            let list = filtered
            return list.first { $0.id == prefs.selected } ?? list.first ?? selected
        }
        if page == .desktop { return active ?? selected }
        return selected
    }
    var isPlaying: Bool { active != nil && pauseReason == nil }
    var previewing: Bool { visible && previewRunning && !sleeping }
    func start() {
        engine.onError = { [weak self] detail in
            self?.stop()
            self?.message = "Masaüstü videosu açılamadı. \(detail)"
        }
        engine.onEvent = { [weak self] in
            guard let self else { return }
            let screens = NSScreen.screens
            if self.screens != screens { self.screens = screens }
            if self.sleeping != self.engine.sleeping { self.sleeping = self.engine.sleeping }
            self.apply()
        }
        engine.onSpaceChange = { [weak self] in self?.scheduleSpaceCheck() }
        Palette.update(selected)
        engine.observe()
        if !testing { automation.configure(self) }
        syncLockVideo()
        apply()
        scheduleSpaceCheck()
    }
    private func scheduleSave() {
        guard persist else { return }
        if let pendingSave {
            pendingSave.fireDate = Date(timeIntervalSinceNow: 0.25)
            return
        }
        let timer = Timer(timeInterval: 0.25, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.save() }
        }
        pendingSave = timer
        RunLoop.main.add(timer, forMode: .common)
    }
    private func save() {
        pendingSave?.invalidate()
        pendingSave = nil
        guard persist else { return }
        do { try prefs.write() } catch { message = "Ayarlar kaydedilemedi. \(error.localizedDescription)" }
    }
    func apply() {
        let movie = active
        let reason: String?
        if let movie, !FileManager.default.fileExists(atPath: movie.url.path) {
            engine.stop()
            reason = "Dosya bulunamadı"
        } else {
            reason = engine.sync(movie, prefs)
        }
        if pauseReason != reason { pauseReason = reason }
        let frame = prefs.usesTransitionFrame && !engine.windows.isEmpty ? movie : nil
        syncBackdrop(frame)
        rotation.update(id: movie?.id, interval: Double(prefs.rotate) * 60, playing: reason == nil) {
            [weak self] in
            guard let self else { return }
            if let next = self.prefs.next(after: self.prefs.active) { self.activate(next) }
        }
    }
    private func scheduleSpaceCheck() {
        spaceCheck?.cancel()
        guard backdrop != nil, !engine.sleeping else { return }
        // Space and occlusion notifications can precede the wallpaper service switching desktops.
        // Re-read after the animation, even when playback is paused. No polling while idle.
        spaceCheck = Task { [weak self] in
            for delay in [0, 220, 580] {
                if delay > 0 {
                    do { try await Task.sleep(for: .milliseconds(delay)) } catch { return }
                }
                guard !Task.isCancelled, let self, !self.engine.sleeping else { return }
                let frame = self.prefs.usesTransitionFrame && !self.engine.windows.isEmpty ? self.active : nil
                self.syncBackdrop(frame, checkingSpace: true)
            }
        }
    }
    private func syncBackdrop(_ movie: Movie?, checkingSpace: Bool = false) {
        guard let backdrop else { return }
        do {
            try backdrop.sync(movie, screens: NSScreen.screens, selected: prefs.screen, scale: prefs.scale,
                              checkingSpace: checkingSpace,prefs:prefs)
        } catch {
            let text = "Geçiş görüntüsü ayarlanamadı. " + error.localizedDescription
            if message != text { message = text }
        }
    }
    func toast(_ info: String) {
        banner = info
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
            if self?.banner == info { self?.banner = nil }
        }
    }
    func select(_ movie: Movie) {
        prefs.selected = movie.id
        previewRunning = true
    }
    func like(_ movie: Movie) {
        if prefs.favorites.contains(movie.id) {
            prefs.favorites.remove(movie.id)
        } else {
            prefs.favorites.insert(movie.id)
        }
    }
    func activate(_ movie: Movie) {
        guard FileManager.default.fileExists(atPath: movie.url.path) else {
            message = "Video dosyası bulunamadı."
            return
        }
        var p = prefs
        p.active = movie.id
        p.selected = movie.id
        p.paused = false
        prefs = p
    }
    func use(_ movie: Movie) {
        activate(movie)
        if active == movie { toast(pauseReason ?? tr("Masaüstünde oynatılıyor","Playing on desktop")) }
    }
    func stop() { prefs.active = nil }
    func pause() {
        if active == nil { use(current) } else { prefs.paused.toggle() }
    }
    var quickMovie: Movie { active ?? selected }
    func quickPlay() {
        if active == nil { activate(selected) } else { prefs.paused.toggle() }
    }
    func step(_ direction: Int) {
        if let item = prefs.next(after: quickMovie.id, direction: direction) {
            activate(item)
        } else {
            message = "Oynatılacak video yok. Favoriler listesini ve geçiş ayarlarını kontrol et."
        }
    }
    func next() {
        if let item = prefs.next(after: active?.id) {
            use(item)
        } else {
            message = "Oynatılacak video bulunamadı. Favoriler listeni ve geçiş ayarlarını kontrol et."
        }
    }
    func openLock(_ movie: Movie) {
        select(movie)
        page = .lock
    }
    func remove(_ movie: Movie) {
        guard !movie.included && busy == nil else { return }
        let alert = NSAlert()
        alert.messageText = tr("“\(movie.title)” kitaplıktan kaldırılsın mı?","Remove “\(movie.title)” from the library?")
        alert.informativeText =
            tr("Yalnızca Perde’deki kopya silinir. Özgün dosya ve varsa kilit ekranı kopyası korunur.","Only the library copy is removed. Your original and lock screen copy are kept.")
        alert.addButton(withTitle: tr("Kaldır","Remove"))
        alert.addButton(withTitle: tr("Vazgeç","Cancel"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        var p = prefs
        if p.active == movie.id { p.active = nil }
        if p.selected == movie.id { p.selected = "kuzey" }
        if p.pinnedLockID == movie.id { p.pinnedLockID = nil }
        p.custom.removeAll { $0.id == movie.id }
        p.favorites.remove(movie.id)
        p.plus.looks[movie.id] = nil
        p.plus.monitors = p.plus.monitors.filter { $0.value != movie.id }
        p.plus.rules = p.plus.rules.filter { $0.value != movie.id }
        p.plus.downloads = p.plus.downloads.filter { $0.value != movie.id }
        p.plus.collections = p.plus.collections.mapValues { $0.filter { $0 != movie.id } }
        do {
            guard persist else { throw PerdeError("Kitaplık şu anda salt okunur.") }
            try p.write()
            pendingSave?.invalidate()
            pendingSave = nil
            persist = false
            prefs = p
            persist = true
            for file in [movie.url, movie.poster] where FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.removeItem(at: file)
            }
        } catch { message = error.localizedDescription }
    }

    func choose() {
        guard busy == nil else { return }
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, .init(filenameExtension: "m4v")!]
        panel.prompt = tr("Ekle","Add")
        panel.message = tr("Videolar Perde kitaplığına kopyalanır.","Videos will be copied into the library.")
        if panel.runModal() == .OK { insert(panel.urls) }
    }
    func insert(_ files: [URL]) {
        guard busy == nil, !files.isEmpty else { return }
        guard persist else {
            message = "Ayar dosyası okunamadığı için kitaplıkta değişiklik yapılamıyor."
            return
        }
        busy = tr("Videolar ekleniyor","Adding videos")
        work = Task {
            defer { finished() }
            var added = [Movie]()
            var errors = [String]()
            for (index, url) in files.enumerated() {
                if Task.isCancelled { break }
                busy = tr("Video ekleniyor · \(index+1)/\(files.count)","Importing · \(index+1)/\(files.count)")
                do { added.append(try await MediaJobs.importMovie(url,optimize:prefs.plus.optimize)) } catch {
                    errors.append("\(url.lastPathComponent) — \(error.localizedDescription)")
                }
            }
            if let first = added.first {
                var p = prefs
                p.custom.insert(contentsOf: added, at: 0)
                p.selected = first.id
                prefs = p
                page = .mine
                toast(tr("\(added.count) video eklendi","Added \(added.count) videos"))
            }
            if !errors.isEmpty { message = errors.prefix(5).joined(separator: "\n") }
        }
    }
    func finished() {
        busy = nil
        fraction = nil
        work = nil
    }
    func cancel() { work?.cancel() }
    func shutdown() {
        if pendingSave != nil { save() }
        automation.stop()
        rotation.stop()
        spaceCheck?.cancel()
        lockTask?.cancel()
        syncBackdrop(nil)
        cancel()
        engine.shutdown()
    }
    func login(_ value: Bool) {
        guard !testing else { return }
        do {
            if value { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launch = SMAppService.mainApp.status == .enabled
            if value && !launch { message = "Sistem Ayarları’ndaki Giriş Öğeleri bölümünden Perde’ye izin ver." }
        } catch {
            message =
                "Otomatik açılış ayarlanamadı. Uygulamayı Uygulamalar klasörüne taşıyıp tekrar dene. \(error.localizedDescription)"
        }
    }
    var lockMovie: Movie { prefs.pinnedLockID.flatMap { movie(id: $0) } ?? selected }
    var linkedInstalled: Bool { entries.contains { $0.source == Catalog.linkedSource } && catalog.enabled }
    func syncLockVideo(install: Bool = false) {
        lockTask?.cancel()
        guard install || linkedInstalled else { return }
        let item = lockMovie
        if !install && lastLockID == item.id {
            lockStatus = tr("Hazır • ","Ready • ") + item.title
            return
        }
        lockStatus = tr("Hazırlanıyor • ","Preparing • ") + item.title
        lockTask = Task { [weak self] in
            let file = Storage.root.appendingPathComponent(UUID().uuidString + ".mov")
            defer { try? FileManager.default.removeItem(at: file) }
            do {
                if !install { try await Task.sleep(for: .milliseconds(350)) }
                try Storage.ensure(Storage.root)
                try await Prepare.prepare(item, to: file) { _ in }
                let image = try await Prepare.thumbnail(item)
                try Task.checkCancellation()
                guard let self, self.lockMovie.id == item.id, install || self.linkedInstalled else { return }
                try self.catalog.install(item, file: file, png: image, linked: true)
                self.lastLockID = item.id
                self.lockStatus = tr("Hazır • ","Ready • ") + item.title
                if install {
                    self.loadCatalog()
                    self.refresh()
                }
            } catch {
                if !Task.isCancelled { self?.lockStatus = error.localizedDescription }
            }
        }
    }
    func loadCatalog() {
        do { entries = try catalog.entries() } catch { message = error.localizedDescription }
    }
    func openSystem() {
        guard !testing else { return }
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension")!)
    }
    func refresh() {
        do {
            try catalog.refresh()
            toast("Duvar kâğıdı hizmeti yenilendi")
        } catch { message = error.localizedDescription }
    }
    func prepare(_ movie: Movie, saver: URL? = nil) {
        guard busy == nil else { return }
        busy = tr("Video hazırlanıyor","Preparing video")
        fraction = saver == nil ? 0 : nil
        work = Task { [self] in
            let tmp = Storage.root.appendingPathComponent(UUID().uuidString + ".mov")
            defer {
                try? FileManager.default.removeItem(at: tmp)
                finished()
            }
            do {
                try Storage.ensure(Storage.root)
                if let saver {
                    try await Prepare.forSaver(movie, to: tmp)
                    try Task.checkCancellation()
                    try Saver.create(from: tmp, target: saver)
                    if !testing { NSWorkspace.shared.activateFileViewerSelecting([saver]) }
                    toast("Perde.saver hazır")
                } else {
                    try await Prepare.prepare(movie, to: tmp) { value in
                        DispatchQueue.main.async { if self.busy != nil { self.fraction = value } }
                    }
                    try Task.checkCancellation()
                    let png = try await Prepare.thumbnail(movie)
                    try Task.checkCancellation()
                    try catalog.install(movie, file: tmp, png: png)
                    loadCatalog()
                    refresh()
                    toast("Eklendi. Duvar Kâğıdı ayarlarından “\(movie.title)” seç.")
                }
            } catch is CancellationError { toast("İptal edildi") } catch { message = error.localizedDescription }
        }
    }
    func uninstall(_ entry: Entry) {
        do {
            try catalog.remove(entry)
            if entry.source == Catalog.linkedSource {
                lockTask?.cancel()
                lastLockID = nil
                lockStatus = ""
            }
            loadCatalog()
            refresh()
        } catch { message = error.localizedDescription }
    }
    func export(_ movie: Movie) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Buraya kaydet"
        panel.message = "Perde.saver dosyasının kaydedileceği klasörü seç."
        guard panel.runModal() == .OK, let dest = panel.url else { return }
        prepare(movie, saver: dest.appendingPathComponent("Perde.saver"))
    }
}
