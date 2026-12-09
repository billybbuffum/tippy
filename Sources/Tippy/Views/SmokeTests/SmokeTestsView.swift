import SwiftUI
import TippySmokeReports

/// The Smoke tests screen (spec 14), opened from Settings: every pull
/// request's latest UI smoke run, newest first, read from GitHub when it
/// opens. A row opens the run, with its feature demos playing first.
struct SmokeTestsView: View {
    @Environment(SmokeReportsModel.self) private var reports
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            list
                .navigationDestination(for: Int.self) { pr in
                    SmokeRunView(pr: pr)
                }
        }
    }

    private var list: some View {
        let u = PixelGrid.uiPoint
        return ScrollView {
            VStack(alignment: .leading, spacing: 6 * u) {
                Text("Each pull request's UI smoke test: the app driven through every feature on a simulator, and recorded. Read from GitHub when you open this; nothing of yours is sent.")
                    .pixelFont(.body, 9)
                    .fixedSize(horizontal: false, vertical: true)
                if let problem = reports.indexProblem {
                    Text(problem)
                        .pixelFont(.body, 10)
                        .foregroundStyle(PixelPalette.rose)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("smoke-tests-message")
                }
                if let index = reports.index {
                    if index.runs.isEmpty {
                        Text("No smoke runs are published yet.")
                            .pixelFont(.body, 10)
                            .accessibilityIdentifier("smoke-tests-message")
                    } else {
                        PixelSection(title: "Pull requests") {
                            ForEach(index.runs) { run in
                                row(run)
                            }
                        }
                    }
                } else if reports.isLoadingIndex {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("smoke-tests-loading")
                }
            }
            .padding(6 * u)
        }
        .refreshable { await reports.refresh() }
        .task { await reports.refresh() }
        .parchmentFrame()
        .pixelScreen("Smoke tests", identifier: "smoke-tests-screen")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
                    .buttonStyle(.pixel(.teal, size: 9, fill: false))
                    .accessibilityIdentifier("smoke-tests-done-button")
            }
        }
    }

    private func row(_ run: SmokeRunSummary) -> some View {
        let u = PixelGrid.uiPoint
        return NavigationLink(value: run.pr) {
            HStack(alignment: .top, spacing: 4 * u) {
                SmokeResultMark(isGreen: run.isGreen)
                VStack(alignment: .leading, spacing: u) {
                    Text("#\(run.pr) · \(run.state.label.uppercased())")
                        .pixelFont(.labelBold, 7)
                        .foregroundStyle(PixelPalette.tealDark)
                    Text(run.title)
                        .pixelFont(.body, 10)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(smokeSummaryText(passed: run.passed, total: run.total)) · \(run.finishedAt.formatted(date: .abbreviated, time: .shortened))")
                        .pixelFont(.body, 8)
                        .foregroundStyle(run.isGreen ? PixelPalette.plum.opacity(0.7) : PixelPalette.rose)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(run.isGreen ? "green" : "failing")
        .accessibilityIdentifier("smoke-run-\(run.pr)-row")
    }
}

/// A green dot for a run or scenario that passed, a red one for one that didn't.
struct SmokeResultMark: View {
    let isGreen: Bool

    var body: some View {
        Rectangle()
            .fill(isGreen ? PixelPalette.leaf : PixelPalette.rose)
            .overlay(Rectangle().stroke(PixelPalette.plum, lineWidth: PixelGrid.uiPoint))
            .frame(width: 12, height: 12)
            .padding(.top, 2)
            .accessibilityHidden(true)
    }
}
