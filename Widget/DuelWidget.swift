import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

@main struct DuelWidgetBundle: WidgetBundle { var body: some Widget { DuelWidget() } }
struct DuelWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DuelAttributes.self) { context in
            VStack(spacing: 6) {
                HStack { Text("DUEL BUDDY · G\(context.state.game)").font(.caption.bold()); Spacer(); Text("\(context.state.wins)–\(context.state.losses)").font(.caption); if let end = context.state.deadline { Text(timerInterval: min(Date(),end)...end, countsDown: true).font(.caption.monospacedDigit()).frame(maxWidth: 65) } }
                HStack(spacing: 8) {
                    playerTile(0, context.attributes.matchID, context.state).frame(maxWidth: .infinity)
                    playerTile(1, context.attributes.matchID, context.state).frame(maxWidth: .infinity)
                }.frame(height: 59)
                controls(context.attributes.matchID, context.state)
            }.padding(10).activityBackgroundTint(Color(red: 0.08, green: 0.10, blue: 0.16)).activitySystemActionForegroundColor(.white).foregroundStyle(.white).widgetURL(URL(string: "duellp://duel"))
        } dynamicIsland: { c in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { playerTile(0, c.attributes.matchID, c.state).frame(height: 48) }
                DynamicIslandExpandedRegion(.trailing) { playerTile(1, c.attributes.matchID, c.state).frame(height: 48) }
                DynamicIslandExpandedRegion(.bottom) { controls(c.attributes.matchID, c.state) }
            } compactLeading: { LPScore(value: c.state.yours, color: .cyan, size: 12) } compactTrailing: { LPScore(value: c.state.opponent, color: .pink, size: 12) } minimal: { Image(systemName: "bolt.shield").foregroundStyle(.cyan) }.widgetURL(URL(string: "duellp://duel"))
        }
    }
    func playerTile(_ player: Int, _ id: String, _ state: DuelAttributes.ContentState) -> some View {
        Button(intent: SelectLPPlayerIntent(matchID: id, game: state.game, player: player)) {
            LPPlayerTile(name: player == 0 ? "YOU" : "OPPONENT", value: player == 0 ? state.yours : state.opponent, color: player == 0 ? .cyan : .pink, compact: true, selected: state.selectedPlayer == player)
        }.buttonStyle(.plain).disabled(state.canAdjust == false)
            .accessibilityAddTraits(state.selectedPlayer == player ? .isSelected : [])
    }
    func controls(_ id: String, _ state: DuelAttributes.ContentState) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 10) {
                ForEach([1,-1], id: \.self) { sign in
                    if let player = state.selectedPlayer, (0...1).contains(player), state.canAdjust != false {
                        let request = LPEntryRequest(matchID: id, game: state.game, player: player, sign: sign)
                        Link(destination: request.url) { adjustmentIcon(sign, color: player == 0 ? .cyan : .pink) }
                            .accessibilityLabel(sign == 1 ? "Add Life Points" : "Subtract Life Points")
                    } else {
                        adjustmentIcon(sign, color: .gray).opacity(0.45).accessibilityHidden(true)
                    }
                }
            }.frame(maxWidth: .infinity)
            Button(intent: UndoLPIntent(matchID: id, game: state.game)) {
                Label("Undo", systemImage: "arrow.uturn.backward").font(.caption.bold()).frame(maxWidth: .infinity)
            }.buttonStyle(.bordered).tint(.white).disabled(state.canUndo != true)
        }
    }
    func adjustmentIcon(_ sign: Int, color: Color) -> some View {
        Image(systemName: sign == 1 ? "plus" : "minus").font(.headline.bold())
            .frame(width: 70, height: 30)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
            .foregroundStyle(color)
    }
}
