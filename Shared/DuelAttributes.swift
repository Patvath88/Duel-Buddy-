import ActivityKit
import Foundation
struct DuelAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var yours: Int; var opponent: Int; var game: Int; var wins: Int; var losses: Int; var deadline: Date?; var canUndo: Bool? = nil; var canAdjust: Bool? = nil; var selectedPlayer: Int? = nil
    }
    var matchID: String
}
