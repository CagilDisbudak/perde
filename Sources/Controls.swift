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
                    Text(app.active == nil ? tr("Önizleme","Preview") : app.pauseReason ?? tr("Masaüstünde oynatılıyor","Playing on desktop"))
                        .foregroundStyle(Color.soft)
                    HStack {
                        Button(action: app.pause) {
                            Label(
                                app.active == nil ? tr("Uygula","Apply") : app.prefs.paused ? tr("Sürdür","Resume") : tr("Duraklat","Pause"),
                                systemImage: app.active == nil || app.prefs.paused ? "play.fill" : "pause.fill")
                        }.buttonStyle(PerdeButton(primary: true))
                        if app.active != nil {
                            Button(tr("Sonraki","Next"), action: app.next).buttonStyle(PerdeButton())
                            Button(tr("Kapat","Close"), action: app.stop).buttonStyle(PerdeButton()).help(
                                tr("Masaüstünde oynatmayı kapat","Stop desktop playback"))
                        }
                    }
                }
            }.padding(.bottom, 5)
            Panel(tr("Görüntü ve ses","Video and audio")) {
                Setting(tr("Ekran","Display")) {
                    Picker(tr("Ekran","Display"), selection: $app.prefs.screen) {
                        Text(tr("Tüm ekranlar","All displays")).tag("all")
                        ForEach(app.screens, id: \.code) { screen in Text(screen.localizedName).tag(screen.code) }
                        if app.prefs.screen != "all"
                            && !app.screens.contains(where: { $0.code == app.prefs.screen })
                        {
                            Text(tr("Bağlı olmayan ekran","Disconnected display")).tag(app.prefs.screen)
                        }
                    }.frame(width: 245)
                }
                Setting(tr("Yerleşim","Layout")) {
                    Picker(tr("Yerleşim","Layout"), selection: $app.prefs.scale) {
                        ForEach(Scale.allCases, id: \.self) { Text(tr($0.rawValue, $0 == .fit ? "Fit" : $0 == .fill ? "Fill" : "Stretch")).tag($0) }
                    }.pickerStyle(.segmented).frame(width: 245)
                }
                Setting(tr("Tam ekran geçişi","Full-screen transitions"), tr("Geçişlerde videodan bir kare kullan. Masaüstü videosunu kapatınca önceki resim geri gelir.","Use a frame from the video during transitions. Stopping playback restores your wallpaper.")) {
                    Toggle(tr("Geçiş karesi","Transition frame"), isOn: $app.prefs.usesTransitionFrame)
                }
                Setting(tr("Oynatma hızı","Playback speed")) {
                    Picker(tr("Oynatma hızı","Playback speed"), selection: $app.prefs.rate) {
                        ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                            Text(String(format: "%g×", rate)).tag(rate)
                        }
                    }.frame(width: 130)
                }
                Setting(tr("Karartma","Dim")) {
                    Slider(value: $app.prefs.dim, in: 0...0.85, step: 0.05).frame(width: 190)
                    Text("%\(Int((app.prefs.dim*100).rounded()))").monospacedDigit().frame(
                        width: 40, alignment: .trailing)
                }
                Setting(tr("Ses düzeyi","Volume"), m.hasAudio ? tr("Önizleme her zaman sessizdir.","Previews are muted.") : tr("Bu videoda ses kanalı yok.","No audio track."))
                {
                    Slider(value: $app.prefs.volume, in: 0...1, step: 0.01).frame(width: 190).disabled(
                        !m.hasAudio)
                    Text("%\(Int((app.prefs.volume*100).rounded()))").monospacedDigit().frame(
                        width: 40, alignment: .trailing)
                }
            }
            Panel(tr("Otomatik geçiş","Rotation")) {
                Setting(tr("Video değiştirme sıklığı","Switch video every")) {
                    Picker("Sıklık", selection: $app.prefs.rotate) {
                        Text(tr("Kapalı","Off")).tag(0)
                        ForEach([1, 5, 15, 30, 60, 120], id: \.self) { Text(tr("\($0) dakika","\($0) min")).tag($0) }
                    }.frame(width: 155)
                }
                Setting(tr("Karışık sırada oynat","Shuffle playback")) { Toggle("Karışık", isOn: $app.prefs.shuffle) }
                Setting(
                    tr("Yalnızca favorileri oynat","Favorites only"),
                    app.prefs.favorites.isEmpty ? tr("Otomatik geçiş için önce favorilere video ekle.","Add favorites to use rotation.") : nil
                ) {
                    Toggle(tr("Favoriler","Favorites"), isOn: $app.prefs.favoritesOnly)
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
                    Text(tr("SEÇİLEN VİDEO","SELECTED VIDEO")).tracking(1.3).font(.system(size: 10, weight: .bold)).foregroundStyle(
                        Color.ice)
                    Picker("Video", selection: Binding(get: { movie.id }, set: {
                        if app.prefs.pinnedLockID != nil { app.prefs.pinnedLockID = $0 }
                        else { app.prefs.selected = $0 }
                    })) {
                        ForEach(app.movies) { Text($0.title).tag($0.id) }
                    }.labelsHidden().frame(maxWidth: 285, alignment: .leading)
                    Text(movie.detail).font(.system(size: 12)).foregroundStyle(Color.soft)
                    Text(tr("Saat ve yerleşim örnektir.","Clock and layout are illustrative.")).foregroundStyle(Color.soft).font(.system(size: 12))
                }
            }.padding(.bottom, 5)
            if Catalog.supported {
                Panel(tr("Kilit ekranı videosu","Lock screen video")) {
                    Setting(tr("Seçtiğim videoyu takip et","Follow selection"), tr("Kapattığında yukarıdan kilit ekranı için ayrı bir video seçebilirsin.","Turn off to pick a separate video above.")) {
                        Toggle("Videoyu takip et", isOn: Binding(
                            get: { app.prefs.pinnedLockID == nil },
                            set: { app.prefs.pinnedLockID = $0 ? nil : movie.id }))
                    }
                    Text(tr("Bir kez Sistem Ayarları → Duvar Kâğıdı → Ekran Koruyucu → Özel içinden “Perde • Seçili video”yu seç. Sonraki seçimler ekran koruyucu yeniden başladığında geçerli olur.","Choose “Perde • Seçili video” once in System Settings → Wallpaper → Screen Saver → Custom. Changes take effect when the saver restarts."))
                        .fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.soft)
                    HStack {
                        if !app.linkedInstalled {
                            Button(tr("Perde’yi kataloğa ekle","Add Perde to catalog")) { linking = true }
                                .buttonStyle(PerdeButton(primary: true))
                        }
                        Button(tr("Sistem Ayarları’nı aç","Open System Settings"), action: app.openSystem).buttonStyle(PerdeButton())
                        if !app.lockStatus.isEmpty {
                            Text(app.lockStatus).font(.caption).foregroundStyle(Color.ice)
                        }
                    }
                }
                Panel(tr("Tek bir videoyu ayrıca ekle","Add a standalone video")) {
                    Text(
                        tr("Önce videoyu ekle. Ardından Sistem Ayarları → Duvar Kâğıdı → Perde bölümünde videoyu seç. Ekran koruyucuyu Otomatik yap.","Add the video, select it in System Settings → Wallpaper → Perde and set the screen saver to Automatic.")
                    ).fixedSize(horizontal: false, vertical: true).lineSpacing(3)
                    HStack {
                        Button {
                            adding = true
                        } label: {
                            Label(
                                app.entries.contains(where: { $0.source == movie.id })
                                    ? tr("Kataloğu yenile","Refresh catalog") : tr("Kataloğa ekle","Add to catalog"), systemImage: "plus.circle")
                        }.buttonStyle(PerdeButton(primary: true))
                        Button(action: app.openSystem) {
                            Label(tr("Duvar Kâğıdı’nı aç","Open Wallpaper"), systemImage: "arrow.up.right.square")
                        }.buttonStyle(PerdeButton())
                    }
                    Text(
                        tr("Bu deneysel özellik macOS’in kişisel kataloğunu kullanır. Sistem, kilit animasyonunu ve alttaki masaüstü resmini birlikte seçer. Perde açıkken masaüstünde farklı bir video oynatabilirsin.","This experimental feature uses the personal macOS catalog. The system pairs the lock animation and desktop image. Perde can play a separate desktop video.")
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
                                Button(tr("Kaldır…","Remove…")) { deleting = entry }.buttonStyle(.plain).foregroundStyle(
                                    Color.soft)
                            }
                        }
                        Text(
                            tr("Liste görünmüyorsa Sistem Ayarları’nı kapatıp kataloğu yenile. Gerekirse oturumu yeniden aç.","If missing, close System Settings and refresh. Sign out and back in if needed.")
                        ).font(.caption).foregroundStyle(Color.soft)
                    }
                }
            }
            Panel(tr("Ekran koruyucu olarak dışa aktar","Export a screen saver")) {
                Text(
                    tr("Videoyu içeren bir Perde.saver dosyası oluştur. Dosyaya çift tıklayıp yükle ve Sistem Ayarları’nda ekran koruyucu olarak seç. Video, ekran koruyucu çalışırken oynar.","Create a Perde.saver containing the video. Double-click to install, then select it in System Settings. Playback runs while the saver is active.")
                )
                .fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.soft).lineSpacing(2)
                Button {
                    app.export(movie)
                } label: {
                    Label(tr("Perde.saver oluştur…","Create Perde.saver…"), systemImage: "square.and.arrow.up")
                }.buttonStyle(PerdeButton())
            }
            Text(
                tr("Parola ekranını ve kilit süresini macOS yönetir. Bu seçenekler Mac açılışındaki ilk giriş ekranını değiştirmez.","macOS manages password prompts and lock duration. The initial login screen stays unchanged.")
            ).foregroundStyle(Color.soft).font(.caption).fixedSize(horizontal: false, vertical: true)
        }.disabled(app.busy != nil)
            .alert(tr("Seçili video kataloğa eklensin mi?","Add the selected video to the catalog?"), isPresented: $linking) {
                Button(tr("Vazgeç","Cancel"), role: .cancel) {}
                Button(tr("Ekle ve yenile","Add and refresh")) { app.syncLockVideo(install: true) }
            } message: {
                Text(tr("Perde kişisel kataloğu etkinleştirip duvar kâğıdı hizmetini bir kez yeniler. Sonraki seçimlerde yalnızca video ve önizleme dosyalarını değiştirir.","Perde enables the personal catalog and refreshes the wallpaper service once. Later selections replace only media and thumbnails."))
            }
            .alert(tr("“\(movie.title)” kataloğa eklensin mi?","Add “\(movie.title)” to the catalog?"), isPresented: $adding) {
                Button(tr("Vazgeç","Cancel"), role: .cancel) {}
                Button(tr("Ekle ve yenile","Add and refresh")) { app.prepare(movie) }
            } message: {
                Text(
                    tr("Perde sessiz bir video kopyası oluşturacak, kişisel katalog tercihini Perde’nin kopyasına yönlendirecek ve duvar kâğıdı hizmetini yenileyecek. Görüntü kısa süre değişebilir. Son kaydı kaldırdığında katalog tercihi geri alınır. macOS güncellemeleri bu özelliği etkileyebilir.","Perde creates a muted copy, redirects the personal catalog and refreshes the wallpaper service. The image may change briefly. Removing the last entry restores the catalog preference. macOS updates may affect this feature.")
                )
            }
            .alert(
                tr("Katalogdan kaldırılsın mı?","Remove from catalog?"),
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                presenting: deleting
            ) { item in
                Button(tr("Vazgeç","Cancel"), role: .cancel) {}
                Button(tr("Kaldır","Remove"), role: .destructive) { app.uninstall(item) }
            } message: { item in
                Text(
                    tr("Önce Sistem Ayarları’nda başka bir duvar kâğıdı seç. “\(item.name)” kopyası katalogdan silinecek ve duvar kâğıdı hizmeti yenilenecek.","Choose another wallpaper first. The catalog copy of “\(item.name)” will be removed and the wallpaper service refreshed.")
                )
            }
    }
}

