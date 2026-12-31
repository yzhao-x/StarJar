import SwiftUI

struct SymbolIconPicker: View {
    @Binding var selectedIcon: String
    let accentColor: Color

    static let curatedSymbols: [String] = [
        "headphones", "book.closed", "figure.flexibility", "figure.walk",
        "figure.run", "dumbbell", "guitars", "pianokeys",
        "pencil.and.scribble", "paintbrush", "camera", "cup.and.saucer",
        "leaf", "flame", "sparkles", "sun.max",
        "moon.stars", "brain.head.profile", "heart", "drop",
        "bicycle", "music.note", "laptopcomputer", "star.fill"
    ]

    private let columns = [GridItem(.adaptive(minimum: 42), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Self.curatedSymbols, id: \.self) { symbol in
                let isSelected = selectedIcon == symbol
                Button {
                    selectedIcon = symbol
                    FeedbackService.subtleTap()
                } label: {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(isSelected ? .white : .primary)
                        .frame(width: 42, height: 42)
                        .background {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isSelected ? accentColor : AppTheme.subtleFill)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(symbol)
            }
        }
        .padding(.vertical, 4)
    }
}
