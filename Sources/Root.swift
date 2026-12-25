import SwiftUI

struct Root: View {
    @EnvironmentObject var app: Studio
    @Local var drop = false
    var header: some View {
        HStack(spacing: 13) {
            Text(app.page.rawValue).font(.system(size: 26, weight: .bold))
            Spacer()
            if app.page.collection {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.soft)
                    TextField("Video ara", text: $app.query).textFieldStyle(.plain).font(.system(size: 13))
                    if !app.query.isEmpty {
                        Button {
                            app.query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal, 12).frame(width: 172, height: 35)
                    .background(Color.tile, in: RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.edge))
            }
            Button(action: app.choose) { Label("Video ekle", systemImage: "plus") }.buttonStyle(
                PerdeButton(primary: true)
            )
            .disabled(app.busy != nil)
        }.padding(.top, 36).padding(.bottom, 21).padding(.horizontal, 29)
    }
    var body: some View {
        ZStack {
            Color.night
            HStack(spacing: 0) {
                Rail()
                Rectangle().fill(Color.edge).frame(width: 1)
                GeometryReader { g in
                    VStack(spacing: 0) {
                        header
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                switch app.page {
                                case .desktop: DesktopControls()
                                case .lock: LockControls()
                                case .setup: SetupControls()
                                default: LibraryPage(height: g.size.height)
                                }
                            }.padding(.horizontal, 29).padding(.vertical, 2).padding(.bottom, 28).frame(
                                maxWidth: .infinity)
                        }.id(app.page)
                    }
                }
            }
            if app.enlarged {
                Hero(movie: app.current, big: true)
            }
            if drop {
                RoundedRectangle(cornerRadius: 20).fill(Color.night.opacity(0.9))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20).stroke(
                            Color.ice, style: StrokeStyle(lineWidth: 2, dash: [9, 7]))
                    )
                    .overlay(
                        Label("Videoları buraya bırak", systemImage: "plus.circle").font(.title2.bold())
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
                    Button("İptal", action: app.cancel)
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
                Button("Tamam") { app.message = nil }
            } message: {
                Text(app.message ?? "")
            }
            .foregroundStyle(Color.white).tint(Color.ice).preferredColorScheme(.dark).ignoresSafeArea()
    }
}
