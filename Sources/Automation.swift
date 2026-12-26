import Carbon.HIToolbox
import SwiftUI

struct Forecast: Decodable {
  struct Current: Decodable { let weather_code: Int }
  struct Daily: Decodable {
    let sunrise: [Double?]
    let sunset: [Double?]
  }
  let current: Current
  let daily: Daily
  var sky: String {
    switch current.weather_code {
    case 0...1: return "clear"
    case 2...49: return "cloud"
    case 71...77, 85, 86: return "snow"
    default: return "rain"
    }
  }
  func light(_ time: Double) -> String? {
    guard let rise = daily.sunrise.first ?? nil, let set = daily.sunset.first ?? nil else {
      return nil
    }
    return time >= rise && time < set ? "day" : "night"
  }
}

@MainActor final class Automation {
  private var timer: Timer?
  private var task: Task<Void, Never>?
  private var forecast: Forecast?
  private var lastFetch = Date.distantPast
  private var applied = ""
  private var options = Options()
  private var keys: [EventHotKeyRef] = []
  private var handler: EventHandlerRef?
  private weak var model: Studio?
  private func unregister() {
    keys.forEach { UnregisterEventHotKey($0) }
    keys.removeAll()
    if let handler { RemoveEventHandler(handler) }
    handler = nil
  }
  private func register() {
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        var key = EventHotKeyID()
        guard let context, let event,
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
          key.signature == 0x5052_4445, key.id < 3
        else { return OSStatus(eventNotHandledErr) }
        MainActor.assumeIsolated {
          let owner = Unmanaged<Automation>.fromOpaque(context).takeUnretainedValue()
          owner.model?.command(["toggle", "previous", "next"][Int(key.id)])
        }
        return noErr
      }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
    for (n, code) in [kVK_ANSI_P, kVK_LeftArrow, kVK_RightArrow].enumerated() {
      var ref: EventHotKeyRef?
      let id = EventHotKeyID(signature: 0x5052_4445, id: UInt32(n))
      if RegisterEventHotKey(
        UInt32(code), UInt32(cmdKey | optionKey), id, GetApplicationEventTarget(), 0, &ref)
        == noErr, let ref
      {
        keys.append(ref)
      }
    }
    if keys.count != 3 || handler == nil {
      unregister()
      model?.message = tr("Kısayollar kullanımda.", "Hotkeys are already in use.")
    }
  }
  func stop() {
    unregister()
    timer?.invalidate()
    timer = nil
    task?.cancel()
    task = nil
  }
  func configure(_ app: Studio) {
    model = app
    let new = app.prefs.plus
    if options.shortcuts != new.shortcuts {
      unregister()
      if new.shortcuts { register() }
    }
    if new.forecast != options.forecast || new.latitude != options.latitude
      || new.longitude != options.longitude
    {
      task?.cancel()
      task = nil
      lastFetch = .distantPast
      forecast = nil
      app.weatherStatus = ""
    }
    options = new
    timer?.invalidate()
    timer = nil
    guard new.forecast || !new.rules.isEmpty || !new.days.isEmpty else {
      applied = ""
      return
    }
    timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.tick() }
    }
    Task { [weak self] in self?.tick() }
  }
  private func tick() {
    guard let model else { return }
    if options.forecast
      && (!(-90...90).contains(options.latitude) || !(-180...180).contains(options.longitude))
    {
      model.weatherStatus = tr("Koordinatları kontrol et", "Check coordinates")
    } else if options.forecast && Date().timeIntervalSince(lastFetch) > 1800 && task == nil {
      lastFetch = Date()
      let url = URL(
        string:
          "https://api.open-meteo.com/v1/forecast?latitude=\(options.latitude)&longitude=\(options.longitude)&current=weather_code&daily=sunrise,sunset&timeformat=unixtime&timezone=auto&forecast_days=1"
      )!
      task = Task { [weak self] in
        do {
          let (data, _) = try await URLSession.shared.data(from: url)
          let result = try JSONDecoder().decode(Forecast.self, from: data)
          guard !Task.isCancelled else { return }
          self?.forecast = result
          model.weatherStatus =
            tr("Güncellendi", "Updated") + " · "
            + Date().formatted(date: .omitted, time: .shortened)
        } catch {
          guard !Task.isCancelled else { return }
          self?.forecast = nil
          model.weatherStatus = tr("Hava verisi alınamadı", "Weather unavailable")
        }
        self?.task = nil
        self?.tick()
      }
    }
    guard model.active != nil, !model.prefs.paused else { return }
    let dark = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    let keys = [
      forecast?.sky, forecast?.light(Date().timeIntervalSince1970), dark ? "dark" : "light",
    ].compactMap { $0 }
    let weekday = Calendar.current.component(.weekday, from: Date())
    let chosen = keys.compactMap { options.rules[$0] }.first ?? model.prefs.today?.first
    let identity = "\(weekday)-\(chosen ?? "")"
    guard applied != identity else { return }
    applied = identity
    if let item = model.movies.first(where: { $0.id == chosen }), item != model.active {
      model.activate(item)
    }
  }
}
extension Studio {
  func command(_ name: String) {
    switch name {
    case "play": if active == nil { activate(selected) } else { prefs.paused = false }
    case "pause": if active != nil { prefs.paused = true }
    case "toggle": quickPlay()
    case "previous": step(-1)
    case "next": step(1)
    case "stop": stop()
    default: break
    }
  }
}
