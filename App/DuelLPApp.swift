import SwiftUI

@main struct DuelLPApp: App {
    @StateObject private var store = Store.shared
    @State private var tab = 0
    @State private var entry: LPEntryRequest?
    var body: some Scene { WindowGroup {
        TabView(selection: $tab) {
            NavigationStack { DuelView(entry: $entry) }.tabItem { Label("Duel", systemImage: "bolt.shield") }.tag(0)
            NavigationStack { HistoryView() }.tabItem { Label("History", systemImage: "clock.arrow.circlepath") }.tag(1)
            NavigationStack { StatsView() }.tabItem { Label("Stats", systemImage: "chart.bar.xaxis") }.tag(2)
        }.environmentObject(store).tint(.cyan).preferredColorScheme(.dark).onOpenURL { url in
            tab = 0
            if let request = LPEntryRequest(url: url), store.canEdit(request) {
                store.selectPlayer(request.player, matchID: request.matchID, game: request.game)
                entry = request
            }
        }
        .sheet(item: $entry) { request in
            LPAmountView(request: request).environmentObject(store)
                .presentationDetents([.medium, .large])
        }
    } }
}

struct DuelView: View {
    @EnvironmentObject var store: Store
    @Binding var entry: LPEntryRequest?
    @State private var minutes = "50"
    @State private var finalResult: Outcome = .unfinished
    @State private var showingFinish = false
    @FocusState private var keyboard: Bool
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let m = store.data.active {
                    HStack { Label("GAME \(m.games.count)", systemImage: "bolt.fill").font(.caption.bold()).foregroundStyle(.cyan); Spacer(); Text("\(m.wins)–\(m.losses)").font(.title2.bold().monospacedDigit()) }
                    LPScoreboard(yours: m.current.life[0], opponent: m.current.life[1], selected: store.selectedPlayer(for: m), enabled: m.current.outcome == .unfinished) { player in
                        store.selectPlayer(player, matchID: m.id.uuidString, game: m.games.count)
                    }
                    adjustmentButtons(m)
                    Button { store.undo() } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                    }.buttonStyle(.bordered).disabled(m.current.changes.isEmpty || m.current.outcome != .unfinished)
                    GroupBox("Round timer") {
                        HStack { if let d = m.deadline { Text(timerInterval: min(Date(),d)...d, countsDown: true).font(.title2.monospacedDigit()) } else { Text("Not started").foregroundStyle(.secondary) }; Spacer(); TextField("Minutes", text: $minutes).keyboardType(.numberPad).focused($keyboard).frame(width: 60); Button("Start") { if let n = Int(minutes), (1...180).contains(n) { store.timer(n); keyboard = false } }; Button("Stop") { store.timer(0) } }
                    }
                    Button { Task { await store.startActivity() } } label: { Label("Show on Lock Screen", systemImage: "lock.iphone").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)
                    GroupBox("Match details") {
                        VStack(spacing: 10) {
                            TextField("Your deck", text: binding(\.ownDeck, default: ""))
                            TextField("Deck version (optional)", text: binding(\.version, default: ""))
                            TextField("Opponent's deck", text: binding(\.opponent, default: ""))
                            TextField("Event / round (optional)", text: binding(\.event, default: ""))
                            Picker("Die roll", selection: binding(\.roll, default: .unknown)) { ForEach(Roll.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
                            Text("Game \(m.games.count) turn order").font(.caption).foregroundStyle(.secondary)
                            Picker("Turn order", selection: Binding(get: {store.data.active?.current.turn ?? .unknown}, set: { v in store.edit { $0.current.turn = v } })) { ForEach(Turn.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
                            TextField("Game notes", text: Binding(get: {store.data.active?.current.notes ?? ""}, set: { v in store.edit { $0.current.notes = v } }), axis: .vertical).lineLimit(2...4)
                        }.textFieldStyle(.roundedBorder)
                    }
                    if m.current.outcome == .unfinished {
                        GroupBox("Record game result") { HStack { ForEach([Outcome.win,.loss,.draw]) { result in Button(result.rawValue) { store.nextGame(result) }.buttonStyle(.bordered).tint(result == .win ? .green : result == .loss ? .pink : .gray) } }.frame(maxWidth: .infinity) }
                    }
                    GroupBox("Life Point history · Game \(m.games.count)") {
                        if m.current.changes.isEmpty { Text("No adjustments yet").foregroundStyle(.secondary) }
                        ForEach(m.current.changes.reversed()) { c in HStack { Text(c.player == 0 ? "You" : "Opponent"); Spacer(); Text("\(c.before) → \(c.after)").monospacedDigit() }.font(.caption) }
                    }
                    Button("Finish match & add notes") { finalResult = m.suggestedOutcome; showingFinish = true }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                } else {
                    Image(systemName: "bolt.shield").font(.system(size: 64)).foregroundStyle(.cyan).padding(.top, 45)
                    Text("Ready to duel?").font(.largeTitle.bold())
                    Text("Start a match at 8,000 Life Points each.").foregroundStyle(.secondary)
                    Button("Start new match") { store.start() }.buttonStyle(.borderedProminent)
                }
                if !store.message.isEmpty { Text(store.message).font(.footnote).foregroundStyle(.secondary) }
            }.padding()
        }.navigationTitle("Duel Buddy").sheet(isPresented: $showingFinish) { NavigationStack { FinishView(result: finalResult) }.environmentObject(store) }
    }
    func binding<T>(_ key: WritableKeyPath<Match,T>, default fallback: T) -> Binding<T> { Binding(get: { store.data.active?[keyPath:key] ?? fallback }, set: { value in store.edit { $0[keyPath:key] = value } }) }
    func adjustmentButtons(_ match: Match) -> some View {
        let player = store.selectedPlayer(for: match)
        let enabled = player != nil && match.current.outcome == .unfinished
        return HStack(spacing: 12) {
            ForEach([1, -1], id: \.self) { sign in
                Button {
                    guard let player, enabled else { return }
                    entry = LPEntryRequest(matchID: match.id.uuidString, game: match.games.count, player: player, sign: sign)
                } label: {
                    Image(systemName: sign == 1 ? "plus" : "minus")
                        .font(.title2.weight(.semibold)).frame(width: 76, height: 44)
                }.buttonStyle(.bordered).tint(enabled ? (player == 0 ? .cyan : .pink) : .gray)
                    .disabled(!enabled)
                    .accessibilityLabel(sign == 1 ? "Add Life Points" : "Subtract Life Points")
            }
        }.frame(maxWidth: .infinity)
    }

}

