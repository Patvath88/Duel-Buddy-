import Foundation
var game = Game()
assert(game.life == [8000,8000]); game.adjust(0,-2350); assert(game.life == [5650,8000]); game.half(0); assert(game.life[0] == 2825); game.undo(); assert(game.life[0] == 5650); game.adjust(1,-9000); assert(game.life[1] == 0); game.undo(); assert(game.life[1] == 8000); game.adjust(3,500); assert(game.life == [5650,8000]); game.adjust(0,Int.max); assert(game.life[0] == 999999)
var match = Match(); match.roll = .won; match.current.outcome = .win; match.games.append(Game()); match.current.outcome = .win; assert(match.suggestedOutcome == .win); match.opponent = "Test deck"; match.notes = "Practice sequencing"; match.tags = ["Sequencing"]; match.outcome = .win
let db = Database(active:nil,matches:[match]); let encoded = try JSONEncoder().encode(db); let decoded = try JSONDecoder().decode(Database.self,from:encoded); assert(decoded.matches[0].notes == match.notes); assert(decoded.matches[0].roll == .won); assert(decoded.matches[0].wins == 2)
let stats = Record([.win,.loss,.draw,.unfinished]); assert(stats.total == 3); assert(stats.rate == "33.3%"); assert(Record([]).rate == "—")
print("Core checks passed: LP adjustments, clamping, half, undo, game results, persistence and stats.")
let request = LPEntryRequest(matchID: match.id.uuidString, game: 2, player: 1, sign: -1)
assert(LPEntryRequest(url: request.url) == request)
assert(request.delta(for: "2350") == -2350)
assert(request.delta(for: "0") == nil && request.delta(for: "-100") == nil && request.delta(for: "1.5") == nil && request.delta(for: "1000000") == nil && request.delta(for: "") == nil)
let heal = LPEntryRequest(matchID: match.id.uuidString, game: 2, player: 0, sign: 1)
assert(heal.delta(for: "500") == 500)
var duel = Game(); duel.adjust(request.player, request.delta(for: "2350")!); duel.adjust(heal.player, heal.delta(for: "500")!); assert(duel.life == [8500,5650]); duel.undo(); assert(duel.life == [8000,5650]); duel.undo(); assert(duel.life == [8000,8000]); duel.undo(); assert(duel.life == [8000,8000])
assert(LPEntryRequest(url: URL(string: "duellp://adjust?match=bad&game=2&player=1&sign=-1")!) == nil)
print("Amount entry, deep links and shared undo checks passed.")
let selection = LPSelection(matchID: match.id.uuidString, game: 2, player: 1)!
assert(selection.player(for: match.id.uuidString, game: 2) == 1)
assert(selection.player(for: match.id.uuidString, game: 3) == nil)
assert(selection.player(for: UUID().uuidString, game: 2) == nil)
assert(LPSelection(matchID: match.id.uuidString, game: 2, player: 3) == nil)
let changed = LPSelection(matchID: match.id.uuidString, game: 2, player: 0)!
assert(changed.player(for: match.id.uuidString, game: 2) == 0)
print("Player selection and match/game scoping checks passed.")
