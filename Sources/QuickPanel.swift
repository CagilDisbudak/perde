import SwiftUI

struct QuickPanel: View {
    @EnvironmentObject var app: Studio
    static let size = NSSize(width: 346, height: 452)
    let open: (Page) -> Void
    let add: () -> Void
    let quit: () -> Void

    private var movie: Movie { app.quickMovie }
    private var started: Bool { app.active != nil }
    private var playing: Bool { started && !app.prefs.paused }
    private var caption: String {
        if app.busy != nil { return "Video hazırlanıyor" }
        if !started { return "Masaüstü kapalı" }
        return app.pauseReason ?? "Masaüstünde oynuyor"
    }

    private func icon(_ name: String, _ title: String, lit: Bool = false, action: @escaping () -> Void)
        -> some View
    {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 15, weight: .medium))
                .foregroundStyle(lit ? Color.ice : .white.opacity(0.9))
                .frame(width: 32, height: 32).contentShape(Circle())
        }.buttonStyle(.plain).help(title).accessibilityLabel(title)
    }

    private var cover: some View {
        ZStack {
            Poster(movie: movie)
            LinearGradient(
                colors: [.black.opacity(0.16), .clear, .black.opacity(0.89)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(app.isPlaying ? Color.ice : started ? .orange : Color.soft).frame(
                            width: 6, height: 6)
                        Text(caption).font(.system(size: 11, weight: .medium)).lineLimit(1)
                    }.padding(.horizontal, 10).frame(height: 25).background(.black.opacity(0.55), in: Capsule())
                    Spacer()
                    let liked = app.prefs.favorites.contains(movie.id)
                    icon(
                        liked ? "heart.fill" : "heart", liked ? "Favorilerden çıkar" : "Favorilere ekle",
                        lit: liked
                    ) { app.like(movie) }
                    .background(.black.opacity(0.42), in: Circle())
                }
                Spacer()
                Menu {
                    ForEach(app.movies) { item in
                        Button {
                            app.activate(item)
                        } label: {
                            if movie.id == item.id {
                                Label(item.title, systemImage: "checkmark")
                            } else {
                                Text(item.title)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Text(movie.title).font(.system(size: 20, weight: .bold)).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold))
                        Spacer(minLength: 0)
                    }.foregroundStyle(.white)
                }.menuStyle(.borderlessButton).menuIndicator(.hidden).help("Video seç ve uygula")
            }.padding(13)
        }.frame(height: 137).clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.edge))
    }
    private var transport: some View {
        HStack(spacing: 0) {
            icon("shuffle", "Karışık oynat", lit: app.prefs.shuffle) { app.prefs.shuffle.toggle() }
            Spacer()
            icon("backward.end.fill", "Önceki video") { app.step(-1) }
            Button(action: app.quickPlay) {
                Image(systemName: playing ? "pause.fill" : "play.fill").font(.system(size: 16, weight: .bold))
                    .frame(width: 40, height: 40).foregroundStyle(Color.night).background(Color.ice, in: Circle())
            }.buttonStyle(.plain).padding(.horizontal, 19)
                .help(playing ? "Duraklat" : started ? "Sürdür" : "Masaüstünde başlat")
                .accessibilityLabel(playing ? "Duraklat" : started ? "Sürdür" : "Masaüstünde başlat")
            icon("forward.end.fill", "Sonraki video") { app.step(1) }
            Spacer()
            icon("stop.fill", "Masaüstü videosunu kapat", action: app.stop).disabled(!started).opacity(
                started ? 1 : 0.3)
        }.padding(.horizontal, 6).frame(height: 60)
    }
    private func slider(
        _ icon: String, _ title: String, _ binding: Binding<Double>, max: Double, enabled: Bool = true
    ) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon).frame(width: 20).foregroundStyle(Color.soft)
            Text(title).font(.system(size: 12, weight: .medium)).frame(width: 61, alignment: .leading)
            Slider(value: binding, in: 0...max, step: 0.01).controlSize(.small).accessibilityLabel(title)
            Text(enabled ? "%\(Int((binding.wrappedValue*100).rounded()))" : "Yok")
                .monospacedDigit().font(.system(size: 11)).foregroundStyle(Color.soft).frame(
                    width: 36, alignment: .trailing)
        }.disabled(!enabled).opacity(enabled ? 1 : 0.65).frame(height: 28)
    }
    private var adjustments: some View {
        VStack(spacing: 4) {
            slider("circle.lefthalf.filled", "Karartma", $app.prefs.dim, max: 0.85)
            slider(
                app.prefs.volume == 0 ? "speaker.slash" : "speaker.wave.2", "Ses", $app.prefs.volume, max: 1,
                enabled: movie.hasAudio
            )
            .help(movie.hasAudio ? "Masaüstü ses düzeyi" : "Bu videoda ses kanalı yok.")
            HStack(spacing: 4) {
                Image(systemName: "speedometer").foregroundStyle(Color.soft).frame(width: 20)
                Text("Hız").font(.system(size: 12, weight: .medium)).fixedSize()
                Spacer(minLength: 0)
                ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                    let selected = app.prefs.rate == rate
                    Button {
                        app.prefs.rate = rate
                    } label: {
                        Text(String(format: "%g×", rate)).font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? Color.ice : Color.soft)
                            .frame(width: 35, height: 24)
                            .background(
                                selected ? Color.ice.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 7)
                            )
                    }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.frame(height: 31)
        }.padding(.horizontal, 11).padding(.vertical, 8).background(
            Color.tile, in: RoundedRectangle(cornerRadius: 14))
    }

    var body: some View {
        VStack(spacing: 0) {
            cover
            transport
            adjustments
            VStack(spacing: 7) {
                HStack {
                    Label("Yerleşim", systemImage: "rectangle.inset.filled")
                    Spacer()
                    Picker("Yerleşim", selection: $app.prefs.scale) {
                        ForEach(Scale.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 187)
                }
                HStack {
                    Label("Otomatik geçiş", systemImage: "timer")
                    Spacer()
                    Picker("Otomatik geçiş", selection: $app.prefs.rotate) {
                        Text("Kapalı").tag(0)
                        ForEach([1, 5, 15, 30, 60, 120], id: \.self) { Text("\($0) dakika").tag($0) }
                    }.labelsHidden().frame(width: 121)
                }
            }.font(.system(size: 12, weight: .medium)).controlSize(.small).padding(.horizontal, 7).padding(
                .top, 12)
            Spacer(minLength: 2)
            Divider()
            HStack(spacing: 6) {
                Button {
                    open(.library)
                } label: {
                    Label("Kitaplığı aç", systemImage: "square.grid.2x2").font(
                        .system(size: 13, weight: .semibold)
                    )
                    .foregroundStyle(Color.ice).padding(.horizontal, 7).frame(height: 33)
                }.buttonStyle(.plain)
                Spacer()
                icon("plus", "Video ekle", action: add).disabled(app.busy != nil)
                icon("display", "Masaüstü ayarları") { open(.desktop) }
                QuickUpdate(updates: app.updates).disabled(app.busy != nil)
                icon("gearshape", "Ayarlar") { open(.setup) }
                icon("power", "Perde’den çık", action: quit)
            }.padding(.top, 8)
        }.padding(12).frame(width: Self.size.width, height: Self.size.height)
            .foregroundStyle(.white).tint(Color.ice).background(Color.rail)
            .overlay(alignment: .top) {
                if let problem = app.message, !app.visible {
                    Button {
                        app.message = nil
                    } label: {
                        HStack {
                            Text(problem).font(.callout).lineLimit(4)
                            Spacer()
                            Image(systemName: "xmark")
                        }
                        .padding(12).background(Color.tile, in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain).padding(12)
                }
            }.preferredColorScheme(.dark)
    }
}