struct LPAmountView: View {
    let request: LPEntryRequest
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var error = ""
    @FocusState private var focused: Bool
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("\(request.sign == 1 ? "Add to" : "Subtract from") \(request.player == 0 ? "your" : "opponent's") LP").font(.headline)
                Spacer()
                Button("Cancel") { dismiss() }
            }
            TextField("Enter amount", text: $amount)
                .font(.largeTitle.monospacedDigit()).textFieldStyle(.roundedBorder)
                .keyboardType(.numbersAndPunctuation).submitLabel(.done)
                .focused($focused).onSubmit { submit() }
                .accessibilityLabel("Life Point amount")
            Button(action: submit) {
                Text(request.sign == 1 ? "Add" : "Subtract")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }.buttonStyle(.borderedProminent)
                .tint(request.sign == 1 ? .green : .red)
                .disabled(request.delta(for: amount) == nil)
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.pink) }
            Spacer(minLength: 0)
        }.padding().task {
            // Wait for the sheet to present before requesting the software keyboard.
            try? await Task.sleep(nanoseconds: 250_000_000)
            if !Task.isCancelled { focused = true }
        }
    }
    private func submit() {
        guard let delta = request.delta(for: amount) else { error = "Enter a whole number from 1 to 999,999."; return }
        guard store.apply(request, delta: delta) else { error = "Could not apply this adjustment. The game may have changed or saving failed."; return }
        focused = false; dismiss()
    }
}

let noteTags = ["Misplay", "Sequencing", "Consistency", "Side decking", "Hand traps", "Matchup knowledge", "Time management", "Deck building", "Positive takeaway"]
struct FinishView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var result: Outcome
    var body: some View {
        Form {
            Section("Match result") { Picker("Outcome", selection: $result) { ForEach(Outcome.allCases) { Text($0.rawValue).tag($0) } }; Text("Record the official result, including draws and unfinished matches.").font(.caption).foregroundStyle(.secondary) }
            Section("Post-match notes") { TextEditor(text: Binding(get: {store.data.active?.notes ?? ""}, set: {v in store.edit{$0.notes = v}})).frame(minHeight:140) }
            Section("Improvement tags") { ForEach(noteTags,id:\.self) { tag in Toggle(tag,isOn: Binding(get: {store.data.active?.tags.contains(tag) ?? false},set: { on in store.edit { if on { if !$0.tags.contains(tag) {$0.tags.append(tag)} } else {$0.tags.removeAll{$0 == tag}} } })) } }
        }.navigationTitle("Finish match").toolbar { ToolbarItem(placement:.cancellationAction) { Button("Back") { dismiss() } }; ToolbarItem(placement:.confirmationAction) { Button("Save") { store.finish(result); if store.data.active == nil { dismiss() } } } }
    }
}
