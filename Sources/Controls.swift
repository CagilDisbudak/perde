import SwiftUI

struct Panel<Content: View>: View {
    let heading: String
    @ViewBuilder let content: () -> Content
    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        heading = title
        self.content = content
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(heading).font(.system(size: 16, weight: .semibold))
            content()
        }.padding(21).frame(maxWidth: .infinity, alignment: .leading).background(
            Color.tile, in: RoundedRectangle(cornerRadius: 17)
        )
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.edge))
    }
}
struct Setting<Content: View>: View {
    var title: String
    var detail: String?
    @ViewBuilder var control: () -> Content
    init(_ title: String, _ detail: String? = nil, @ViewBuilder control: @escaping () -> Content) {
        self.title = title
        self.detail = detail
        self.control = control
    }
    var body: some View {
        HStack(spacing: 15) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 14, weight: .medium))
                if let detail {
                    Text(detail).font(.system(size: 12)).foregroundStyle(Color.soft).fixedSize(
                        horizontal: false, vertical: true)
                }
            }
            Spacer()
            control().labelsHidden().toggleStyle(.switch).controlSize(.regular)
        }.frame(minHeight: 28)
    }
}

struct DesktopControls: View {
    @EnvironmentObject var app: Studio
    var body: some View {
        let m = app.active ?? app.selected
        VStack(alignment: .leading, spacing: 17) {
            HStack(spacing: 19) {
                ZStack {
                    Poster(movie: m).opacity(1 - app.prefs.dim)
                    if app.visible {
                        Film(
                            movie: m, playing: !app.sleeping && (app.active == nil || app.isPlaying),
                            options: app.prefs
                        ) { app.message = $0 }
                    }
                }.frame(width: 224, height: 129).clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 10) {
                    Text(m.title).font(.title2.bold()).lineLimit(1)
                    Text(app.active == nil ? "Önizleme" : app.pauseReason ?? "Masaüstünde oynatılıyor")
                        .foregroundStyle(Color.soft)
                    HStack {
                        Button(action: app.pause) {
                            Label(
                                app.active == nil ? "Uygula" : app.prefs.paused ? "Sürdür" : "Duraklat",
                                systemImage: app.active == nil || app.prefs.paused ? "play.fill" : "pause.fill")
                        }.buttonStyle(PerdeButton(primary: true))
                        if app.active != nil {
                            Button("Sonraki", action: app.next).buttonStyle(PerdeButton())
                            Button("Kapat", action: app.stop).buttonStyle(PerdeButton()).help(
                                "Masaüstünde oynatmayı kapat")
                        }
                    }
                }
            }.padding(.bottom, 5)
            Panel("Görüntü ve ses") {
                Setting("Ekran") {
                    Picker("Ekran", selection: $app.prefs.screen) {
                        Text("Tüm ekranlar").tag("all")
                        ForEach(app.screens, id: \.code) { screen in Text(screen.localizedName).tag(screen.code) }
                        if app.prefs.screen != "all"
                            && !app.screens.contains(where: { $0.code == app.prefs.screen })
                        {
                            Text("Bağlı olmayan ekran").tag(app.prefs.screen)
                        }
                    }.frame(width: 245)
                }
                Setting("Yerleşim") {
                    Picker("Yerleşim", selection: $app.prefs.scale) {
                        ForEach(Scale.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 245)
                }
                Setting("Tam ekran geçişi", "Geçişlerde videodan bir kare kullan. Masaüstü videosunu kapatınca önceki resim geri gelir.") {
                    Toggle("Geçiş karesi", isOn: $app.prefs.usesTransitionFrame)
                }
                Setting("Oynatma hızı") {
                    Picker("Oynatma hızı", selection: $app.prefs.rate) {
                        ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                            Text(String(format: "%g×", rate)).tag(rate)
                        }
                    }.frame(width: 130)
                }
                Setting("Karartma") {
                    Slider(value: $app.prefs.dim, in: 0...0.85, step: 0.05).frame(width: 190)
                    Text("%\(Int((app.prefs.dim*100).rounded()))").monospacedDigit().frame(
                        width: 40, alignment: .trailing)
                }
                Setting("Ses düzeyi", m.hasAudio ? "Önizleme her zaman sessizdir." : "Bu videoda ses kanalı yok.")
                {
                    Slider(value: $app.prefs.volume, in: 0...1, step: 0.01).frame(width: 190).disabled(
                        !m.hasAudio)
                    Text("%\(Int((app.prefs.volume*100).rounded()))").monospacedDigit().frame(
                        width: 40, alignment: .trailing)
                }
            }
            Panel("Otomatik geçiş") {
                Setting("Video değiştirme sıklığı") {
                    Picker("Sıklık", selection: $app.prefs.rotate) {
                        Text("Kapalı").tag(0)
                        ForEach([1, 5, 15, 30, 60, 120], id: \.self) { Text("\($0) dakika").tag($0) }
                    }.frame(width: 155)
                }
                Setting("Karışık sırada oynat") { Toggle("Karışık", isOn: $app.prefs.shuffle) }
                Setting(
                    "Yalnızca favorileri oynat",
                    app.prefs.favorites.isEmpty ? "Otomatik geçiş için önce favorilere video ekle." : nil
                ) {
                    Toggle("Favoriler", isOn: $app.prefs.favoritesOnly)
                }
            }
        }
    }
}

