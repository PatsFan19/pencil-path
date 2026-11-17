import SwiftUI

/// Wrapping row of views (for tap-the-word questions). iOS 15 has no `Layout` protocol, so this uses
/// the alignment-guide technique: each child is offset to the next free spot, wrapping when a row is full.
struct FlowLayout<Content: View>: View {
    let count: Int
    var spacing: CGFloat = 8
    let content: (Int) -> Content

    @State private var height: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            layout(width: geo.size.width)
        }
        .frame(height: height)
    }

    private func layout(width available: CGFloat) -> some View {
        var x: CGFloat = 0
        var y: CGFloat = 0
        return ZStack(alignment: .topLeading) {
            ForEach(0..<count, id: \.self) { i in
                content(i)
                    .padding(.trailing, spacing)
                    .padding(.bottom, spacing)
                    .alignmentGuide(.leading) { d in
                        if abs(x - d.width) > available { x = 0; y -= d.height }
                        let result = x
                        x = (i == count - 1) ? 0 : x - d.width
                        return result
                    }
                    .alignmentGuide(.top) { _ in
                        let result = y
                        if i == count - 1 { y = 0 }
                        return result
                    }
            }
        }
        .background(GeometryReader { g in Color.clear.preference(key: FlowHeightKey.self, value: g.size.height) })
        .onPreferenceChange(FlowHeightKey.self) { height = $0 }
    }
}

private struct FlowHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
