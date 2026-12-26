import Sparkle
import SwiftUI

@MainActor final class Updates: NSObject, ObservableObject, @preconcurrency SPUStandardUserDriverDelegate {
    private lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)
    private var started = false
    @Published private(set) var automatic = true
    @Published private(set) var canCheck = true
    @Published private(set) var lastCheck: Date?
    @Published private(set) var pending: String? {
        didSet { onPending?(pending) }
    }
    var onPending: ((String?) -> Void)?
    var beforeCheck: (() -> Void)?
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    var actionTitle: String {
        if let pending { return tr("Perde \(pending) sürümüne güncelle…","Update to Perde \(pending)…") }
        return canCheck ? tr("Güncellemeleri denetle…","Check for updates…") : tr("Denetleniyor…","Checking…")
    }

    func start() {
        guard !started else { return }
        started = true
        controller.startUpdater()
        let updater = controller.updater
        updater.publisher(for: \.automaticallyChecksForUpdates).assign(to: &$automatic)
        updater.publisher(for: \.canCheckForUpdates).assign(to: &$canCheck)
        updater.publisher(for: \.lastUpdateCheckDate).assign(to: &$lastCheck)
        // Sparkle schedules subsequent checks and respects the saved preference.
        if updater.automaticallyChecksForUpdates && updater.lastUpdateCheckDate == nil {
            updater.checkForUpdatesInBackground()
        }
    }
    func setAutomatic(_ enabled: Bool) {
        if started { controller.updater.automaticallyChecksForUpdates = enabled }
        else { automatic = enabled }
    }
    func check() {
        guard started, canCheck else { return }
        beforeCheck?()
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }
    var supportsGentleScheduledUpdateReminders: Bool { true }
    func standardUserDriverShouldHandleShowingScheduledUpdate(
        _ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool
    ) -> Bool { false }
    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        if !handleShowingUpdate { pending = update.displayVersionString }
    }
    func standardUserDriverWillFinishUpdateSession() { pending = nil }
}

struct UpdatePanel: View {
    @ObservedObject var updates: Updates
    let busy: Bool
    private var detail: String {
        if let pending = updates.pending { return tr("Yeni sürüm hazır • Perde \(pending)","Update available • Perde \(pending)") }
        if !updates.canCheck { return tr("GitHub denetleniyor…","Checking GitHub…") }
        guard let date = updates.lastCheck else { return tr("Henüz denetlenmedi","Never checked") }
        let format = Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Locale(identifier: "tr_TR"))
        return tr("Son denetim • \(date.formatted(format))","Last checked • \(date.formatted(format))")
    }
    var body: some View {
        Panel(tr("Güncellemeler","Updates")) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 46, height: 46)
                Setting("Perde \(updates.version)", detail) {
                    Button(action: updates.check) {
                        Label(updates.pending == nil ? tr("Şimdi denetle","Check now") : tr("Güncelle","Update"),
                              systemImage: updates.pending == nil ? "arrow.clockwise" : "arrow.down.circle")
                    }.labelStyle(.titleAndIcon).buttonStyle(PerdeButton(primary: true))
                        .disabled(busy || !updates.canCheck)
                }
            }
            Divider()
            Setting(tr("Güncellemeleri otomatik denetle","Check automatically"), tr("Perde açıkken GitHub’ı günde bir kez kontrol eder. Kurulum için onayını bekler.","Checks GitHub daily while running. Installation requires confirmation.")) {
                Toggle("Otomatik denetim", isOn: Binding(get: { updates.automatic }, set: updates.setAutomatic))
            }
        }
    }
}

struct QuickUpdate: View {
    @ObservedObject var updates: Updates
    var body: some View {
        let available = updates.pending != nil
        Button(action: updates.check) {
            Image(systemName: available ? "arrow.down.circle.fill" : "arrow.down.circle")
                .font(.system(size: 16, weight: .medium)).foregroundStyle(available ? Color.ice : .white.opacity(0.9))
                .frame(width: 32, height: 32).contentShape(Circle())
        }.buttonStyle(.plain).help(updates.actionTitle).accessibilityLabel(updates.actionTitle)
            .disabled(!updates.canCheck)
    }
}