struct LockControls: View {
    @EnvironmentObject var app: Studio
    @Local private var linking = false
    @Local private var adding = false
    @Local private var deleting: Entry?
    var body: some View {
        let movie = app.lockMovie
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 21) {
                ZStack {
                    Poster(movie: movie)
                    if app.visible {
                        Film(movie: movie, playing: !app.sleeping, options: Preferences()) { app.message = $0 }
                    }
                    VStack(spacing: 0) {
                        Image(systemName: "lock.fill").font(.system(size: 12))
                        Text(Date(), style: .time).font(.system(size: 32, weight: .bold, design: .rounded))
                        Spacer()
                    }.shadow(radius: 5).padding(.top, 16)
                }.frame(width: 248, height: 145).clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 10) {
                    Text("SEÇİLEN VİDEO").tracking(1.3).font(.system(size: 10, weight: .bold)).foregroundStyle(
                        Color.ice)
                    Picker("Video", selection: Binding(get: { movie.id }, set: {
                        if app.prefs.pinnedLockID != nil { app.prefs.pinnedLockID = $0 }
                        else { app.prefs.selected = $0 }
                    })) {
                        ForEach(app.movies) { Text($0.title).tag($0.id) }
                    }.labelsHidden().frame(maxWidth: 285, alignment: .leading)
                    Text(movie.detail).font(.system(size: 12)).foregroundStyle(Color.soft)
                    Text("Saat ve yerleşim örnektir.").foregroundStyle(Color.soft).font(.system(size: 12))
                }
            }.padding(.bottom, 5)
            if Catalog.supported {
                Panel("Kilit ekranı videosu") {
                    Setting("Seçtiğim videoyu takip et", "Kapattığında yukarıdan kilit ekranı için ayrı bir video seçebilirsin.") {
                        Toggle("Videoyu takip et", isOn: Binding(
                            get: { app.prefs.pinnedLockID == nil },
                            set: { app.prefs.pinnedLockID = $0 ? nil : movie.id }))
                    }
                    Text("Bir kez Sistem Ayarları → Duvar Kâğıdı → Ekran Koruyucu → Özel içinden “Perde • Seçili video”yu seç. Sonraki seçimler ekran koruyucu yeniden başladığında geçerli olur.")
                        .fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.soft)
                    HStack {
                        if !app.linkedInstalled {
                            Button("Perde’yi kataloğa ekle") { linking = true }
                                .buttonStyle(PerdeButton(primary: true))
                        }
                        Button("Sistem Ayarları’nı aç", action: app.openSystem).buttonStyle(PerdeButton())
                        if !app.lockStatus.isEmpty {
                            Text(app.lockStatus).font(.caption).foregroundStyle(Color.ice)
                        }
                    }
                }
                Panel("Tek bir videoyu ayrıca ekle") {
                    Text(
                        "Önce videoyu ekle. Ardından Sistem Ayarları → Duvar Kâğıdı → Perde bölümünde videoyu seç. Ekran koruyucuyu Otomatik yap."
                    ).fixedSize(horizontal: false, vertical: true).lineSpacing(3)
                    HStack {
                        Button {
                            adding = true
                        } label: {
                            Label(
                                app.entries.contains(where: { $0.source == movie.id })
                                    ? "Kataloğu yenile" : "Kataloğa ekle", systemImage: "plus.circle")
                        }.buttonStyle(PerdeButton(primary: true))
                        Button(action: app.openSystem) {
                            Label("Duvar Kâğıdı’nı aç", systemImage: "arrow.up.right.square")
                        }.buttonStyle(PerdeButton())
                    }
                    Text(
                        "Bu deneysel özellik macOS’in kişisel kataloğunu kullanır. Sistem, kilit animasyonunu ve alttaki masaüstü resmini birlikte seçer. Perde açıkken masaüstünde farklı bir video oynatabilirsin."
                    )
                    .foregroundStyle(Color.soft).font(.system(size: 12)).lineSpacing(2).fixedSize(
                        horizontal: false, vertical: true)
                    if !app.entries.isEmpty {
                        Divider()
                        ForEach(app.entries) { entry in
                            HStack {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.ice)
                                Text(entry.name).lineLimit(1)
                                Spacer()
                                Button("Kaldır…") { deleting = entry }.buttonStyle(.plain).foregroundStyle(
                                    Color.soft)
                            }
                        }
                        Text(
                            "Liste görünmüyorsa Sistem Ayarları’nı kapatıp kataloğu yenile. Gerekirse oturumu yeniden aç."
                        ).font(.caption).foregroundStyle(Color.soft)
                    }
                }
            }
            Panel("Ekran koruyucu olarak dışa aktar") {
                Text(
                    "Videoyu içeren bir Perde.saver dosyası oluştur. Dosyaya çift tıklayıp yükle ve Sistem Ayarları’nda ekran koruyucu olarak seç. Video, ekran koruyucu çalışırken oynar."
                )
                .fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.soft).lineSpacing(2)
                Button {
                    app.export(movie)
                } label: {
                    Label("Perde.saver oluştur…", systemImage: "square.and.arrow.up")
                }.buttonStyle(PerdeButton())
            }
            Text(
                "Parola ekranını ve kilit süresini macOS yönetir. Bu seçenekler Mac açılışındaki ilk giriş ekranını değiştirmez."
            ).foregroundStyle(Color.soft).font(.caption).fixedSize(horizontal: false, vertical: true)
        }.disabled(app.busy != nil)
            .alert("Seçili video kataloğa eklensin mi?", isPresented: $linking) {
                Button("Vazgeç", role: .cancel) {}
                Button("Ekle ve yenile") { app.syncLockVideo(install: true) }
            } message: {
                Text("Perde kişisel kataloğu etkinleştirip duvar kâğıdı hizmetini bir kez yeniler. Sonraki seçimlerde yalnızca video ve önizleme dosyalarını değiştirir.")
            }
            .alert("“\(movie.title)” kataloğa eklensin mi?", isPresented: $adding) {
                Button("Vazgeç", role: .cancel) {}
                Button("Ekle ve yenile") { app.prepare(movie) }
            } message: {
                Text(
                    "Perde sessiz bir video kopyası oluşturacak, kişisel katalog tercihini Perde’nin kopyasına yönlendirecek ve duvar kâğıdı hizmetini yenileyecek. Görüntü kısa süre değişebilir. Son kaydı kaldırdığında katalog tercihi geri alınır. macOS güncellemeleri bu özelliği etkileyebilir."
                )
            }
            .alert(
                "Katalogdan kaldırılsın mı?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                presenting: deleting
            ) { item in
                Button("Vazgeç", role: .cancel) {}
                Button("Kaldır", role: .destructive) { app.uninstall(item) }
            } message: { item in
                Text(
                    "Önce Sistem Ayarları’nda başka bir duvar kâğıdı seç. “\(item.name)” kopyası katalogdan silinecek ve duvar kâğıdı hizmeti yenilenecek."
                )
            }
    }
}

