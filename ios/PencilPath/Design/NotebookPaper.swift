import SwiftUI

/// Ruled notebook paper with a red margin line, drawn with Canvas (cheap on older devices).
struct NotebookPaper<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let content: Content

    init(@ViewBuilder content: () -> Content) { self.content = content() }

    private var marginX: CGFloat { sizeClass == .compact ? 18 : 38 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, marginX + 16)
            .padding(.trailing, sizeClass == .compact ? 14 : 20)
            .padding(.vertical, 22)
            .background(
                Canvas { ctx, size in
                    var y: CGFloat = 35
                    while y < size.height {
                        ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(Theme.rule))
                        y += 36
                    }
                    ctx.fill(Path(CGRect(x: marginX, y: 0, width: 2, height: size.height)), with: .color(Theme.margin))
                }
                .background(Theme.paper)
                .accessibilityHidden(true)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Theme.rule, radius: 0, x: 0, y: 2)
    }
}

/// A light pop-in for new cards. Skipped with Reduce Motion.
struct PopIn: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.97)
            .opacity(shown || reduceMotion ? 1 : 0.6)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 0.3)) { shown = true }
            }
    }
}

extension View {
    func popIn() -> some View { modifier(PopIn()) }
}
