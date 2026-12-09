import Foundation

/// The app's model graph, one model per bounded context, built once by the
/// composition root (`TippyApp.makeModels`, or `UISmokeMode.makeModels`
/// under the smoke test), which also wires them through the journal's change
/// hook. Each model reaches the views through `.environment(...)`.
@MainActor
final class AppModels {
    let journal: JournalModel
    let rewards: RewardsModel
    let wander: WanderModel
    let backup: BackupModel
    /// The published UI smoke test runs (spec 14); holds none of her data.
    let smokeReports: SmokeReportsModel

    init(journal: JournalModel, rewards: RewardsModel, wander: WanderModel, smokeReports: SmokeReportsModel) {
        self.journal = journal
        self.rewards = rewards
        self.wander = wander
        self.backup = BackupModel(journal: journal, rewards: rewards, wander: wander)
        self.smokeReports = smokeReports
    }
}
