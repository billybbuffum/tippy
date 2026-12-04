import SwiftUI
import TippyModeration
import TippyWander

/// Her field journal (spec 13): everything she has spotted beside the trail,
/// by area, with its line and the day she spotted it. It lists only what
/// she has found, and how many so far, so what's still out there stays hers
/// to discover.
struct FieldJournalView: View {
    @Environment(WanderModel.self) private var wander
    @Environment(JournalModel.self) private var journal

    var body: some View {
        let u = PixelGrid.uiPoint
        let spotted = wander.fieldJournal
        ScrollView {
            VStack(alignment: .leading, spacing: 6 * u) {
                Text(spotted.count == 1 ? "1 thing spotted along the Wander" : "\(spotted.count) things spotted along the Wander")
                    .pixelFont(.body, 10)
                    .accessibilityIdentifier("field-journal-count-label")
                ForEach(Trail.areas) { area in
                    let entries = spotted.filter { $0.area?.id == area.id }
                    if !entries.isEmpty {
                        PixelSection(title: area.name) {
                            ForEach(entries) { sighting in
                                row(sighting)
                            }
                        }
                    }
                }
            }
            .padding(6 * u)
        }
        .parchmentFrame()
        .pixelScreen("Field journal", identifier: "field-journal-screen")
    }

    private func row(_ sighting: Sighting) -> some View {
        let u = PixelGrid.uiPoint
        return HStack(alignment: .top, spacing: 4 * u) {
            SightingSprite(sighting: sighting)
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: u) {
                Text(sighting.name)
                    .pixelFont(.body, 11)
                Text(sighting.note)
                    .pixelFont(.body, 9)
                    .fixedSize(horizontal: false, vertical: true)
                if let day = wander.state.spotted[sighting.id] {
                    Text("Spotted \(journal.date(of: day).formatted(date: .abbreviated, time: .omitted))")
                        .pixelFont(.body, 8)
                        .foregroundStyle(PixelPalette.plum.opacity(0.7))
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("field-journal-entry-\(sighting.id)")
    }
}
