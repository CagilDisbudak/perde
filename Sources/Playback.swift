import AVFoundation
import IOKit.ps
import SwiftUI

@MainActor final class FilmView: NSView {
    let motion = Motion()
    private var look = Look()
    func moveVideo(_ t: CGAffineTransform) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        surface.setAffineTransform(t)
        CATransaction.commit()
    }
    private let player = AVQueuePlayer()
    private var loop: AVPlayerLooper?
    private var observer: NSKeyValueObservation?
    private let shade = CALayer()
    private let cover = CALayer()
    private let surface = AVPlayerLayer()
    private var readiness: NSKeyValueObservation?
    private var deferredPause: Task<Void, Never>?
    private(set) var showingCover = true
    private var source: URL?
    var failure: ((String) -> Void)?
    private var running = false
    private var speed = 1.0
    private var gravity: Scale?
    private var lastVolume: Float?
    private var lastDim: Float = 0
    override func makeBackingLayer() -> CALayer { CALayer() }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        player.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
        player.preventsDisplaySleepDuringVideoPlayback = false
        player.isMuted = true
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.masksToBounds = true
        layer?.addSublayer(cover)
        layer?.addSublayer(surface)
        surface.backgroundColor = NSColor.clear.cgColor
        surface.opacity = 0
        shade.backgroundColor = NSColor.black.cgColor
        shade.opacity = 0
        layer?.addSublayer(shade)
        updateFrames()
    }
    required init?(coder: NSCoder) { nil }
    override func layout() {
        super.layout()
        updateFrames()
    }
    private func updateFrames() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        cover.frame = bounds
        surface.bounds = bounds
        surface.position = CGPoint(x:bounds.midX,y:bounds.midY)
        shade.frame = bounds
        CATransaction.commit()
    }
    private func showCover(_ value: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        showingCover = value
        surface.opacity = value ? 0 : 1
        CATransaction.commit()
    }
    func configure(_ url: URL, scale: Scale, rate: Double, dim: Double, volume: Double, playing: Bool,
                   temporarilyCovered: Bool = false, look: Look = Look(), duration: Double = 0) {
        if source != url || self.look != look {
            let previous = cover.contents
            let changing = source != nil && source != url && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            self.look = look
            stop()
            source = url
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            let poster = url.deletingPathExtension().appendingPathExtension("jpg")
            cover.contents = NSImage(contentsOf: poster)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            if changing, let previous {
                let fade = CALayer()
                fade.frame = bounds
                fade.contents = previous
                fade.contentsGravity = cover.contentsGravity
                layer?.insertSublayer(fade,below:shade)
                let animation = CABasicAnimation(keyPath:"opacity")
                animation.fromValue = 1
                animation.toValue = 0
                animation.duration = 0.48
                fade.opacity = 0
                fade.add(animation,forKey:"blend")
                DispatchQueue.main.asyncAfter(deadline:.now()+0.5) { fade.removeFromSuperlayer() }
            }
            surface.player = player
            CATransaction.commit()
            readiness = surface.observe(\.isReadyForDisplay, options: [.initial, .new]) { [weak self] _, _ in
                DispatchQueue.main.async {
                    guard let self, self.source == url else { return }
                    self.showCover(!self.ready)
                }
            }
            let item = AVPlayerItem(url: url)
            item.videoComposition = look.composition(item.asset)
            let looper = duration > 0 && (look.start > 0 || look.end > 0)
                ? AVPlayerLooper(player:player,templateItem:item,timeRange:look.range(duration))
                : AVPlayerLooper(player:player,templateItem:item)
            loop = looper
            observer = looper.observe(\.status, options: [.initial, .new]) { [weak self] loop, _ in
                guard loop.status == .failed else { return }
                let detail = loop.error?.localizedDescription ?? "Video açılamadı."
                DispatchQueue.main.async {
                    if self?.source == url { self?.failure?(detail) }
                }
            }
        }
        if gravity != scale {
            gravity = scale
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            surface.videoGravity = scale.gravity
            cover.contentsGravity = scale == .fill ? .resizeAspectFill : scale == .fit ? .resizeAspect : .resize
            CATransaction.commit()
        }
        adjustLevels(dim: dim, volume: volume)
        // Space animations briefly occlude both desktops. Do not tear down playback mid-swipe.
        if temporarilyCovered && running && !playing {
            if deferredPause == nil {
                deferredPause = Task { [weak self] in
                    do { try await Task.sleep(for: .milliseconds(850)) } catch { return }
                    guard let self else { return }
                    self.deferredPause = nil
                    self.running = false
                    self.player.pause()
                }
            }
            return
        }
        deferredPause?.cancel()
        deferredPause = nil
        if running != playing || rate != speed {
            running = playing
            speed = rate
            player.defaultRate = Float(rate)
            if playing { player.play() } else { player.pause() }
        }
    }
    func adjustLevels(dim: Double, volume: Double) {
        let amount = Float(dim)
        let audio = Float(volume)
        if amount != lastDim {
            lastDim = amount
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            shade.opacity = amount
            CATransaction.commit()
        }
        if audio != lastVolume {
            if ((lastVolume ?? 0) > 0) != (audio > 0) { player.isMuted = audio <= 0 }
            player.volume = audio
            lastVolume = audio
        }
    }
    func stop() {
        guard source != nil else { return }
        deferredPause?.cancel()
        deferredPause = nil
        readiness = nil
        showCover(true)
        surface.player = nil
        observer = nil
        player.pause()
        loop?.disableLooping()
        loop = nil
        player.removeAllItems()
        running = false
        source = nil
    }
    var playbackTime: Double { player.currentTime().seconds }
    var ready: Bool { surface.isReadyForDisplay }
}

