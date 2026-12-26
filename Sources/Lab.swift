import SwiftUI

extension Page {
  var displayName: String {
    switch self {
    case .discover: return tr(rawValue, "Discover")
    case .lab: return tr(rawValue, "Studio")
    case .setup: return tr(rawValue, "Settings")
    case .desktop: return tr(rawValue, "Desktop")
    case .lock: return tr(rawValue, "Lock screen")
    default: return tr(rawValue, "Library")
    }
  }
}

struct Lab: View {
  @EnvironmentObject var app: Studio
  @Local var tab = 0
  @Local var name = ""
  @Local var list = ""
  @Local var draft = Look()
  var movie: Movie { app.selected }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Picker("", selection: $tab) {
        Text(tr("Görünüm", "Appearance")).tag(0)
        Text(tr("Listeler", "Playlists")).tag(1)
        Text(tr("Kurallar", "Rules")).tag(2)
        Text(tr("Performans", "Performance")).tag(3)
        Text(tr("Araçlar", "Tools")).tag(4)
      }.pickerStyle(.segmented).labelsHidden()
      switch tab {
      case 1: lists
      case 2: rules
      case 3: performance
      case 4: tools
      default: appearance
      }
    }.onChange(of: movie.id, initial: true) { _, _ in
      draft = app.prefs.plus.looks[movie.id] ?? Look()
    }
  }
  var appearance: some View {
    Group {
      Panel(movie.title) {
        HStack(spacing: 24) {
          VStack {
            Film(
              movie: movie, playing: app.previewing, options: app.prefs, error: { app.message = $0 }
            )
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
              Atmosphere(style: app.prefs.plus.decor, playing: app.previewing)
                .frame(width: 1180, height: 664).scaleEffect(0.25).frame(width: 295, height: 166)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            Picker("", selection: $app.prefs.selected) {
              ForEach(app.movies) { Text($0.title).tag($0.id) }
            }.labelsHidden()
          }.frame(width: 295)
          VStack {
            slider(tr("Doygunluk", "Saturation"), $draft.saturation, 0...2)
            slider(tr("Bulanıklık", "Blur"), $draft.blur, 0...30)
            slider(tr("Başlangıç", "Start"), $draft.start, 0...max(0.01, movie.length - 0.1))
            slider(
              tr("Bitiş", "End"),
              Binding(get: { draft.end == 0 ? movie.length : draft.end }, set: { draft.end = $0 }),
              0...movie.length)
            HStack {
              Button(tr("Sıfırla", "Reset")) {
                draft = Look()
                app.prefs.plus.looks[movie.id] = nil
              }
              Spacer()
              Button(tr("Döngü ve filtreleri kaydet", "Save loop and filters")) {
                app.prefs.plus.looks[movie.id] = draft
                app.toast(tr("Kaydedildi", "Saved"))
              }.buttonStyle(PerdeButton(primary: true)).disabled(
                draft.end > 0 && draft.end <= draft.start + 0.08)
            }
          }
        }
        Setting(tr("Karartma", "Dim")) {
          Slider(value: $app.prefs.dim, in: 0...0.85).frame(width: 250)
        }
        Setting(
          tr("Tasarımı paylaş", "Share design"),
          tr(
            "MOV dosyası kaydedilen kırpmayı, filtreleri ve videonun kendi sesini içerir. Canlı katmanlar dahil edilmez.",
            "The MOV includes saved trim, filters and original audio. Live layers are excluded.")
        ) {
          Button(tr("Dışa aktar…", "Export…"), action: app.shareDesign).buttonStyle(PerdeButton())
        }
      }
      Panel(tr("Canlı katmanlar", "Live layers")) {
        Setting(tr("Atmosfer", "Atmosphere")) {
          Picker("", selection: $app.prefs.plus.decor.particles) {
            ForEach(
              Array(
                [
                  tr("Yok", "None"), tr("Yağmur", "Rain"), tr("Kar", "Snow"), tr("Sis", "Fog"),
                  tr("Yıldız", "Stars"),
                ].enumerated()), id: \.offset
            ) { n, label in Text(label).tag(n) }
          }.pickerStyle(.segmented).frame(width: 350)
        }
        Setting(tr("Saat ve tarih", "Clock and date")) {
          Toggle("", isOn: $app.prefs.plus.decor.clock)
        }
        Setting(tr("Fareyle derinlik", "Mouse parallax")) {
          Toggle("", isOn: $app.prefs.plus.decor.parallax)
        }
        Setting(
          tr("Müzikle hareket", "Music pulse"),
          app.musicTitle.isEmpty
            ? tr(
              "Bu oturumda çalınacak yerel ses dosyasını seç.",
              "Choose a local audio file to play this session.") : app.musicTitle
        ) {
          Button(tr("Ses seç…", "Choose audio…"), action: app.chooseMusic)
          Toggle("", isOn: $app.prefs.plus.decor.pulse).disabled(app.engine.music == nil)
        }
      }
    }
  }
  func slider(_ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View
  {
    HStack {
      Text(label).frame(width: 92, alignment: .leading)
      Slider(value: value, in: range)
      Text(String(format: "%.2f", value.wrappedValue)).monospacedDigit().frame(minWidth: 54)
    }
  }
  func link(_ values: Binding<[String: String]>, _ key: String) -> Binding<String> {
    Binding(
      get: { values.wrappedValue[key] ?? "" },
      set: { values.wrappedValue[key] = $0.isEmpty ? nil : $0 })
  }
  func assignment(_ title: String, _ binding: Binding<String>) -> some View {
    Setting(title) {
      Picker("", selection: binding) {
        Text(tr("Varsayılan", "Default")).tag("")
        ForEach(app.movies) { Text($0.title).tag($0.id) }
      }.frame(width: 255)
    }
  }
  var collections: [String] { app.prefs.plus.collections.keys.sorted() }
  var lists: some View {
    Group {
      Panel(tr("Koleksiyonlar", "Collections")) {
        HStack {
          TextField(tr("Liste adı", "List name"), text: $name)
          Button(tr("Oluştur", "Create")) {
            list = name.trimmingCharacters(in: .whitespacesAndNewlines)
            app.prefs.plus.collections[list] = []
            name = ""
          }.disabled(
            name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
              || collections.contains(name.trimmingCharacters(in: .whitespacesAndNewlines)))
          Picker("", selection: $list) {
            Text(tr("Liste seç", "Select list")).tag("")
            ForEach(collections, id: \.self) { Text($0).tag($0) }
          }.labelsHidden().frame(width: 220)
        }
        if collections.contains(list) {
          ForEach(app.movies) { item in
            let order = app.prefs.plus.collections[list]?.firstIndex(of: item.id)
            Button {
              var ids = app.prefs.plus.collections[list] ?? []
              if let order { ids.remove(at: order) } else { ids.append(item.id) }
              app.prefs.plus.collections[list] = ids
            } label: {
              Label(
                (order.map { "\($0+1)   " } ?? "") + item.title,
                systemImage: order == nil ? "circle" : "checkmark.circle.fill")
            }.buttonStyle(.plain).foregroundStyle(order == nil ? Color.soft : Color.ice)
          }
          Button(tr("Listeyi sil", "Delete playlist")) {
            var copy = app.prefs
            copy.plus.collections[list] = nil
            copy.plus.days = copy.plus.days.filter { $0.value != list }
            list = ""
            app.prefs = copy
          }
        }
      }
      Panel(tr("Haftalık program", "Weekly schedule")) {
        Text(
          tr(
            "Seçtiğin sırada oynatılır. Otomatik geçiş süresini Masaüstü’nden ayarla.",
            "Plays in selection order. Set the rotation interval in Desktop.")
        ).foregroundStyle(Color.soft)
        ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
          Setting(weekday(day)) {
            Picker("", selection: link($app.prefs.plus.days, String(day))) {
              Text(tr("Varsayılan", "Default")).tag("")
              ForEach(collections, id: \.self) { Text($0).tag($0) }
            }.frame(width: 240)
          }
        }
      }
    }
  }
  func weekday(_ index: Int) -> String {
    var calendar = Calendar.current
    calendar.locale = Locale(identifier: app.prefs.plus.language)
    return calendar.weekdaySymbols[index - 1]
  }
  var rules: some View {
    Group {
      Panel(tr("Ekrana özel video", "Per-display video")) {
        Text(
          tr(
            "Masaüstü’nde tüm ekranları seç. Buradaki seçimler ana videoyu geçersiz kılar.",
            "Choose all displays in Desktop. Assignments override the primary video.")
        ).foregroundStyle(Color.soft)
        ForEach(app.screens, id: \.code) { display in
          assignment(display.localizedName, link($app.prefs.plus.monitors, display.code))
        }
      }
      Panel(tr("Otomatik seçim", "Automatic selection")) {
        Text(
          tr(
            "Öncelik sırası hava, gün ışığı, sistem görünümü ve günlük listedir. Oynatma açıkken koşul değiştiğinde uygulanır.",
            "Weather takes priority over daylight, appearance and daily lists. Applied on changes during playback."
          )
        ).foregroundStyle(Color.soft)
        assignment(tr("Açık mod", "Light mode"), link($app.prefs.plus.rules, "light"))
        assignment(tr("Koyu mod", "Dark mode"), link($app.prefs.plus.rules, "dark"))
        Setting(
          tr("Hava ve gün ışığı", "Weather and daylight"),
          tr(
            "Açıldığında koordinatlar 30 dakikada bir Open-Meteo’ya gönderilir.",
            "When enabled, coordinates are sent to Open-Meteo every 30 minutes.")
        ) {
          Toggle("", isOn: $app.prefs.plus.forecast)
        }
        HStack {
          Text(tr("Enlem", "Latitude"))
          TextField("", value: $app.prefs.plus.latitude, format: .number).frame(width: 95)
          Text(tr("Boylam", "Longitude"))
          TextField("", value: $app.prefs.plus.longitude, format: .number).frame(width: 95)
          Spacer()
          Text(app.weatherStatus).font(.caption)
          Link("Open-Meteo ↗", destination: URL(string: "https://open-meteo.com/")!)
        }
        if app.prefs.plus.forecast {
          assignment(tr("Gündüz", "Day"), link($app.prefs.plus.rules, "day"))
          assignment(tr("Gece", "Night"), link($app.prefs.plus.rules, "night"))
          assignment(tr("Açık hava", "Clear"), link($app.prefs.plus.rules, "clear"))
          assignment(tr("Bulut", "Clouds"), link($app.prefs.plus.rules, "cloud"))
          assignment(tr("Yağış", "Rain"), link($app.prefs.plus.rules, "rain"))
          assignment(tr("Kar", "Snow"), link($app.prefs.plus.rules, "snow"))
        }
      }
    }
  }
  var performance: some View {
    Group {
      Metrics().environmentObject(app)
      Panel(tr("Oynatıcı", "Playback")) {
        Setting(tr("Kare hızı", "Frame rate")) {
          Picker("", selection: $app.prefs.plus.fps) {
            Text(tr("Kaynak", "Source")).tag(0)
            ForEach([15, 24, 30, 60], id: \.self) { Text("\($0) FPS").tag($0) }
          }.pickerStyle(.segmented).frame(width: 400)
        }
        Setting(
          tr("Pilde tasarruf", "Battery saver"),
          tr(
            "Pilde 15 FPS kullanır ve hareketli katmanları kapatır.",
            "Uses 15 FPS and suspends motion layers on battery.")
        ) { Toggle("", isOn: $app.prefs.plus.economy) }
        Setting(
          tr("Öndeki oyunlarda duraklat", "Pause for games"),
          tr(
            "macOS oyun kategorisini bildiren uygulamalar.",
            "For apps declaring a macOS game category.")
        ) { Toggle("", isOn: $app.prefs.plus.games) }
        Setting(tr("Gizli ekranda duraklat", "Pause hidden displays")) {
          Toggle("", isOn: $app.prefs.pauseHidden)
        }
        Setting(
          tr("İçe aktarırken HEVC’ye dönüştür", "Convert imports to HEVC"),
          tr(
            "Kaynak dosya korunur. Dönüştürme zaman alabilir.",
            "Keeps the original. Conversion may take time.")
        ) { Toggle("", isOn: $app.prefs.plus.optimize) }
      }
    }
  }
  var tools: some View {
    Group {
      Panel(tr("Otomasyon", "Automation")) {
        Setting(
          tr("Sistem genelinde kısayollar", "Global shortcuts"),
          tr(
            "⌥⌘P oynat veya duraklat   ·   ⌥⌘← önceki   ·   ⌥⌘→ sonraki",
            "⌥⌘P play or pause   ·   ⌥⌘← previous   ·   ⌥⌘→ next")
        ) { Toggle("", isOn: $app.prefs.plus.shortcuts) }
        Text(
          tr(
            "Kestirmeler’de URL’leri Aç eylemine bir adres ekle.",
            "Add one address to the Open URLs action in Shortcuts."))
        Text(
          "perde://play    perde://pause    perde://toggle    perde://next    perde://previous    perde://stop"
        ).font(.system(.caption, design: .monospaced)).textSelection(.enabled).foregroundStyle(
          Color.ice)
      }
      Panel(tr("Ayar yedeği", "Settings backup")) {
        Text(
          tr(
            "Video dosyalarını içermez. Geri yükleme bu kitaplıktaki videolarla eşleşir.",
            "Excludes media. Restore matches videos in this library."))
        HStack {
          Button(tr("Yedekle…", "Back up…")) { app.backup(false) }
          Button(tr("Geri yükle…", "Restore…")) { app.backup(true) }
        }.buttonStyle(PerdeButton())
      }
      Panel(tr("Sürüm geçmişi", "Version history")) {
        Text(
          tr(
            "2.0   Keşfet, Stüdyo, otomasyon ve İngilizce arayüz",
            "2.0   Discover, Studio, automation and English UI"))
        Text(tr("1.4   Kilit ekranı için seçimi takip etme", "1.4   Lock screen follows selection"))
        Text(
          tr(
            "1.3   Geçiş görüntüsü ve güç yönetimi", "1.3   Transition frames and energy management"
          ))
        Text(tr("1.2   Uygulama içi güncellemeler", "1.2   In-app updates"))
        Text(tr("1.1   Menü çubuğu kontrolleri", "1.1   Menu bar controls"))
      }
    }
  }
}
struct Metrics: View {
  @EnvironmentObject var app: Studio
  @Local var cpu = 0.0
  @Local var memory = 0
  var body: some View {
    Panel(tr("Perde kaynak kullanımı", "Perde resource usage")) {
      HStack(spacing: 32) {
        Text(String(format: "CPU   %.1f%%", cpu))
        Text("RAM   \(memory) MB")
        Text(
          tr("Enerji tahmini   ", "Estimated load   ")
            + (cpu > 35
              ? tr("Yüksek", "High") : cpu > 8 ? tr("Orta", "Medium") : tr("Düşük", "Low")))
      }.font(.title3.monospacedDigit()).foregroundStyle(Color.ice)
      Text(
        tr(
          "Enerji göstergesi CPU yüküne dayanır, GPU tüketimini ölçmez.",
          "Estimated from CPU activity. GPU usage is excluded.")
      ).font(.caption)
    }.task(id: app.visible) {
      guard app.visible else { return }
      var time = ProcessInfo.processInfo.systemUptime
      var previous = clock()
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(2))
        let now = ProcessInfo.processInfo.systemUptime
        let value = clock()
        cpu = Double(value - previous) / Double(CLOCKS_PER_SEC) / max(0.01, now - time) * 100
        previous = value
        time = now
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / 4)
        let status = withUnsafeMutablePointer(to: &info) { ptr in
          ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
          }
        }
        if status == KERN_SUCCESS { memory = Int(info.resident_size / 1_048_576) }
      }
    }
  }
}
