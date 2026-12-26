import SwiftUI

typealias Local<Value> = SwiftUI.State<Value>

extension Color {
    static let night = Color(red: 0.048, green: 0.059, blue: 0.083)
    static let rail = Color(red: 0.077, green: 0.092, blue: 0.122)
    static let tile = Color(red: 0.102, green: 0.121, blue: 0.158)
    static var ice: Color { Palette.accent }
    static let soft = Color(red: 0.63, green: 0.68, blue: 0.75)
    static let edge = Color.white.opacity(0.09)
}

struct PerdeButton: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).lineLimit(1)
            .padding(.horizontal, 15).frame(height: 36)
            .foregroundStyle(primary ? Color.night : .white)
            .background(primary ? Color.ice : Color.white.opacity(0.115), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(primary ? 0 : 0.09)))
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
                .background(.white.opacity(0.075), in: Circle()).overlay(Circle().stroke(.white.opacity(0.17)))
        }.buttonStyle(.plain).accessibilityLabel(title).help(title)
    }
}
struct Poster: View {
    let movie: Movie
    static let cache: NSCache<NSURL, NSImage> = {
        let images = NSCache<NSURL, NSImage>()
        images.countLimit = 24
        images.totalCostLimit = 48 * 1024 * 1024
        return images
    }()
    private var picture: NSImage {
        let path = movie.poster as NSURL
        if let cached = Self.cache.object(forKey: path) { return cached }
        let image = NSImage(contentsOf: movie.poster) ?? NSImage()
        let bitmap = image.representations.first
        let cost = (bitmap?.pixelsWide ?? 0) * (bitmap?.pixelsHigh ?? 0) * 4
        Self.cache.setObject(image, forKey: path, cost: cost)
        return image
    }
    var body: some View {
        GeometryReader { g in
            Image(nsImage: picture).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height)
                .clipped()
        }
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
                    colors: [.black.opacity(0.22), .clear, .black.opacity(0.12), .black.opacity(0.87)],
                    startPoint: .top,
                    endPoint: .bottom)
                VStack(spacing: 0) {
                    HStack {
                        HStack(spacing: 7) {
                            Image(systemName: app.previewRunning ? "waveform" : "pause.fill").font(
                                .system(size: 11, weight: .semibold)
                            )
                            .foregroundStyle(Color.ice)
                            Text(app.active == movie ? (app.isPlaying ? tr("MASAÜSTÜNDE","ON DESKTOP") : tr("BEKLEMEDE","PAUSED")) : tr("ÖNİZLEME","PREVIEW"))
                                .font(.system(size: 10, weight: .bold)).tracking(1.2)
                        }.padding(.horizontal, 12).frame(height: 28).background(
                            .black.opacity(0.44), in: Capsule())
                        Spacer()
                        let liked = app.prefs.favorites.contains(movie.id)
                        Disc(
                            symbol: liked ? "heart.fill" : "heart",
                            title: liked ? tr("Favorilerden çıkar","Remove favorite") : tr("Favorilere ekle","Add favorite"), lit: liked
                        ) { app.like(movie) }
                        Disc(
                            symbol: app.previewRunning ? "pause.fill" : "play.fill",
                            title: app.previewRunning ? tr("Önizlemeyi duraklat","Pause preview") : tr("Önizlemeyi oynat","Play preview")
                        ) { app.previewRunning.toggle() }
                        Disc(symbol: "arrow.up.left.and.arrow.down.right", title: tr("Büyük önizleme","Expand preview")) {
                            app.enlarged = true
                        }
                    }
                    Spacer()
                    HStack(alignment: .bottom, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(movie.title).font(.system(size: 37, weight: .bold, design: .rounded)).lineLimit(
                                1
                            )
                            .minimumScaleFactor(0.65)
                            Text(movie.detail).font(.system(size: 12, weight: .medium)).foregroundStyle(
                                .white.opacity(0.77))
                        }
                        Spacer(minLength: 1)
                        Button {
                            app.openLock(movie)
                        } label: {
                            Label(tr("Kilit ekranı","Lock screen"), systemImage: "lock")
                        }.buttonStyle(PerdeButton())
                        let inUse = app.active == movie
                        if inUse { Disc(symbol: "stop.fill", title: tr("Masaüstünü kapat","Stop wallpaper"), action: app.stop) }
                        Button {
                            if inUse { app.pause() } else { app.use(movie) }
                        } label: {
                            Label(
                                inUse ? (app.prefs.paused ? tr("Sürdür","Resume") : tr("Duraklat","Pause")) : tr("Masaüstüne uygula","Apply to desktop"),
                                systemImage: inUse ? (app.prefs.paused ? "play.fill" : "pause.fill") : "display")
                        }.buttonStyle(PerdeButton(primary: true))
                    }.padding(.bottom, 10).padding(.horizontal, 8)
                }.padding(20)
            } else {
                VStack {
                    HStack {
                        Spacer()
                        Disc(
                            symbol: app.previewRunning ? "pause.fill" : "play.fill", title: tr("Oynat veya duraklat","Play or pause")
                        ) { app.previewRunning.toggle() }
                        Disc(symbol: "xmark", title: tr("Kapat","Close")) { app.enlarged = false }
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
        ZStack {
            Button {
                app.select(movie)
            } label: {
                ZStack {
                    Poster(movie: movie)
                    if hovering && app.previewing && !chosen {
                        Film(movie:movie,playing:true,options:app.prefs,error:{ _ in }).allowsHitTesting(false)
                    }
                    LinearGradient(
                        colors: [.black.opacity(0.22), .clear, .black.opacity(0.2), .black.opacity(0.92)],
                        startPoint: .top, endPoint: .bottom)
                    VStack(alignment: .leading) {
                        HStack(spacing: 5) {
                            if movie == app.active {
                                Image(systemName: "display").foregroundStyle(Color.ice)
                            }
                            Text(movie.runtime).monospacedDigit()
                        }.font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 8).frame(height: 21).background(
                                .black.opacity(0.4), in: Capsule())
                        Spacer()
                        Text(movie.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                            .lineLimit(1).padding(.trailing, 25)
                    }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    if hovering && !chosen {
                        Image(systemName: "play.fill").font(.system(size: 14)).frame(width: 33, height: 33)
                            .background(.black.opacity(0.45), in: Circle())
                    }
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            VStack {
                Button {
                    app.like(movie)
                } label: {
                    Image(systemName: liked ? "heart.fill" : "heart").font(.system(size: 13, weight: .medium))
                        .foregroundStyle(liked ? Color.ice : Color.white).frame(width: 28, height: 28)
                        .background(.black.opacity(0.38), in: Circle())
                }.buttonStyle(.plain).help(liked ? tr("Favorilerden çıkar","Remove favorite") : tr("Favorilere ekle","Add favorite"))
                Spacer()
                Menu {
                    actions
                } label: {
                    Image(systemName: "ellipsis").frame(width: 22, height: 20)
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help(tr("Video seçenekleri","Video options"))
            }.padding(10).padding(.bottom, 3).frame(maxWidth: .infinity, alignment: .trailing)
        }.aspectRatio(1.65, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16).strokeBorder(
                    chosen ? Color.ice : (hovering ? Color.white.opacity(0.55) : Color.edge),
                    lineWidth: chosen ? 2 : 1
                ).allowsHitTesting(false)
            )
            .onHover { hovering = $0 }.contextMenu { actions }
    }
    @ViewBuilder var actions: some View {
        Button("Önizle") { app.select(movie) }
        Button(tr("Masaüstüne uygula","Apply to desktop")) { app.use(movie) }
        Button(tr("Kilit ekranında kullan…","Use on lock screen…")) { app.openLock(movie) }
        Button(app.prefs.favorites.contains(movie.id) ? tr("Favorilerden çıkar","Remove favorite") : tr("Favorilere ekle","Add favorite")) {
            app.like(movie)
        }
        Divider()
        Button(tr("Finder’da göster","Show in Finder")) { NSWorkspace.shared.activateFileViewerSelecting([movie.url]) }
        if !movie.included {
            Button(tr("Kitaplıktan kaldır…","Remove from library…"), role: .destructive) { app.remove(movie) }.disabled(app.busy != nil)
        }
    }
}

struct LibraryPage: View {
    @EnvironmentObject var app: Studio
    var height: CGFloat
    var body: some View {
        if app.filtered.isEmpty {
            Filters()
            VStack(spacing: 14) {
                Image(systemName: !app.query.isEmpty ? "magnifyingglass" : app.page.symbol).font(
                    .system(size: 35, weight: .light)
                ).foregroundStyle(Color.ice)
                Text(
                    !app.query.isEmpty
                        ? tr("Eşleşen video yok","No matches") : app.page == .hearts ? tr("Henüz favorin yok","No favorites yet") : tr("İlk videonu ekle","Add your first video")
                ).font(.title2.bold())
                Text(
                    !app.query.isEmpty
                        ? tr("Başka bir adla aramayı dene.","Try a different name.")
                        : app.page == .hearts
                            ? tr("Videoların üzerindeki kalbe tıklayarak buraya ekleyebilirsin.","Click a heart to add videos here.")
                            : tr("MP4, MOV veya M4V dosyalarını bu pencereye bırak.","Drop MP4, MOV or M4V files into this window.")
                ).foregroundStyle(Color.soft)
                if !app.query.isEmpty {
                    Button(tr("Aramayı temizle","Clear search")) { app.query = "" }.buttonStyle(PerdeButton())
                } else if app.page == .mine {
                    Button(tr("Video ekle","Add video"), action: app.choose).buttonStyle(PerdeButton(primary: true))
                } else {
                    Button(tr("Tüm videolar","All videos")) { app.page = .library }.buttonStyle(PerdeButton())
                }
            }.frame(maxWidth: .infinity, minHeight: height * 0.65)
        } else {
            Hero(movie: app.current).frame(height: max(255, min(height * 0.508, 560)))
            Filters().padding(.top, 21).padding(.bottom, 16)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 201, maximum: 320), spacing: 16)],
                alignment: .leading, spacing: 16
            ) {
                ForEach(app.filtered) { Card(movie: $0) }
            }.padding(2)
        }
    }
}
