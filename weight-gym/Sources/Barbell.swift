import SwiftUI

/// One plate for each gym visit this month, colored by week.
struct Barbell: View {
    /// Nil when the visits aren't known.
    let groups: [GymStats.PlateGroup]?
    let calendar: Calendar
    let monthName: String
    let width: CGFloat
    let plateHeight: CGFloat
    let fullColor: Bool

    static let labelHeight: CGFloat = 24
    private static let start: CGFloat = 48
    private static let colors: [Color] = [
        Color(hex: 0xE5484D), Color(hex: 0x3E7BFA), Color(hex: 0xF2C230),
        Color(hex: 0x34B36A), Color(hex: 0xE8EAEE), Color(hex: 0xF28C3A),
    ]

    private struct Slot {
        let group: GymStats.PlateGroup
        let x: CGFloat
        let label: String
    }

    /// Plates get thinner until the whole month fits on the bar.
    private var layout: (slots: [Slot], plate: CGFloat, gap: CGFloat) {
        var plate: CGFloat = 16
        while true {
            let gap = plate * 0.19
            var x = Self.start
            var slots: [Slot] = []
            for (index, group) in (groups ?? []).enumerated() {
                let day = calendar.component(.day, from: group.firstDay)
                slots.append(Slot(group: group, x: x, label: index == 0 ? "\(monthName) \(day)" : "\(day)"))
                let plates = CGFloat(group.visits) * (plate + gap) - gap
                x += max(plates, index == 0 ? 40 : 18) + 13
            }
            if x - 13 <= width - 26 || plate <= 3 { return (slots, plate, gap) }
            plate -= 0.5
        }
    }

    var body: some View {
        let layout = layout
        let middle = plateHeight / 2
        ZStack(alignment: .topLeading) {
            Rectangle().fill(Color(hex: 0x8B919D)).opacity(fullColor ? 1 : 0.4)
                .frame(width: width - 16, height: 10)
                .offset(y: middle - 5)
            RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xC3C8D1))
                .frame(width: 11, height: 34)
                .offset(x: 30, y: middle - 17)
            ForEach(layout.slots, id: \.group.week) { slot in
                HStack(spacing: layout.gap) {
                    ForEach(0..<slot.group.visits, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: min(5, layout.plate / 3))
                            .fill(Self.colors[slot.group.week % Self.colors.count])
                            .frame(width: layout.plate, height: plateHeight)
                    }
                }
                // Colors are lost on a tinted Home Screen; keep weeks apart.
                .opacity(fullColor || slot.group.week.isMultiple(of: 2) ? 1 : 0.6)
                .offset(x: slot.x)
                Text(slot.label)
                    .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                    .fixedSize()
                    .offset(x: slot.x, y: plateHeight + 7)
            }
            if let groups, groups.isEmpty {
                Text("No gym visits yet in \(monthName)")
                    .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                    .offset(x: Self.start, y: plateHeight + 7)
            }
        }
        .frame(width: width, height: plateHeight + Self.labelHeight, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(groups == nil)
        .accessibilityLabel("\((groups ?? []).reduce(0) { $0 + $1.visits }) gym visits in \(monthName)")
    }
}
