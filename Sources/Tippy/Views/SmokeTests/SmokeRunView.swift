import SwiftUI
import TippySmokeReports

/// One pull request's smoke run (spec 14): its feature demos first, playing,
/// then every scenario, what failed at the top with why. Tapping a scenario
/// shows its recording, while one is kept.
struct SmokeRunView: View {
    let pr: Int
    @Environment(SmokeReportsModel.self) private var reports
    /// Scenarios whose recording is open in the list.
    @State private var opened: Set<String> = []

    var body: some View {
        let u = PixelGrid.uiPoint
        ScrollView {
            VStack(alignment: .leading, spacing: 6 * u) {
                if let run = reports.runs[pr] {
                    content(run)
                } else if let problem = reports.runProblems[pr] {
                    Text(problem)
                        .pixelFont(.body, 10)
                        .foregroundStyle(PixelPalette.rose)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("smoke-run-message")
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(6 * u)
        }
        .task { await reports.loadRun(pr) }
        .refreshable { await reports.loadRun(pr) }
        .parchmentFrame()
        .pixelScreen("#\(pr)", identifier: "smoke-run-screen")
    }

    @ViewBuilder
    private func content(_ run: SmokeRun) -> some View {
        let u = PixelGrid.uiPoint
        VStack(alignment: .leading, spacing: 2 * u) {
            Text(run.title)
                .pixelFont(.body, 12)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("smoke-run-title-label")
            Text("\(run.state.label) · \(run.shortSHA) · \(run.finishedAt.formatted(date: .abbreviated, time: .shortened))")
                .pixelFont(.body, 8)
                .foregroundStyle(PixelPalette.plum.opacity(0.7))
            HStack(spacing: 3 * u) {
                SmokeResultMark(isGreen: run.isGreen)
                Text(smokeSummaryText(passed: run.passed, total: run.total))
                    .pixelFont(.body, 10)
                    .foregroundStyle(run.isGreen ? PixelPalette.leafDark : PixelPalette.rose)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("smoke-run-summary-label")
        }
        if !run.demos.isEmpty {
            PixelSection(title: "Feature demo", footer: "What this pull request is about, recorded on the simulator.") {
                ForEach(run.demos) { scenario in
                    VStack(alignment: .leading, spacing: 2 * u) {
                        line(scenario)
                        if run.clipPath(for: scenario) != nil {
                            SmokeClipView(run: run, scenario: scenario)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("smoke-demo-\(scenario.name)")
                }
            }
        }
        PixelSection(title: "Every scenario", footer: run.state == .open ? nil : "Once a pull request closes, only its feature demos keep their recordings.") {
            ForEach(run.suite) { scenario in
                row(scenario, of: run)
            }
        }
        if let url = run.runURL {
            Link(destination: url) {
                Text("Logs on GitHub")
            }
            .buttonStyle(.pixel(.paper, size: 10))
            .accessibilityIdentifier("smoke-run-logs-link")
        }
    }

    private func row(_ scenario: SmokeScenarioResult, of run: SmokeRun) -> some View {
        let u = PixelGrid.uiPoint
        let hasClip = run.clipPath(for: scenario) != nil
        let isOpen = opened.contains(scenario.name)
        return VStack(alignment: .leading, spacing: 2 * u) {
            Button {
                withAnimation {
                    if isOpen { opened.remove(scenario.name) } else { opened.insert(scenario.name) }
                }
            } label: {
                line(scenario)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!hasClip)
            .accessibilityValue(scenario.status.label)
            .accessibilityHint(hasClip ? (isOpen ? "Hides the recording" : "Shows the recording") : "")
            .accessibilityIdentifier("smoke-scenario-\(scenario.name)-row")
            if let failure = scenario.failure, !scenario.status.isPass {
                Text(failure)
                    .pixelFont(.body, 8)
                    .foregroundStyle(PixelPalette.rose)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("smoke-scenario-\(scenario.name)-failure")
            }
            if isOpen && hasClip {
                SmokeClipView(run: run, scenario: scenario)
            }
        }
    }

    /// The scenario's mark, name, status, time and seed on one line.
    private func line(_ scenario: SmokeScenarioResult) -> some View {
        let u = PixelGrid.uiPoint
        return HStack(alignment: .top, spacing: 3 * u) {
            SmokeResultMark(isGreen: scenario.status.isPass)
            VStack(alignment: .leading, spacing: 0) {
                Text(scenario.name)
                    .pixelFont(.body, 10)
                Text(details(scenario))
                    .pixelFont(.body, 8)
                    .foregroundStyle(PixelPalette.plum.opacity(0.7))
            }
            Spacer(minLength: 0)
        }
    }

    /// "Passed · 18 s · seed wander-mid".
    private func details(_ scenario: SmokeScenarioResult) -> String {
        let parts: [String?] = [scenario.status.label, scenario.seconds.map { "\($0) s" }, scenario.seed.map { "seed \($0)" }]
        return parts.compactMap { $0 }.joined(separator: " · ")
    }
}
