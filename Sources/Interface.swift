import SwiftUI

typealias Local<Value> = SwiftUI.State<Value>

extension Color {
    static let night = Color(red: 0.048, green: 0.059, blue: 0.083)
    static let rail = Color(red: 0.077, green: 0.092, blue: 0.122)
    static let tile = Color(red: 0.102, green: 0.121, blue: 0.158)
    static let ice = Color(red: 0.45, green: 0.91, blue: 0.89)
    static let soft = Color(red: 0.63, green: 0.68, blue: 0.75)
    static let edge = Color.white.opacity(0.09)
}

struct PerdeButton: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).lineLimit(1)
            .padding(.horizontal, 15).frame(height: 36)
            .foregroundStyle(primary ? Color.night : .white)
            .background(primary ? Color.ice : Color.white.opacity(0.115), in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(primary ? 0 : 0.09)))
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
struct Disc: View {
    let symbol: String
    let title: String
    var lit = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 14, weight: .medium))
                .frame(width: 34, height: 34).foregroundStyle(lit ? Color.ice : .white)
                .background(.black.opacity(0.4), in: Circle()).overlay(Circle().stroke(.white.opacity(0.17)))
        }.buttonStyle(.plain).accessibilityLabel(title).help(title)
    }
}
struct Poster: View {
    let movie: Movie
    static let cache = NSCache<NSURL, NSImage>()
    private var picture: NSImage {
        let path = movie.poster as NSURL
        if let cached = Self.cache.object(forKey: path) { return cached }
        let image = NSImage(contentsOf: movie.poster) ?? NSImage()
        Self.cache.countLimit = 24
        Self.cache.setObject(image, forKey: path)
        return image
    }
    var body: some View {
        GeometryReader { g in
            Image(nsImage: picture).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height)
                .clipped()
        }
    }
}
struct Rail: View {
    @EnvironmentObject var app: Studio
    func item(_ page: Page, _ count: Int? = nil) -> some View {
        let current = app.page == page
        return Button {
            app.page = page
        } label: {
            HStack(spacing: 11) {
                Image(systemName: page.symbol).font(.system(size: 15, weight: .medium)).frame(width: 19)
                Text(page.rawValue).font(.system(size: 14, weight: current ? .semibold : .medium))
                Spacer()
                if let count {
                    Text("\(count)").font(.system(size: 12, weight: .medium, design: .rounded)).opacity(0.7)
                }
            }.foregroundStyle(current ? Color.ice : .white.opacity(0.79))
                .padding(.horizontal, 12).frame(height: 39)
                .background(
                    current ? Color.ice.opacity(0.125) : Color.clear, in: RoundedRectangle(cornerRadius: 11)
                )
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    func section(_ name: String) -> some View {
        Text(name).font(.system(size: 10.5, weight: .bold)).tracking(1.35).foregroundStyle(
            Color.soft.opacity(0.86)
        )
        .padding(.leading, 13).padding(.bottom, 6)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                Image(
                    nsImage: NSImage(contentsOf: Storage.bundled.appendingPathComponent("Logo.png")) ?? NSImage()
                )
                .resizable().frame(width: 43, height: 43)
                Text("Perde").font(.system(size: 23, weight: .bold, design: .rounded))
            }.padding(.leading, 4).padding(.top, 44).padding(.bottom, 31)
            section("KİTAPLIK")
            item(.library, app.movies.count)
            item(.hearts, app.prefs.favorites.count)
            item(.mine, app.prefs.custom.count)
            section("YÖNETİM").padding(.top, 28)
            item(.desktop)
            item(.lock)
            item(.setup)
            Spacer()
            Divider().opacity(0.65).padding(.horizontal, 7)
            if let m = app.active {
                HStack {
                    Circle().fill(app.isPlaying ? Color.ice : .orange).frame(width: 7, height: 7)
                    Text(app.pauseReason ?? "Oynatılıyor").font(.system(size: 12)).foregroundStyle(Color.soft)
                }.padding(.leading, 7).padding(.top, 11)
                HStack(spacing: 8) {
                    Button {
                        app.page = .desktop
                    } label: {
                        Text(m.title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                    }.buttonStyle(.plain)
                    Spacer(minLength: 0)
                    Button(action: app.pause) { Image(systemName: app.prefs.paused ? "play.fill" : "pause.fill") }
                        .help(app.prefs.paused ? "Sürdür" : "Duraklat")
                    Button(action: app.next) { Image(systemName: "forward.end.fill") }.help("Sonraki video")
                }.buttonStyle(.plain).padding(.horizontal, 7).padding(.bottom, 22).padding(.top, 3)
            } else {
                Label("Masaüstü kapalı", systemImage: "display").foregroundStyle(Color.soft)
                    .font(.system(size: 12, weight: .medium)).padding(.leading, 9).padding(.top, 14).padding(
                        .bottom, 23)
            }
        }.padding(.horizontal, 14).frame(width: 210).background(Color.rail)
    }
}

struct Hero: View {
    @EnvironmentObject var app: Studio
    let movie: Movie
    var big = false
    var body: some View {
        ZStack {
            Color.black
            if app.prefs.scale == .fill {
                Poster(movie: movie).opacity(1 - app.prefs.dim)
            }
            if app.visible && (!app.enlarged || big) {
                Film(movie: movie, playing: app.previewing, options: app.prefs) { reason in
                    app.previewRunning = false
                    app.message = reason
                }.allowsHitTesting(false)
            }
            if !big {
                LinearGradient(
                    colors: [.clear, .black.opacity(0.03), .black.opacity(0.84)], startPoint: .top,
                    endPoint: .bottom)
                VStack(spacing: 0) {
                    HStack {
                        HStack(spacing: 7) {
                            Image(systemName: app.previewRunning ? "waveform" : "pause.fill").font(
                                .system(size: 11, weight: .semibold)
                            )
                            .foregroundStyle(Color.ice)
                            Text("ÖNİZLEME").font(.system(size: 10, weight: .bold)).tracking(1.2)
                        }.padding(.horizontal, 12).frame(height: 28).background(
                            .black.opacity(0.44), in: Capsule())
                        Spacer()
                        Disc(
                            symbol: app.previewRunning ? "pause.fill" : "play.fill",
                            title: app.previewRunning ? "Önizlemeyi duraklat" : "Önizlemeyi oynat"
                        ) { app.previewRunning.toggle() }
                        Disc(symbol: "arrow.up.left.and.arrow.down.right", title: "Büyük önizleme") {
                            app.enlarged = true
                        }
                    }
                    Spacer()
                    HStack(alignment: .bottom, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(movie.title).font(.system(size: 30, weight: .bold)).lineLimit(1)
                                .minimumScaleFactor(0.65)
                            Text(movie.detail).font(.system(size: 12, weight: .medium)).foregroundStyle(
                                .white.opacity(0.77))
                        }
                        Spacer(minLength: 1)
                        Button {
                            app.openLock(movie)
                        } label: {
                            Label("Kilit ekranı", systemImage: "lock")
                        }.buttonStyle(PerdeButton())
                        let inUse = app.active == movie
                        Button {
                            if inUse { app.pause() } else { app.use(movie) }
                        } label: {
                            Label(
                                inUse ? (app.prefs.paused ? "Sürdür" : "Duraklat") : "Masaüstüne uygula",
                                systemImage: inUse ? (app.prefs.paused ? "play.fill" : "pause.fill") : "display")
                        }.buttonStyle(PerdeButton(primary: true))
                    }.padding(.bottom, 6).padding(.horizontal, 4)
                }.padding(20)
            } else {
                VStack {
                    HStack {
                        Spacer()
                        Disc(
                            symbol: app.previewRunning ? "pause.fill" : "play.fill", title: "Oynat veya duraklat"
                        ) { app.previewRunning.toggle() }
                        Disc(symbol: "xmark", title: "Kapat") { app.enlarged = false }
                    }.padding(22)
                    Spacer()
                }
            }
        }.clipShape(RoundedRectangle(cornerRadius: big ? 0 : 19, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: big ? 0 : 19).stroke(Color.edge))
    }
}

