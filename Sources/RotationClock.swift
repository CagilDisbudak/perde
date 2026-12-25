import Foundation

/// One wakeup per transition. A paused or hidden video keeps its remaining play time.
@MainActor final class RotationClock {
    private var timer: Timer?
    private var video: String?
    private var interval: TimeInterval = 0
    private var deadline: TimeInterval = 0
    private var remaining: TimeInterval = 0
    var scheduled: Bool { timer?.isValid == true }

    func update(id: String?, interval: TimeInterval, playing: Bool, advance: @escaping () -> Void) {
        guard let id, interval > 0 else {
            stop()
            return
        }
        if video != id || self.interval != interval {
            stop()
            video = id
            self.interval = interval
            remaining = interval
        }
        guard playing else {
            if scheduled {
                remaining = max(0, deadline - ProcessInfo.processInfo.systemUptime)
                timer?.invalidate()
                timer = nil
            }
            return
        }
        guard !scheduled else { return }
        deadline = ProcessInfo.processInfo.systemUptime + remaining
        let timer = Timer(timeInterval: remaining, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.timer = nil
                self.remaining = interval
                advance()
                // Same video or no eligible successor: no preference change will reschedule us.
                if self.video == id && self.interval == interval && self.timer == nil {
                    self.update(id: id, interval: interval, playing: true, advance: advance)
                }
            }
        }
        timer.tolerance = min(0.5, remaining * 0.02)
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        video = nil
    }
}
