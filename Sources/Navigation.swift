import SwiftUI

struct Toolbar: View {
    @EnvironmentObject var app: Studio
    private static let logo = NSImage(contentsOf: Storage.bundled.appendingPathComponent("Logo.png")) ?? NSImage()
    func tab(_ page: Page, _ title: String) -> some View {
        let active = page == .library ? app.page.collection : app.page == page
        return Button {
            app.page = page
        } label: {
            Label(title, systemImage: page.symbol).font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 9).frame(height: 33)
                .foregroundStyle(active ? Color.white : Color.soft)
                .background(active ? Color.white.opacity(0.125) : .clear, in: Capsule())
                .overlay(Capsule().stroke(active ? Color.edge : .clear))
                .contentShape(Capsule())
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
    }
    var body: some View {
        ZStack {
            HStack(spacing: 5) {
                Image(nsImage: Self.logo)
                .resizable().frame(width: 38, height: 38)
                Text("Perde").font(.system(size: 22, weight: .bold, design: .rounded))
                Spacer()
                Button(action: app.choose) { Label(tr("Video ekle","Add video"), systemImage: "plus") }
                    .buttonStyle(PerdeButton(primary: true)).disabled(app.busy != nil)
                Disc(symbol: "gearshape", title: tr("Ayarlar","Settings"), lit: app.page == .setup) { app.page = .setup }
                    .padding(.leading, 5)
            }
            HStack(spacing: 2) {
                tab(.library, tr("Kitaplık","Library"))
                tab(.discover, tr("Keşfet","Discover"))
                tab(.lab,tr("Stüdyo","Studio"))
                tab(.desktop, tr("Masaüstü","Desktop"))
                tab(.lock, tr("Kilit ekranı","Lock screen"))
            }.padding(4).frosted().overlay(Capsule().stroke(Color.edge)).offset(x:-30)
        }.padding(.horizontal, 26).padding(.top, 30).padding(.bottom, 17)
    }
}

struct Filters: View {
    @EnvironmentObject var app: Studio
    func filter(_ title: String, _ page: Page, _ count: Int) -> some View {
        let chosen = app.page == page
        return Button {
            app.page = page
        } label: {
            HStack(spacing: 7) {
                if page != .library { Image(systemName: page.symbol).font(.system(size: 12, weight: .semibold)) }
                Text(title).font(.system(size: 14, weight: .semibold))
                Text("\(count)").font(.system(size: 11, weight: .bold)).monospacedDigit()
                    .padding(.horizontal, 6).padding(.vertical, 2).background(.white.opacity(0.09), in: Capsule())
            }.foregroundStyle(chosen ? Color.ice : Color.soft)
                .padding(.horizontal, 10).frame(height: 35)
                .background(chosen ? Color.ice.opacity(0.11) : .clear, in: Capsule()).contentShape(Capsule())
        }.buttonStyle(.plain)
    }
    var body: some View {
        HStack(spacing: 6) {
            filter(tr("Tümü","All"), .library, app.movies.count)
            filter(tr("Favoriler","Favorites"), .hearts, app.prefs.favorites.count)
            filter(tr("Eklediklerim","Imports"), .mine, app.prefs.custom.count)
            Spacer(minLength: 5)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.soft)
                TextField(tr("Video ara","Search"), text: $app.query).textFieldStyle(.plain).font(.system(size: 13))
                if !app.query.isEmpty {
                    Button {
                        app.query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 13).frame(width: 172, height: 33)
                .background(.white.opacity(0.055), in: Capsule()).overlay(Capsule().stroke(Color.edge))
            Disc(symbol: "shuffle", title: tr("Rastgele önizle","Preview random video")) {
                if let item = app.filtered.filter({ $0 != app.current }).randomElement() { app.select(item) }
            }.disabled(app.filtered.count < 2).opacity(app.filtered.count < 2 ? 0.45 : 1)
        }
    }
}
