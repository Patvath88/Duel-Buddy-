import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var search = ""
    @State private var exportURL: URL?
    var filtered: [Match] { store.data.matches.filter { search.isEmpty || [$0.ownDeck,$0.opponent,$0.event,$0.version,$0.notes,$0.tags.joined(separator:" ")].joined(separator:" ").localizedCaseInsensitiveContains(search) } }
    var body: some View {
        List {
            if filtered.isEmpty { ContentUnavailableView("No matches",systemImage:"list.bullet.rectangle",description:Text("Saved matches will appear here.")) }
            ForEach(filtered) { m in NavigationLink { MatchDetail(match:m) } label: { VStack(alignment:.leading,spacing:5) { HStack { Text(m.opponent.isEmpty ? "Unknown deck" : m.opponent).font(.headline); Spacer(); Text(m.outcome.rawValue).foregroundStyle(m.outcome == .win ? .green : m.outcome == .loss ? .pink : .secondary) }; Text("\(m.ownDeck) · \(m.wins)–\(m.losses) · Roll: \(m.roll.rawValue)").font(.subheadline).foregroundStyle(.secondary); Text(m.date.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(.secondary); if !m.notes.isEmpty { Text(m.notes).font(.caption).lineLimit(2) } } } }
            Section("Data backup") { Button("Prepare JSON backup") { do { exportURL = try store.backup() } catch {store.message = error.localizedDescription} }; if let url = exportURL { ShareLink(item:url) {Label("Save or share backup",systemImage:"square.and.arrow.up")} } }
        }.searchable(text:$search).navigationTitle("Match history")
    }
}
struct MatchDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var match: Match
    @State private var confirmDelete = false
    var body: some View {
        Form {
            Section("Match") { TextField("Your deck",text:$match.ownDeck); TextField("Version",text:$match.version); TextField("Opponent's deck",text:$match.opponent); TextField("Event",text:$match.event); Picker("Die roll",selection:$match.roll) { ForEach(Roll.allCases) {Text($0.rawValue).tag($0)} }; Picker("Result",selection:$match.outcome) {ForEach(Outcome.allCases){Text($0.rawValue).tag($0)}} }
            ForEach($match.games) { $g in Section("Game \((match.games.firstIndex(where:{$0.id == g.id}) ?? 0)+1)") { Picker("Turn order",selection:$g.turn) {ForEach(Turn.allCases){Text($0.rawValue).tag($0)}}; Picker("Result",selection:$g.outcome) {ForEach(Outcome.allCases){Text($0.rawValue).tag($0)}}; Text("Final LP: \(g.life[0]) – \(g.life[1])"); TextField("Notes",text:$g.notes,axis:.vertical); ForEach(g.changes) {c in Text("\(c.player == 0 ? "You" : "Opponent"): \(c.before) → \(c.after)").font(.caption)} } }
            Section("Journal") {TextEditor(text:$match.notes).frame(minHeight:120); ForEach(noteTags,id:\.self) {tag in Toggle(tag,isOn:Binding(get:{match.tags.contains(tag)},set:{on in if on {if !match.tags.contains(tag){match.tags.append(tag)}} else {match.tags.removeAll{$0 == tag}}}))} }
            Button("Delete match",role:.destructive){confirmDelete = true}
        }.navigationTitle("Edit match").toolbar {ToolbarItem(placement:.confirmationAction){Button("Save"){store.editSaved(match);dismiss()}}}.confirmationDialog("Delete this match permanently?",isPresented:$confirmDelete,titleVisibility:.visible){Button("Delete",role:.destructive){store.delete(match.id);dismiss()}}
    }
}
struct StatsView: View {
    @EnvironmentObject var store: Store
    @State private var deck = "All decks"
    @State private var version = "All versions"
    @State private var period = "All time"
    var decks: [String] { Array(Set(store.data.matches.map(\.ownDeck).filter{ !$0.isEmpty })).sorted() }
    var versions: [String] { Array(Set(store.data.matches.filter{deck == "All decks" || $0.ownDeck == deck}.map(\.version).filter{!$0.isEmpty})).sorted() }
    var matches: [Match] { store.data.matches.filter { m in (deck == "All decks" || m.ownDeck == deck) && (version == "All versions" || m.version == version) && (period == "All time" || m.date >= Calendar.current.startOfDay(for: Calendar.current.date(byAdding:.day,value:period == "7 days" ? -6 : -29,to:Date()) ?? Date())) } }
    var body: some View {
        List {
            Section("Filters") { Picker("Deck",selection:$deck){Text("All decks").tag("All decks");ForEach(decks,id:\.self){Text($0).tag($0)}}.onChange(of:deck){_,_ in version = "All versions"}; Picker("Version",selection:$version){Text("All versions").tag("All versions");ForEach(versions,id:\.self){Text($0).tag($0)}}; Picker("Period",selection:$period){ForEach(["All time","7 days","30 days"],id:\.self){Text($0).tag($0)}} }
            Section("Overview") { stat("Matches",Record(matches.map(\.outcome))); stat("Games",Record(matches.flatMap(\.games).map(\.outcome))); let w = matches.filter{$0.roll == .won}.count; let l = matches.filter{$0.roll == .lost}.count; stat("Die rolls",Record(Array(repeating:.win,count:w)+Array(repeating:.loss,count:l))); Text("\(matches.count) logged · \(matches.filter{$0.roll == .unknown}.count) roll results missing").font(.caption).foregroundStyle(.secondary) }
            Section("Match win rate by die roll") {stat("Won roll",Record(matches.filter{$0.roll == .won}.map(\.outcome)));stat("Lost roll",Record(matches.filter{$0.roll == .lost}.map(\.outcome)))}
            Section("Game win rate by turn order") {ForEach([Turn.first,.second]) {t in stat(t.rawValue,Record(matches.flatMap(\.games).filter{$0.turn == t}.map(\.outcome))) };ForEach(0..<3) {i in stat("Game \(i+1)",Record(matches.compactMap{$0.games.indices.contains(i) ? $0.games[i].outcome : nil}))} }
            Section("Matchups") {let groups = Dictionary(grouping:matches){$0.opponent.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()};ForEach(groups.keys.sorted(),id:\.self){key in if let group = groups[key] {stat(group.first?.opponent.isEmpty == false ? group.first!.opponent : "Unknown",Record(group.map(\.outcome)))}}}
            Section("Improvement journal") {ForEach(noteTags,id:\.self){tag in HStack{Text(tag);Spacer();Text("\(matches.filter{$0.tags.contains(tag)}.count)").monospacedDigit().foregroundStyle(.secondary)}}}
            Section {Text("Win rate = wins ÷ (wins + losses + draws). Unfinished results and unrecorded die rolls are excluded. Small samples can be misleading.").font(.caption).foregroundStyle(.secondary)}
        }.navigationTitle("Performance")
    }
    func stat(_ label:String,_ r:Record) -> some View { HStack{VStack(alignment:.leading){Text(label);Text("\(r.summary) W–L–D · \(r.total) recorded").font(.caption).foregroundStyle(.secondary)};Spacer();Text(r.rate).font(.headline.monospacedDigit()).foregroundStyle(.cyan)} }
}
