import SwiftUI

@main
struct TippyApp: App {
    @State private var models = TippyApp.makeModels()

    init() {
        PixelFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .environment(models.journal)
        .environment(models.rewards)
        .environment(models.wander)
        .environment(models.backup)
        .environment(models.smokeReports)
    }

    /// The composition root: real adapters on the phone, demo ones under
    /// the UI smoke test.
    @MainActor
    static func makeModels() -> AppModels {
        if UISmokeMode.isActive { return UISmokeMode.makeModels() }
        let journalModel = JournalModel(
            store: FileJournalStore.standard(),
            reminders: NotificationReminderScheduler(),
            calendar: .autoupdatingCurrent,
            clock: { Date() }
        )
        let rewardsModel = RewardsModel(store: FileRewardsStore.standard(), clock: { Date() })
        let wanderModel = WanderModel(store: FileWanderStore.standard(), starterPetName: journalModel.settings.petName)
        AppCoordinator.wire(journal: journalModel, rewards: rewardsModel, wander: wanderModel)
        // The smoke test reports are read from the repository's pr-media
        // branch, only when the Smoke tests screen is opened (spec 14).
        let smokeReports = SmokeReportsModel(source: GitHubSmokeReportSource(
            base: URL(string: "https://raw.githubusercontent.com/billybbuffum/tippy/pr-media/")!
        ))
        return AppModels(journal: journalModel, rewards: rewardsModel, wander: wanderModel, smokeReports: smokeReports)
    }
}
