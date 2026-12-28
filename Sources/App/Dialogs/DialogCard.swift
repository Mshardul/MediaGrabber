import SwiftUI

struct DialogCard<Content: View, Buttons: View>: View {
    private let title: String
    private let mark: IconKind
    private let isBodyFlush: Bool
    private let onClose: (() -> Void)?
    private let content: Content
    private let buttons: Buttons

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    init(
        title: String,
        mark: IconKind,
        isBodyFlush: Bool = false,
        onClose: (() -> Void)?,
        @ViewBuilder content: () -> Content,
        @ViewBuilder buttons: () -> Buttons
    ) {
        self.title = title
        self.mark = mark
        self.isBodyFlush = isBodyFlush
        self.onClose = onClose
        self.content = content()
        self.buttons = buttons()
    }

    var body: some View {
        GeometryReader { window in
            ZStack {
                theme.palette.ground.opacity(0.6)

                card
                    .frame(width: DialogWidth.points(forWindowWidth: window.size.width))
                    .padding(.vertical, Spacing.s6)
                    .scaleEffect(shown || reduceMotion ? 1 : 0.96)
                    .opacity(shown || reduceMotion ? 1 : 0)
            }
            .frame(width: window.size.width, height: window.size.height)
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.16)) { shown = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onExitCommand(perform: onClose)
    }

    private var card: some View {
        VStack(spacing: 0) {
            header
            hairline
            // A tall body scrolls so the header and buttons stay in the window.
            ViewThatFits(in: .vertical) {
                bodyBand
                ScrollView { bodyBand }
            }
            if Buttons.self != EmptyView.self {
                hairline
                HStack(spacing: Spacing.s2) {
                    Spacer(minLength: 0)
                    buttons
                }
                .padding(.horizontal, Spacing.s5)
                .padding(.vertical, Spacing.s3)
            }
        }
        .background(theme.palette.panelSolid, in: cardShape)
        .overlay(cardShape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
        .cardElevation(theme: theme)
    }

    private var header: some View {
        HStack(spacing: Spacing.s3) {
            Icon(mark, size: .head)
            Text(title)
                .textRole(.dialogTitle)
                .foregroundStyle(theme.palette.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onClose {
                Button(action: onClose) { Icon(.close) }
                    .appButton(.standard, height: .compact, width: .square)
                    .keyboardShortcut(.cancelAction)
                    .help("Close")
                    .accessibilityLabel("Close")
            }
        }
        .frame(minHeight: ControlSize.compactHeight)
        .padding(.horizontal, Spacing.s5)
        .padding(.vertical, Spacing.s3)
    }

    private var bodyBand: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, isBodyFlush ? 0 : Spacing.s5)
        .padding(.vertical, isBodyFlush ? 0 : Spacing.s4)
    }

    private var hairline: some View {
        Rectangle()
            .fill(theme.palette.hair)
            .frame(height: theme.hairlineWidth)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.cardRadius)
    }
}