struct Card: View {
    @EnvironmentObject var app: Studio
    var movie: Movie
    @Local private var hovering = false
    var body: some View {
        let chosen = movie == app.current
        let liked = app.prefs.favorites.contains(movie.id)
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Poster(movie: movie)
                LinearGradient(colors: [.clear, .black.opacity(0.27)], startPoint: .center, endPoint: .bottom)
                if hovering && !chosen {
                    Image(systemName: "play.fill").font(.system(size: 15)).frame(width: 33, height: 33)
                        .background(.black.opacity(0.45), in: Circle())
                }
                VStack {
                    HStack {
                        if movie == app.active {
                            Image(systemName: "display").font(.system(size: 11, weight: .bold)).foregroundStyle(
                                Color.ice
                            )
                            .padding(6).background(.black.opacity(0.6), in: Circle())
                        }
                        Spacer()
                        Button {
                            app.like(movie)
                        } label: {
                            Image(systemName: liked ? "heart.fill" : "heart").font(
                                .system(size: 13, weight: .medium)
                            )
                            .foregroundStyle(liked ? Color(red: 1, green: 0.44, blue: 0.56) : Color.white)
                            .frame(width: 26, height: 26).background(.black.opacity(0.36), in: Circle())
                        }.buttonStyle(.plain).help(liked ? "Favorilerden çıkar" : "Favorilere ekle")
                    }
                    Spacer()
                    HStack {
                        Spacer()
                        Text(movie.runtime).font(.system(size: 10.5, weight: .medium).monospacedDigit())
                            .padding(.horizontal, 6).padding(.vertical, 3).background(
                                .black.opacity(0.52), in: RoundedRectangle(cornerRadius: 5))
                    }
                }.padding(8)
            }.aspectRatio(1.68, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12).stroke(
                        chosen ? Color.ice : (hovering ? Color.white.opacity(0.5) : Color.edge),
                        lineWidth: chosen ? 2 : 1))
            HStack(spacing: 3) {
                Text(movie.title).lineLimit(1).font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(chosen ? Color.ice : .white.opacity(0.9))
                Spacer(minLength: 0)
                Menu {
                    actions
                } label: {
                    Image(systemName: "ellipsis").frame(width: 20, height: 16)
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().foregroundStyle(Color.soft)
            }.padding(.horizontal, 2)
        }.contentShape(Rectangle()).onTapGesture { app.select(movie) }
            .onHover { hovering = $0 }.contextMenu { actions }
    }
    @ViewBuilder var actions: some View {
        Button("Önizle") { app.select(movie) }
        Button("Masaüstüne uygula") { app.use(movie) }
        Button("Kilit ekranında kullan…") { app.openLock(movie) }
        Button(app.prefs.favorites.contains(movie.id) ? "Favorilerden çıkar" : "Favorilere ekle") {
            app.like(movie)
        }
        Divider()
        Button("Finder’da göster") { NSWorkspace.shared.activateFileViewerSelecting([movie.url]) }
        if !movie.included {
            Button("Kitaplıktan kaldır…", role: .destructive) { app.remove(movie) }.disabled(app.busy != nil)
        }
    }
}

