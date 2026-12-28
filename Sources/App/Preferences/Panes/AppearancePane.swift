import GrabberKit
import SwiftUI

struct AppearancePane: View {
    static let swatchHeight = ControlSize.compactHeight

    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.appearance) {
            PrefGroup {
                PrefRow("Theme", icon: .theme) {
                    SkinnedSegment(
                        "Theme",
                        options: [ThemeKind.aurora, .tapeDeck],
                        selection: $prefs.theme
                    ) { $0 == .aurora ? "Aurora" : "Tape Deck" }
                }
                PrefRow("Palette", icon: .palette) {
                    HStack(spacing: Spacing.s3) {
                        ForEach(palettes(for: prefs.theme), id: \.self) { kind in
                            swatch(kind, selected: kind == prefs.palette) {
                                prefs.palette = kind
                            }
                        }
                    }
                }
            }
        }
        .onChange(of: prefs.theme) { _, new in
            prefs.palette = defaultPalette(for: new)
        }
    }

    private func palettes(for theme: ThemeKind) -> [PaletteKind] {
        switch theme {
        case .aurora: [.auroraMintIris, .auroraLimeForest, .auroraMagentaViolet]
        case .tapeDeck: [.tapeDeckA, .tapeDeckB, .tapeDeckC]
        }
    }

    private func defaultPalette(for theme: ThemeKind) -> PaletteKind {
        switch theme {
        case .aurora: .auroraMintIris
        case .tapeDeck: .tapeDeckA
        }
    }

    private func displayName(_ kind: PaletteKind) -> String {
        switch kind {
        case .auroraMintIris: "Mint & Iris"
        case .auroraLimeForest: "Lime & Forest"
        case .auroraMagentaViolet: "Magenta & Violet"
        case .tapeDeckA: "Teal & Rust"
        case .tapeDeckB: "Plum & Blush"
        case .tapeDeckC: "Navy & Aqua"
        }
    }

    private func swatch(
        _ kind: PaletteKind,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let tokens = palette(for: kind)
        return Button(action: action) {
            HStack(spacing: 0) {
                tokens.accent
                tokens.accent2
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.swatchHeight)
            .clipShape(RoundedRectangle(cornerRadius: theme.chipRadius))
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: theme.chipRadius)
                        .stroke(theme.palette.accentInk, lineWidth: 2)
                        .padding(-3)
                }
            }
        }
        .chipButton()
        .help(displayName(kind))
        .accessibilityLabel(displayName(kind))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
