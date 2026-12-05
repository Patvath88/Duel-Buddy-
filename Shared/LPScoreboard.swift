import SwiftUI

/// A score gets the entire width of its column. Never abbreviate or wrap it.
struct LPScore: View {
    let value: Int
    let color: Color
    let size: CGFloat

    var body: some View {
        Text(String(value))
            .font(.system(size: size, weight: .bold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.25)
            .allowsTightening(false)
            .foregroundStyle(color)
            .frame(minWidth: 0, maxWidth: .infinity)
            .accessibilityLabel("\(value) Life Points")
    }
}

/// Independently sizes the two totals, so buttons cannot squeeze the numbers.
struct LPScoreboard: View {
    let yours: Int
    let opponent: Int
    var compact = false
    var selected: Int? = nil
    var enabled = true
    var onSelect: ((Int) -> Void)? = nil

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = compact ? 8 : 12
            let width = max(0, (geometry.size.width - gap) / 2)
            HStack(spacing: gap) {
                tile(0, "YOU", yours, .cyan).frame(width: width)
                tile(1, "OPPONENT", opponent, .pink).frame(width: width)
            }
        }.frame(height: compact ? 59 : 88)
    }
    @ViewBuilder private func tile(_ player: Int, _ name: String, _ value: Int, _ color: Color) -> some View {
        if let onSelect {
            Button { onSelect(player) } label: {
                LPPlayerTile(name: name, value: value, color: color, compact: compact, selected: selected == player)
            }.buttonStyle(.plain).disabled(!enabled)
                .accessibilityAddTraits(selected == player ? .isSelected : [])
        } else {
            LPPlayerTile(name: name, value: value, color: color, compact: compact, selected: selected == player)
        }
    }
}

struct LPPlayerTile: View {
    let name: String
    let value: Int
    let color: Color
    var compact = false
    var selected = false
    var body: some View {
        VStack(spacing: compact ? 2 : 5) {
            Text(name).font(.system(size: compact ? 10 : 12, weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(color)
            LPScore(value: value, color: color, size: compact ? 28 : 40)
        }.padding(.horizontal, compact ? 4 : 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.opacity(selected ? 0.24 : 0.07), in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(selected ? color : Color.clear, lineWidth: 2) }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
            .accessibilityValue(selected ? "Selected" : "Not selected")
    }
}