struct LibraryPage: View {
    @EnvironmentObject var app: Studio
    var height: CGFloat
    var body: some View {
        if app.filtered.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: !app.query.isEmpty ? "magnifyingglass" : app.page.symbol).font(
                    .system(size: 35, weight: .light)
                ).foregroundStyle(Color.ice)
                Text(
                    !app.query.isEmpty
                        ? "Eşleşen video yok" : app.page == .hearts ? "Henüz favorin yok" : "İlk videonu ekle"
                ).font(.title2.bold())
                Text(
                    !app.query.isEmpty
                        ? "Başka bir adla aramayı dene."
                        : app.page == .hearts
                            ? "Videoların üzerindeki kalbe tıklayarak buraya ekleyebilirsin."
                            : "MP4, MOV veya M4V dosyalarını bu pencereye bırak."
                ).foregroundStyle(Color.soft)
                if !app.query.isEmpty {
                    Button("Aramayı temizle") { app.query = "" }.buttonStyle(PerdeButton())
                } else if app.page == .mine {
                    Button("Video ekle", action: app.choose).buttonStyle(PerdeButton(primary: true))
                } else {
                    Button("Tüm videolar") { app.page = .library }.buttonStyle(PerdeButton())
                }
            }.frame(maxWidth: .infinity, minHeight: height * 0.65)
        } else {
            Hero(movie: app.current).frame(height: max(265, min(height * 0.495, 500)))
            HStack(spacing: 9) {
                Text(app.query.isEmpty ? "Koleksiyon" : "Arama sonuçları").font(
                    .system(size: 18, weight: .semibold))
                Text("\(app.filtered.count)").font(.system(size: 13, weight: .medium)).foregroundStyle(Color.soft)
                Spacer()
                Button {
                    if let random = app.filtered.filter({ $0 != app.current }).randomElement() {
                        app.select(random)
                    }
                } label: {
                    Label("Rastgele seç", systemImage: "shuffle").font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.soft)
                }
                .buttonStyle(.plain).disabled(app.filtered.count < 2)
            }.padding(.top, 25).padding(.bottom, 15)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 157, maximum: 285), spacing: 15)], alignment: .leading,
                spacing: 20
            ) {
                ForEach(app.filtered) { Card(movie: $0) }
            }.padding(2)
        }
    }
}
