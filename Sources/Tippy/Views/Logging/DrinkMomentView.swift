import SwiftUI
import TippyModeration
import TippyWander

/// A mindful moment with a drink (spec 11). The pet, glad she's here, asks
/// what she's enjoying about it: a tap on an idea or a few words, then Save
/// (the big button under them); or "Ask later" (top right, asked in the
/// morning); or "Not now". Nothing here weighs the drink.
struct DrinkMomentView: View {
    enum Moment {
        /// Straight after logging it.
        case justLogged
        /// A question she saved for the morning.
        case morning
    }

    @Environment(JournalModel.self) private var model
    @Environment(WanderModel.self) private var wander
    let entry: DrinkEntry
    let moment: Moment
    let done: () -> Void

    @State private var answer = ""

    /// Ideas to tap, for when words don't come; she can add her own.
    static let ideas = ["The taste", "The company", "Winding down", "Celebrating", "The moment"]

    var body: some View {
        let u = PixelGrid.uiPoint
        ParchmentSheet(title: moment == .morning ? "Last night" : "Cheers", identifier: "drink-moment-sheet") {
            Button("Not now") { done() }
                .buttonStyle(.pixel(.paper, size: 10, fill: false))
                .accessibilityIdentifier("drink-moment-skip-button")
        } trailing: {
            // Up here, out of the way of Save, so a thumb that has just
            // picked an idea lands on Save, not on putting it off.
            switch moment {
            case .justLogged where entry.day == model.today:
                Button("Ask later") {
                    model.askInTheMorning(about: entry)
                    done()
                }
                .buttonStyle(.pixel(.paper, size: 10, fill: false))
                .accessibilityIdentifier("drink-moment-later-button")
            case .morning:
                Button("Let it go") {
                    model.letGo(ofQuestionAbout: entry)
                    done()
                }
                .buttonStyle(.pixel(.paper, size: 10, fill: false))
                .accessibilityIdentifier("drink-moment-let-go-button")
            case .justLogged:
                EmptyView()
            }
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 5 * u) {
                    // The pet asks, in its bubble.
                    HStack(alignment: .bottom, spacing: 2 * u) {
                        Group {
                            if let pet = wander.shownPet {
                                PetView(mood: .happy, species: pet.species)
                            } else {
                                EggView(species: wander.hatchingPet?.species ?? wander.nest?.species ?? .pondling, wiggles: false)
                            }
                        }
                        .frame(width: 72, height: 72)
                        Text(question)
                            .pixelFont(.body, 12)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("drink-moment-prompt-label")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .pixelPanel(.paper)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 3 * u)], spacing: 3 * u) {
                        ForEach(Array(Self.ideas.enumerated()), id: \.offset) { index, idea in
                            Button(idea) { toggle(idea) }
                                .buttonStyle(.pixel(includes(idea) ? .chosen : .paper, size: 9))
                                .accessibilityAddTraits(includes(idea) ? .isSelected : [])
                                .accessibilityIdentifier("drink-moment-idea-\(index)")
                        }
                    }
                    TextField("Or in your own words", text: $answer, axis: .vertical)
                        .lineLimit(2...5)
                        .accessibilityIdentifier("drink-moment-answer-field")
                        .pixelField()
                    Button("Save") {
                        if model.noteEnjoyment(of: entry, answer: answer) { done() }
                    }
                    .buttonStyle(.pixel(.teal, size: 10))
                    .disabled(answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("drink-moment-save-button")
                    Text("No right or wrong answers, just noticing. It stays on this phone.")
                        .pixelFont(.body, 9)
                        .foregroundStyle(PixelPalette.plum.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 6 * u)
                .padding(.bottom, 8 * u)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    /// The pet's question, warm whatever the drink and however many.
    private var question: String {
        let drink = entry.kind.casualName
        let when = model.title(for: entry.day)
        switch moment {
        case .justLogged where entry.day == model.today:
            return "Enjoy your \(drink)! What are you enjoying about it?"
        case .justLogged:
            return "\(when): what did you enjoy about that \(drink)?"
        case .morning:
            let night = entry.day == model.today.adding(days: -1) ? "last night" : "on \(when)"
            return "Morning! What did you enjoy about your \(drink) \(night)?"
        }
    }

    // MARK: Ideas

    private var parts: [String] {
        answer.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private func includes(_ idea: String) -> Bool {
        parts.contains { $0.caseInsensitiveCompare(idea) == .orderedSame }
    }

    /// Adds the idea to her answer, or takes it out again.
    private func toggle(_ idea: String) {
        var parts = parts
        if includes(idea) {
            parts.removeAll { $0.caseInsensitiveCompare(idea) == .orderedSame }
        } else {
            parts.append(parts.isEmpty ? idea : idea.lowercased())
        }
        answer = parts.joined(separator: ", ")
    }
}

/// Today's drink-moment sheet for a question saved for the morning.
struct MorningQuestionSheet: View {
    let entry: DrinkEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        DrinkMomentView(entry: entry, moment: .morning) { dismiss() }
            .presentationDetents([.medium, .large])
    }
}

/// On Home, the morning after she saved a question (spec 11): a gentle card
/// that opens it, or lets it go.
struct MorningQuestionCard: View {
    let entry: DrinkEntry
    let count: Int
    let answer: () -> Void
    let letGo: () -> Void

    @Environment(JournalModel.self) private var model

    var body: some View {
        let u = PixelGrid.uiPoint
        VStack(alignment: .leading, spacing: 3 * u) {
            HStack(spacing: 3 * u) {
                PixelIcon.leaf
                Text(count > 1 ? "You saved \(count) little questions for this morning." : "You saved a little question for this morning.")
                    .pixelFont(.body, 10)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("morning-question-label")
            }
            HStack(spacing: 3 * u) {
                Button("Answer") { answer() }
                    .buttonStyle(.pixel(.teal, size: 10))
                    .accessibilityIdentifier("morning-question-answer-button")
                Button("Let it go") { letGo() }
                    .buttonStyle(.pixel(.paper, size: 10))
                    .accessibilityIdentifier("morning-question-let-go-button")
            }
        }
        .foregroundStyle(PixelPalette.plum)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(.paper)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("morning-question-card")
    }
}

extension DrinkKind {
    /// How the pet says it: "your wine", "your drink".
    var casualName: String {
        switch self {
        case .beer: return "beer"
        case .wine: return "wine"
        case .cocktail: return "cocktail"
        case .spirit, .other: return "drink"
        case .seltzer: return "seltzer"
        }
    }
}
