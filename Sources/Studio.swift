import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

enum Page: String, CaseIterable, Identifiable {
    case library = "Tüm videolar"
    case hearts = "Favoriler"
    case mine = "Eklediklerim"
    case desktop = "Masaüstü"
    case lock = "Kilit ekranı"
    case setup = "Ayarlar"
    var id: Self { self }
    var symbol: String {
        switch self {
        case .library: return "square.grid.2x2"
        case .hearts: return "heart"
        case .mine: return "folder"
        case .desktop: return "display"
        case .lock: return "lock"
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
            save()
            apply()
        }
    }
    @Published var message: String?
    @Published var banner: String?
    @Published var pauseReason: String?
    @Published var screens: [NSScreen] = []
    @Published var entries: [Entry] = []
    @Published var busy: String?
    @Published var fraction: Double?
    @Published var launch = false
    @Published var enlarged = false
    @Published var sleeping = false
    let updates = Updates()
    let engine = Desktop()
    let catalog: Catalog
    private var ticker: Timer?
    private var delayRemaining: TimeInterval = 0
    private var lastPlan = ""
    private var lastTick = Date()
    private var work: Task<Void, Never>?
    private var persist = true
    let testing: Bool

    init(testRoot: URL? = nil) {
        testing = testRoot != nil
        catalog = Catalog(testRoot: testRoot)
        if let testRoot { Storage.root = testRoot.appendingPathComponent("Perde") }
        prefs = Preferences()
        do { prefs = try Preferences.read() } catch {
            persist = false
            message = "Ayar dosyası okunamadı. Dosyayı korumak için bu oturumdaki değişiklikler kaydedilmeyecek."
        }
        screens = NSScreen.screens
        if !testing { launch = SMAppService.mainApp.status == .enabled }
        loadCatalog()
    }
    var movies: [Movie] { prefs.custom + Movie.demos }
    var selected: Movie { movies.first { $0.id == prefs.selected } ?? Movie.demos[0] }
    var active: Movie? { movies.first { $0.id == prefs.active } }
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
        if page.collection { return filtered.first { $0.id == prefs.selected } ?? filtered.first ?? selected }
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
            self.screens = NSScreen.screens
            self.sleeping = self.engine.sleeping
            self.apply()
        }
        engine.observe()
        apply()
        ticker = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        ticker?.tolerance = 0.5
    }
    func save() {
        guard persist else { return }
        do { try prefs.write() } catch { message = "Ayarlar kaydedilemedi. \(error.localizedDescription)" }
    }
    func tick() {
        let now = Date()
        defer { lastTick = now }
        guard prefs.rotate > 0, isPlaying else { return }
        delayRemaining -= min(4, now.timeIntervalSince(lastTick))
        if delayRemaining <= 0 {
            delayRemaining = Double(prefs.rotate) * 60
            if let movie = prefs.next(after: prefs.active) { activate(movie) }
        }
    }
    func apply() {
        let plan = "\(prefs.active ?? "")-\(prefs.rotate)"
        if plan != lastPlan {
            lastPlan = plan
            delayRemaining = Double(prefs.rotate) * 60
            lastTick = Date()
        }
        if let active, !FileManager.default.fileExists(atPath: active.url.path) {
            engine.stop()
            pauseReason = "Dosya bulunamadı"
            return
        }
        let reason = engine.sync(active, prefs)
        if pauseReason != reason { pauseReason = reason }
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
        if active == movie { toast(pauseReason ?? "Masaüstünde oynatılıyor") }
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
        alert.messageText = "“\(movie.title)” kitaplıktan kaldırılsın mı?"
        alert.informativeText =
            "Yalnızca Perde’deki kopya silinir. Özgün dosya ve varsa kilit ekranı kopyası korunur."
        alert.addButton(withTitle: "Kaldır")
        alert.addButton(withTitle: "Vazgeç")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        var p = prefs
        if p.active == movie.id { p.active = nil }
        if p.selected == movie.id { p.selected = "kuzey" }
        p.custom.removeAll { $0.id == movie.id }
        p.favorites.remove(movie.id)
        do {
            guard persist else { throw PerdeError("Kitaplık şu anda salt okunur.") }
            try p.write()
            prefs = p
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
        panel.prompt = "Ekle"
        panel.message = "Videolar Perde kitaplığına kopyalanır."
        if panel.runModal() == .OK { insert(panel.urls) }
    }
    func insert(_ files: [URL]) {
        guard busy == nil, !files.isEmpty else { return }
        guard persist else {
            message = "Ayar dosyası okunamadığı için kitaplıkta değişiklik yapılamıyor."
            return
        }
        busy = "Videolar ekleniyor"
        work = Task {
            defer { finished() }
            var added = [Movie]()
            var errors = [String]()
            for (index, url) in files.enumerated() {
                if Task.isCancelled { break }
                busy = "Video ekleniyor · \(index+1)/\(files.count)"
                do { added.append(try await Movie.copyFrom(url)) } catch {
                    errors.append("\(url.lastPathComponent) — \(error.localizedDescription)")
                }
            }
            if let first = added.first {
                var p = prefs
                p.custom.insert(contentsOf: added, at: 0)
                p.selected = first.id
                prefs = p
                page = .mine
                toast("\(added.count) video eklendi")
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
        ticker?.invalidate()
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
        busy = "Video hazırlanıyor"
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