struct SetupControls: View {
    @EnvironmentObject var app: Studio
    var body: some View {
        VStack(spacing: 17) {
            UpdatePanel(updates: app.updates, busy: app.busy != nil)
            Panel("Güç yönetimi") {
                Setting("Pille çalışırken duraklat") { Toggle("Pil", isOn: $app.prefs.pauseBattery) }
                Setting("Düşük güç modunda duraklat") { Toggle("Düşük güç", isOn: $app.prefs.lowPower) }
                Setting("Masaüstü görünmüyorsa duraklat", "Her ekranın görünürlüğü ayrı değerlendirilir.") {
                    Toggle("Görünürlük", isOn: $app.prefs.pauseHidden)
                }
                Text("Ekran uyuduğunda ve oturum kilitlendiğinde masaüstü videosu otomatik olarak duraklar.")
                    .font(.caption).foregroundStyle(Color.soft)
            }
            Panel("Başlangıç ve kitaplık") {
                Setting(
                    "Oturum açıldığında Perde’yi başlat", "Mac’inde son kullandığın masaüstü ayarlarıyla açılır."
                ) {
                    Toggle("Otomatik aç", isOn: Binding(get: { app.launch }, set: app.login))
                }
                Setting("Yerel videolar", "İçe aktarılan dosyalar bu Mac’te saklanır.") {
                    Button("Klasörü aç") {
                        do {
                            try Storage.ensure(Storage.media)
                            NSWorkspace.shared.open(Storage.media)
                        } catch { app.message = error.localizedDescription }
                    }.buttonStyle(PerdeButton())
                }
            }
            Panel("Kısayollar") {
                Setting("Video ekle") { Text("⌘ O").foregroundStyle(Color.soft) }
                Setting("Masaüstünü duraklat veya sürdür") { Text("⌘ P").foregroundStyle(Color.soft) }
                Setting("Sonraki video") { Text("⌘ →").foregroundStyle(Color.soft) }
                Text(
                    "Üst menü çubuğundaki gün batımı simgesine tıklayarak hızlı ayarları aç. Perde’den çıkmak için panelin güç düğmesini veya ⌘ Q kısayolunu kullan."
                ).foregroundStyle(Color.soft).font(.caption)
            }
        }
    }
}
