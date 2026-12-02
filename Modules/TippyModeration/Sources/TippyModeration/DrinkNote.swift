import Foundation

/// A mindful moment with one drink (spec 11): what she enjoys about it, in a
/// few words, or her wish to think about it in the morning instead. Never a
/// judgement; it's only ever asked kindly, and only cheers the pet.
public struct DrinkNote: Hashable, Codable, Sendable {
    public let entryID: UUID
    /// What she enjoyed about it, once she's said.
    public let answer: String?
    /// The day she answered, and when.
    public let answeredOn: LocalDate?
    public let answeredAt: Date?
    /// The day she asked to be asked in the morning, until she answers.
    public let askLaterOn: LocalDate?

    private init(entryID: UUID, answer: String?, answeredOn: LocalDate?, answeredAt: Date?, askLaterOn: LocalDate?) {
        self.entryID = entryID
        self.answer = answer
        self.answeredOn = answeredOn
        self.answeredAt = answeredAt
        self.askLaterOn = askLaterOn
    }

    static func answered(_ entryID: UUID, answer: String, on day: LocalDate, at instant: Date) -> DrinkNote {
        DrinkNote(entryID: entryID, answer: answer, answeredOn: day, answeredAt: instant, askLaterOn: nil)
    }

    static func later(_ entryID: UUID, askedOn day: LocalDate) -> DrinkNote {
        DrinkNote(entryID: entryID, answer: nil, answeredOn: nil, answeredAt: nil, askLaterOn: day)
    }

    public var isAnswered: Bool { answer.map { !$0.isEmpty } ?? false }

    /// Waiting for her in the morning: asked to wait, not answered yet.
    public var isWaitingForMorning: Bool { !isAnswered && askLaterOn != nil }
}
