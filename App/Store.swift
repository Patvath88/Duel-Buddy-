import SwiftUI
import ActivityKit

@MainActor final class Store: ObservableObject {
    static let shared = Store()
    @Published private(set) var data = Database()
    @Published var message = ""
    @Published private var selection: LPSelection? = nil
    func selectedPlayer(for match: Match) -> Int? {
        guard match.current.outcome == .unfinished else { return nil }
        return selection?.player(for: match.id.uuidString, game: match.games.count)
    }
    func selectPlayer(_ player: Int, matchID: String, game: Int) {
        guard matches(matchID, game: game), let next = LPSelection(matchID: matchID, game: game, player: player) else { return }
        selection = next
        queueUpdate()
    }
    private let url: URL
    private var loadFailed = false
    private init() {
        url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("DuelLP/data.json")
        if FileManager.default.fileExists(atPath: url.path) {
            do { data = try JSONDecoder().decode(Database.self, from: Data(contentsOf: url)) }
            catch { loadFailed = true; message = "Saved data could not be read. Writes are disabled to protect your records." }
        }
    }
    @discardableResult private func save(_ next: Database) -> Bool {
        guard !loadFailed else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(next).write(to: url, options: .atomic)
            data = next; return true
        } catch { message = "Could not save: \(error.localizedDescription)"; return false }
    }
    func start() { guard data.active == nil else { return }; var next = data; var m = Match(); m.ownDeck = next.lastDeck; m.version = next.lastVersion; next.active = m; save(next) }
    func edit(_ body: (inout Match) -> Void) { guard var m = data.active else { return }; body(&m); var next = data; next.active = m; save(next) }
    func adjust(_ player: Int, _ amount: Int, matchID: String? = nil) { guard matches(matchID) else { return }; edit { $0.current.adjust(player, amount) }; queueUpdate() }
    func canEdit(_ request: LPEntryRequest) -> Bool {
        matches(request.matchID, game: request.game)
    }
    @discardableResult func apply(_ request: LPEntryRequest, delta: Int) -> Bool {
        guard canEdit(request), var m = data.active else { return false }
        m.current.adjust(request.player, delta)
        var next = data; next.active = m
        guard save(next) else { return false }
        queueUpdate(); return true
    }
    func half(_ player: Int) { edit { $0.current.half(player) }; queueUpdate() }
    func undo(matchID: String? = nil, game: Int? = nil) { guard matches(matchID, game: game) else { return }; edit { $0.current.undo() }; queueUpdate() }
    private func matches(_ id: String?, game: Int? = nil) -> Bool {
        guard let m = data.active, m.current.outcome == .unfinished else { return false }
        return (id == nil || id == m.id.uuidString) && (game == nil || game == m.games.count)
    }
    func nextGame(_ result: Outcome) { guard let m = data.active, m.current.outcome == .unfinished, result != .unfinished else { return }; edit { $0.current.outcome = result; if $0.games.count < 3 && $0.suggestedOutcome == .unfinished { $0.games.append(Game()) } }; queueUpdate() }
    func timer(_ minutes: Int) { edit { $0.deadline = minutes > 0 ? Date().addingTimeInterval(Double(minutes)*60) : nil }; queueUpdate() }
    func finish(_ result: Outcome) {
        guard var m = data.active else { return }; m.outcome = result; m.finishedAt = Date()
        var next = data; next.lastDeck = m.ownDeck; next.lastVersion = m.version; next.matches.insert(m, at: 0); next.active = nil
        if save(next) { queueUpdate() }
    }
    func editSaved(_ m: Match) { var next = data; guard let i = next.matches.firstIndex(where: {$0.id == m.id}) else { return }; next.matches[i] = m; save(next) }
    func delete(_ id: UUID) { var next = data; next.matches.removeAll{$0.id == id}; save(next) }
    func state(_ m: Match) -> DuelAttributes.ContentState { .init(yours: m.current.life[0], opponent: m.current.life[1], game: m.games.count, wins: m.wins, losses: m.losses, deadline: m.deadline, canUndo: !m.current.changes.isEmpty && m.current.outcome == .unfinished, canAdjust: m.current.outcome == .unfinished, selectedPlayer: selectedPlayer(for: m)) }
    private var pendingUpdate: Task<Void,Never>?
    func queueUpdate() { let previous = pendingUpdate; pendingUpdate = Task { await previous?.value; await sync() } }
    func sync() async {
        let m = data.active
        for a in Activity<DuelAttributes>.activities {
            if let m, a.attributes.matchID == m.id.uuidString { await a.update(ActivityContent(state: state(m), staleDate: nil)) }
            else { await a.end(nil, dismissalPolicy: .immediate) }
        }
    }
    func startActivity() async {
        guard let m = data.active else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { message = "Live Activities are disabled in Settings or unavailable."; return }
        if Activity<DuelAttributes>.activities.contains(where: {$0.attributes.matchID == m.id.uuidString}) { await sync(); return }
        await sync()
        do { _ = try Activity.request(attributes: DuelAttributes(matchID: m.id.uuidString), content: ActivityContent(state: state(m), staleDate: nil), pushType: nil); message = "Live Activity requested. Check your Lock Screen." }
        catch { message = "Live Activity could not start: \(error.localizedDescription)" }
    }
    func backup() throws -> URL { let dest = FileManager.default.temporaryDirectory.appendingPathComponent("DuelBuddy-backup-\(UUID().uuidString).json"); let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted,.sortedKeys]; try encoder.encode(data).write(to: dest); return dest }
}
