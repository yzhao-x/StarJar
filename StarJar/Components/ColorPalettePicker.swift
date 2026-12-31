import SwiftUI

struct ColorPalettePicker: View {
    @Binding var selectedHex: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(HabitColorPreset.all) { preset in
                let isSelected = selectedHex.caseInsensitiveCompare(preset.hex) == .orderedSame
                Button {
                    selectedHex = preset.hex
                    FeedbackService.subtleTap()
                } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(preset.color)
                                .frame(width: 34, height: 34)

                            if isSelected {
                                Circle()
                                    .strokeBorder(preset.color, lineWidth: 2.5)
                                    .frame(width: 44, height: 44)
                                Image(systemName: "checkmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(height: 44)

                        Text(preset.name)
                            .font(.caption2)
                            .foregroundStyle(isSelected ? .primary : .secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
