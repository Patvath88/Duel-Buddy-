import AppIntents
import Foundation

struct UndoLPIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Undo Life Point Change"
    static var openAppWhenRun = false
    @Parameter(title: "Match ID") var matchID: String
    @Parameter(title: "Game") var game: Int
    init() {}
    init(matchID: String, game: Int) { self.matchID = matchID; self.game = game }
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await MainActor.run { Store.shared.undo(matchID: matchID, game: game) }
        await Store.shared.sync()
        #endif
        return .result()
    }
}

struct SelectLPPlayerIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Select Life Point Total"
    static var openAppWhenRun = false
    @Parameter(title: "Match ID") var matchID: String
    @Parameter(title: "Game") var game: Int
    @Parameter(title: "Player") var player: Int
    init() {}
    init(matchID: String, game: Int, player: Int) { self.matchID = matchID; self.game = game; self.player = player }
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await MainActor.run { Store.shared.selectPlayer(player, matchID: matchID, game: game) }
        await Store.shared.sync()
        #endif
        return .result()
    }
}
