import Foundation

enum Outcome: String, Codable, CaseIterable, Identifiable { case win = "Win", loss = "Loss", draw = "Draw", unfinished = "Unfinished"; var id: String { rawValue } }
enum Roll: String, Codable, CaseIterable, Identifiable { case unknown = "Not recorded", won = "Won", lost = "Lost"; var id: String { rawValue } }
enum Turn: String, Codable, CaseIterable, Identifiable { case unknown = "Not recorded", first = "First", second = "Second"; var id: String { rawValue } }
struct LPChange: Codable, Identifiable, Equatable {
    var id = UUID(); var date = Date(); var player: Int; var before: Int; var after: Int
}
struct Game: Codable, Identifiable {
    var id = UUID(); var turn: Turn = .unknown; var outcome: Outcome = .unfinished
    var life = [8000,8000]; var changes: [LPChange] = []; var notes = ""
    mutating func adjust(_ player: Int, _ amount: Int) {
        guard life.indices.contains(player) else { return }
        let old = life[player]; let bounded = min(999_999, max(-999_999, amount)); let new = min(999_999, max(0, old + bounded))
        guard old != new else { return }; life[player] = new
        changes.append(LPChange(player: player, before: old, after: new))
    }
    mutating func half(_ player: Int) { guard life.indices.contains(player) else { return }; adjust(player, -(life[player] / 2)) }
    mutating func undo() { guard let last = changes.popLast() else { return }; life[last.player] = last.before }
}
struct Match: Codable, Identifiable {
    var id = UUID(); var date = Date(); var ownDeck = ""; var version = ""; var opponent = ""; var event = ""; var roll: Roll = .unknown
    var games: [Game] = [Game()]; var notes = ""; var tags: [String] = []; var outcome: Outcome = .unfinished
    var deadline: Date?; var finishedAt: Date?
    var wins: Int { games.filter { $0.outcome == .win }.count }
    var losses: Int { games.filter { $0.outcome == .loss }.count }
    var suggestedOutcome: Outcome { if wins >= 2 { return .win }; if losses >= 2 { return .loss }; return .unfinished }
    var current: Game { get { games[games.count-1] } set { games[games.count-1] = newValue } }
}
struct Database: Codable { var active: Match?; var matches: [Match] = []; var lastDeck = ""; var lastVersion = "" }
struct Record {
    var wins = 0; var losses = 0; var draws = 0
    init(_ outcomes: [Outcome]) { wins = outcomes.filter{$0 == .win}.count; losses = outcomes.filter{$0 == .loss}.count; draws = outcomes.filter{$0 == .draw}.count }
    var total: Int { wins + losses + draws }
    var summary: String { "\(wins)–\(losses)–\(draws)" }
    var rate: String { total == 0 ? "—" : String(format: "%.1f%%", 100 * Double(wins) / Double(total)) }
}
