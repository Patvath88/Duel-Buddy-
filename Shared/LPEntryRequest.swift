import Foundation

struct LPEntryRequest: Identifiable, Equatable {
    let matchID: String
    let game: Int
    let player: Int
    let sign: Int
    var id: String { "\(matchID)-\(game)-\(player)-\(sign)" }
    var url: URL {
        var c = URLComponents()
        c.scheme = "duellp"; c.host = "adjust"
        c.queryItems = [URLQueryItem(name: "match", value: matchID), URLQueryItem(name: "game", value: String(game)), URLQueryItem(name: "player", value: String(player)), URLQueryItem(name: "sign", value: String(sign))]
        return c.url!
    }
    init(matchID: String, game: Int, player: Int, sign: Int) {
        self.matchID = matchID; self.game = game; self.player = player; self.sign = sign
    }
    init?(url: URL) {
        guard url.scheme == "duellp", url.host == "adjust", let c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        func value(_ name: String) -> String? { c.queryItems?.first(where: { $0.name == name })?.value }
        guard let match = value("match"), UUID(uuidString: match) != nil,
              let game = value("game").flatMap({ Int($0) }), (1...3).contains(game),
              let player = value("player").flatMap({ Int($0) }), (0...1).contains(player),
              let sign = value("sign").flatMap({ Int($0) }), [-1, 1].contains(sign) else { return nil }
        self.init(matchID: match, game: game, player: player, sign: sign)
    }
    func delta(for text: String) -> Int? {
        guard !text.isEmpty, text.utf8.allSatisfy({ (48...57).contains($0) }), let n = Int(text), (1...999999).contains(n) else { return nil }
        return n * sign
    }
}

/// Selection is scoped to one game; a new game or match starts unselected.
struct LPSelection: Equatable {
    let matchID: String
    let game: Int
    let player: Int
    init?(matchID: String, game: Int, player: Int) {
        guard (0...1).contains(player), (1...3).contains(game) else { return nil }
        self.matchID = matchID; self.game = game; self.player = player
    }
    func player(for matchID: String, game: Int) -> Int? {
        self.matchID == matchID && self.game == game ? player : nil
    }
}