struct SetupControls: View {
    @EnvironmentObject var app: Studio
    var body: some View {
        VStack(spacing: 17) {
            Panel("Dil / Language") {
                Picker("Dil / Language",selection:$app.prefs.plus.language) {
                    Text("Türkçe").tag("tr")
                    Text("English").tag("en")
                }.labelsHidden().pickerStyle(.segmented).frame(width:250)
            }
            UpdatePanel(updates: app.updates, busy: app.busy != nil)
            Panel(tr("Güç yönetimi","Power management")) {
                Setting(tr("Pille çalışırken duraklat","Pause on battery")) { Toggle("Pil", isOn: $app.prefs.pauseBattery) }
                Setting(tr("Düşük güç modunda duraklat","Pause in Low Power Mode")) { Toggle("Düşük güç", isOn: $app.prefs.lowPower) }
                Setting(tr("Masaüstü görünmüyorsa duraklat","Pause while covered"), tr("Her ekranın görünürlüğü ayrı değerlendirilir.","Visibility is tracked per display.")) {
                    Toggle("Görünürlük", isOn: $app.prefs.pauseHidden)
                }
                Text(tr("Ekran uyuduğunda ve oturum kilitlendiğinde masaüstü videosu otomatik olarak duraklar.","Desktop playback pauses on sleep and lock."))
                    .font(.caption).foregroundStyle(Color.soft)
            }
            Panel(tr("Başlangıç ve kitaplık","Startup and library")) {
                Setting(
                    tr("Oturum açıldığında Perde’yi başlat","Launch Perde at login"), tr("Mac’inde son kullandığın masaüstü ayarlarıyla açılır.","Restores your last desktop settings.")
                ) {
                    Toggle("Otomatik aç", isOn: Binding(get: { app.launch }, set: app.login))
                }
                Setting(tr("Yerel videolar","Local videos"), tr("İçe aktarılan dosyalar bu Mac’te saklanır.","Imports stay on this Mac.")) {
                    Button(tr("Klasörü aç","Open folder")) {
                        do {
                            try Storage.ensure(Storage.media)
                            NSWorkspace.shared.open(Storage.media)
                        } catch { app.message = error.localizedDescription }
                    }.buttonStyle(PerdeButton())
                }
            }
            Panel(tr("Kısayollar","Shortcuts")) {
                Setting(tr("Video ekle","Add video")) { Text("⌘ O").foregroundStyle(Color.soft) }
                Setting(tr("Masaüstünü duraklat veya sürdür","Pause or resume")) { Text("⌘ P").foregroundStyle(Color.soft) }
                Setting(tr("Sonraki video","Next video")) { Text("⌘ →").foregroundStyle(Color.soft) }
                Text(
                    tr("Üst menü çubuğundaki gün batımı simgesine tıklayarak hızlı ayarları aç. Perde’den çıkmak için panelin güç düğmesini veya ⌘ Q kısayolunu kullan.","Click the sunset in the menu bar for quick settings. Click the power icon or press ⌘ Q to quit.")
                ).foregroundStyle(Color.soft).font(.caption)
            }
        }
    }
}
