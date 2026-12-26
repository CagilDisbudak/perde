import SwiftUI

struct Root: View {
    @EnvironmentObject var app: Studio
    @Local var drop = false
    var body: some View {
        ZStack {
            Color.night
            RadialGradient(
                colors: [Color.ice.opacity(0.14), .clear], center: .topLeading, startRadius: 0,
                endRadius: 715
            ).allowsHitTesting(false)
            GeometryReader { g in
                VStack(spacing: 0) {
                    Toolbar()
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            if !app.page.collection {
                                Text(app.page.displayName).font(.system(size: 26, weight: .bold)).padding(
                                    .bottom, 19)
                            }
                            switch app.page {
                            case .discover: Discover()
                            case .lab: Lab()
                            case .desktop: DesktopControls()
                            case .lock: LockControls()
                            case .setup: SetupControls()
                            default: LibraryPage(height: g.size.height)
                            }
                        }.frame(maxWidth: app.page.collection ? .infinity : 890, alignment: .leading)
                            .padding(.horizontal, 26).padding(.vertical, 2).padding(.bottom, 28).frame(
                                maxWidth: .infinity)
                    }.id(app.page.collection ? Page.library : app.page)
                }
            }
            if app.enlarged && app.page.collection {
                Hero(movie: app.current, big: true)
            }
            if drop {
                RoundedRectangle(cornerRadius: 20).fill(Color.night.opacity(0.9))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20).stroke(
                            Color.ice, style: StrokeStyle(lineWidth: 2, dash: [9, 7]))
                    )
                    .overlay(
                        Label(tr("Videoları buraya bırak","Drop videos here"), systemImage: "plus.circle").font(.title2.bold())
                            .foregroundStyle(Color.ice)
                    )
                    .padding(17).allowsHitTesting(false)
            }
            if let job = app.busy {
                Color.black.opacity(0.42).ignoresSafeArea()
                VStack(spacing: 17) {
                    Text(job).font(.headline)
                    if let f = app.fraction {
                        ProgressView(value: f).tint(Color.ice)
                    } else {
                        ProgressView().controlSize(.small)
                    }
                    Button(tr("İptal","Cancel"), action: app.cancel)
                }.padding(25).frame(width: 325).background(Color.rail, in: RoundedRectangle(cornerRadius: 19))
            } else if let info = app.banner {
                VStack {
                    Spacer()
                    Label(info, systemImage: "checkmark.circle.fill").foregroundStyle(Color.ice)
                        .padding(.horizontal, 18).padding(.vertical, 11).background(Color.tile, in: Capsule())
                        .shadow(radius: 10)
                        .padding(.bottom, 18)
                }.allowsHitTesting(false)
            }
        }.frame(minWidth: 955, minHeight: 635)
            .id(app.prefs.plus.language)
            .dropDestination(for: URL.self) { urls, _ in
                guard !urls.isEmpty, app.busy == nil else { return false }
                app.enlarged = false
                app.insert(urls)
                return true
            } isTargeted: {
                drop = $0
            }
            .onExitCommand { app.enlarged = false }
            .alert(
                "Perde", isPresented: Binding(get: { app.message != nil }, set: { if !$0 { app.message = nil } })
            ) {
                Button(tr("Tamam","OK")) { app.message = nil }
            } message: {
                Text(app.message ?? "")
            }
            .foregroundStyle(Color.white).tint(Color.ice).preferredColorScheme(.dark).ignoresSafeArea()
    }
}