struct Film: NSViewRepresentable {
    var movie: Movie
    var playing: Bool
    var options: Preferences
    var error: (String) -> Void
    func makeNSView(context: Context) -> FilmView { FilmView(frame: .zero) }
    func updateNSView(_ view: FilmView, context: Context) {
        view.failure = error
        view.configure(
            movie.url, scale: options.scale, rate: options.rate, dim: options.dim, volume: 0, playing: playing, look:options.look(movie), duration:movie.length)
    }
    static func dismantleNSView(_ view: FilmView, coordinator: ()) { view.stop() }
}

extension NSScreen {
    var code: String {
        guard let n = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return localizedName
        }
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(n.uint32Value)?.takeRetainedValue() else {
            return n.stringValue
        }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

final class BackgroundWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    let film: FilmView
    init(screen: NSScreen) {
        film = FilmView(frame: NSRect(origin: .zero, size: screen.frame.size))
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        // WindowManager itself occupies desktop + 1 during a full-screen transition.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        ignoresMouseEvents = true
        hasShadow = false
        isOpaque = true
        backgroundColor = .black
        isExcludedFromWindowsMenu = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        canHide = false
        hidesOnDeactivate = false
        animationBehavior = .none
        sharingType = .readOnly
        contentView = film
        setFrame(screen.frame, display: true)
    }
    func dispose() {
        film.motion.configure(film,Decor(),playing:false)
        film.stop()
        orderOut(nil)
        close()
    }
}

@MainActor final class Desktop {
    var music: AVAudioPlayer?
    private weak var audioWindow: BackgroundWindow?
    private(set) var windows: [String: BackgroundWindow] = [:]
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var observesVisibility = false
    var onEvent: (() -> Void)?
    var onSpaceChange: (() -> Void)?
    var onError: ((String) -> Void)?
    private(set) var asleep = false
    private(set) var locked = false
    private(set) var inactive = false
    private var powerSource: CFRunLoopSource?

