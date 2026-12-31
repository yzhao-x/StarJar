import SwiftUI

struct HabitColorPreset: Identifiable, Hashable {
    let hex: String
    let name: String

    var id: String { hex }
    var color: Color { Color(hex: hex) }

    static let all: [HabitColorPreset] = [
        HabitColorPreset(hex: "#4A9D7C", name: "松林绿"),
        HabitColorPreset(hex: "#4F7CAC", name: "石板蓝"),
        HabitColorPreset(hex: "#D98A3C", name: "暖琥珀"),
        HabitColorPreset(hex: "#C96A5B", name: "陶土橘"),
        HabitColorPreset(hex: "#8471B5", name: "暮色紫"),
        HabitColorPreset(hex: "#3E8E9E", name: "海雾青"),
        HabitColorPreset(hex: "#7C9456", name: "苔藓青"),
        HabitColorPreset(hex: "#BA6E87", name: "烟粉玫")
    ]
}

extension Color {
    init(hex: String) {
        let sanitized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var rgbValue: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&rgbValue)

        let red, green, blue, alpha: Double
        switch sanitized.count {
        case 6:
            red = Double((rgbValue & 0xFF0000) >> 16) / 255.0
            green = Double((rgbValue & 0x00FF00) >> 8) / 255.0
            blue = Double(rgbValue & 0x0000FF) / 255.0
            alpha = 1.0
        case 8:
            red = Double((rgbValue & 0xFF000000) >> 24) / 255.0
            green = Double((rgbValue & 0x00FF0000) >> 16) / 255.0
            blue = Double((rgbValue & 0x0000FF00) >> 8) / 255.0
            alpha = Double(rgbValue & 0x000000FF) / 255.0
        default:
            red = 0.29
            green = 0.616
            blue = 0.486
            alpha = 1.0
        }

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    /// 严格按照当天实际记录次数决定色块深浅，不与保底目标挂钩，0 次保持中性留白。
    func heatmapTileColor(for count: Int, colorScheme: ColorScheme) -> Color {
        switch count {
        case ...0:
            return colorScheme == .dark
                ? Color.white.opacity(0.08)
                : Color.black.opacity(0.055)
        case 1:
            return self.opacity(colorScheme == .dark ? 0.46 : 0.36)
        case 2:
            return self.opacity(colorScheme == .dark ? 0.74 : 0.68)
        default:
            return self.opacity(1.0)
        }
    }
}
