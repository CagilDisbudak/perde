import AVFoundation
import AppKit
import ScreenSaver

@objc(PerdeScreen)
final class PerdeScreen: ScreenSaverView {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var film: AVPlayerLayer?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        wantsLayer = true
        animationTimeInterval = 1
        layer?.backgroundColor = NSColor.black.cgColor
    }
    required init?(coder: NSCoder) { nil }
    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        film?.frame = bounds
        CATransaction.commit()
    }
    override func startAnimation() {
        super.startAnimation()
        guard looper == nil, let url = Bundle(for: Self.self).url(forResource: "Film", withExtension: "mov")
        else { return }
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        let surface = AVPlayerLayer(player: player)
        surface.frame = bounds
        surface.videoGravity = .resizeAspectFill
        layer?.addSublayer(surface)
        film = surface
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        player.play()
    }
    override func stopAnimation() {
        player.pause()
        looper?.disableLooping()
        looper = nil
        player.removeAllItems()
        film?.removeFromSuperlayer()
        film = nil
        super.stopAnimation()
    }
    override func animateOneFrame() {}
}