    static var usingBattery: Bool {
        guard let raw = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let type = IOPSGetProvidingPowerSourceType(raw)?.takeUnretainedValue()
        else { return false }
        return type as String == "Battery Power"
    }
    private func observe(
        _ center: NotificationCenter, name: Notification.Name,
        handler: @escaping @Sendable (Notification) -> Void
    ) {
        observers.append((center, center.addObserver(forName: name, object: nil, queue: .main, using: handler)))
    }
    func observe() {
        observe(NSWorkspace.shared.notificationCenter,name:NSWorkspace.didActivateApplicationNotification) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.windows.isEmpty else { return }
                self.onEvent?()
            }
        }
        let space = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.sessionDidResignActiveNotification,
        ] {
            observe(space, name: name) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    switch name {
                    case NSWorkspace.activeSpaceDidChangeNotification:
                        self.onSpaceChange?()
                    case NSWorkspace.screensDidSleepNotification: self.asleep = true
                    case NSWorkspace.screensDidWakeNotification: self.asleep = false
                    case NSWorkspace.sessionDidBecomeActiveNotification: self.inactive = false
                    case NSWorkspace.sessionDidResignActiveNotification: self.inactive = true
                    default: break
                    }
                    self.onEvent?()
                }
            }
        }
        for name in [
            NSApplication.didChangeScreenParametersNotification,
            Notification.Name.NSProcessInfoPowerStateDidChange,
            NSWindow.didChangeOcclusionStateNotification,
        ] {
            observe(.default, name: name) { [weak self] note in
                if name == NSWindow.didChangeOcclusionStateNotification && !(note.object is BackgroundWindow)
                {
                    return
                }
                DispatchQueue.main.async {
                    if name == NSWindow.didChangeOcclusionStateNotification && self?.observesVisibility != true {
                        return
                    }
                    self?.onEvent?()
                }
            }
        }
        for (name, lock) in [("com.apple.screenIsLocked", true), ("com.apple.screenIsUnlocked", false)] {
            observe(DistributedNotificationCenter.default(), name: .init(name)) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.locked = lock
                    self?.onEvent?()
                }
            }
        }
        powerSource = IOPSNotificationCreateRunLoopSource(
            { ptr in
                guard let ptr else { return }
                let engine = Unmanaged<Desktop>.fromOpaque(ptr).takeUnretainedValue()
                DispatchQueue.main.async { engine.onEvent?() }
            }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
        if let powerSource { CFRunLoopAddSource(CFRunLoopGetMain(), powerSource, .commonModes) }
    }
    func adjustLevels(dim: Double, volume: Double) {
        for window in windows.values {
            window.film.adjustLevels(dim: dim, volume: window === audioWindow ? volume : 0)
        }
    }
    func stop() {
        music?.pause()
        observesVisibility = false
        audioWindow = nil
        windows.values.forEach { $0.dispose() }
        windows.removeAll()
    }
    func shutdown() {
        onEvent = nil
        onSpaceChange = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers.removeAll()
        if let powerSource { CFRunLoopSourceInvalidate(powerSource) }
        stop()
    }
    var sleeping: Bool { asleep || inactive || locked }
    func pauseReason(_ prefs: Preferences) -> String? {
        if prefs.paused { return tr("Duraklatıldı","Paused") }
        if prefs.plus.games, let url = NSWorkspace.shared.frontmostApplication?.bundleURL,
           let category = Bundle(url:url)?.object(forInfoDictionaryKey:"LSApplicationCategoryType") as? String,
           category.contains("games") { return tr("Oyun açık","Game active") }
        if sleeping { return tr("Ekran kapalı veya kilitli","Asleep or locked") }
        if prefs.lowPower && ProcessInfo.processInfo.isLowPowerModeEnabled { return tr("Düşük güç modu","Low Power Mode") }
        if prefs.pauseBattery && Self.usingBattery { return tr("Pille çalışıyor","On battery") }
        return nil
    }
    @discardableResult
    func sync(_ movie: Movie?, _ prefs: Preferences) -> String? {
        guard let movie else {
            stop()
            return nil
        }
        observesVisibility = prefs.pauseHidden
        audioWindow = nil
        let screens = NSScreen.screens.filter { prefs.screen == "all" || $0.code == prefs.screen }
        let ids = Set(screens.map(\.code))
        for id in Array(windows.keys) where !ids.contains(id) {
            windows.removeValue(forKey: id)?.dispose()
        }
        guard !screens.isEmpty else { music?.pause(); return tr("Ekran bağlı değil","Display disconnected") }
        let reason = pauseReason(prefs)
        let saving = prefs.plus.economy && Self.usingBattery
        var sound = true
        var visible = false
        for screen in screens {
            let key = screen.code
            let window: BackgroundWindow
            if let existing = windows[key] {
                window = existing
                if existing.frame != screen.frame { existing.setFrame(screen.frame, display: true) }
            } else {
                window = BackgroundWindow(screen: screen)
                window.film.failure = onError
                windows[key] = window
            }
            let play = !prefs.pauseHidden || window.occlusionState.contains(.visible)
            visible = visible || play
            let movie = prefs.onScreen(key,fallback:movie)
            window.film.motion.music = music
            window.film.motion.configure(window.film,saving ? Decor(clock:prefs.plus.decor.clock) : prefs.plus.decor,playing:play && reason == nil)
            window.film.configure(
                movie.url, scale: prefs.scale, rate: prefs.rate, dim: prefs.dim,
                volume: sound && play ? prefs.volume : 0, playing: play && reason == nil,
                temporarilyCovered: !play && reason == nil, look:prefs.look(movie,saving:saving),duration:movie.length)
            if !window.isVisible {
                window.contentView?.layoutSubtreeIfNeeded()
                window.orderFrontRegardless()
            }
            if play && sound {
                audioWindow = window
                sound = false
            }
        }
        if visible && reason == nil && prefs.plus.decor.pulse && !saving {
            if music?.isPlaying == false { music?.play() }
        } else { music?.pause() }
        return reason ?? (visible ? nil : tr("Masaüstü görünmüyor","Desktop hidden"))
    }
}
