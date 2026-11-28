import SwiftUI

/// Wrapping row of small views (tap-the-word tokens, choice chips, stat chips, grade buttons).
/// iOS 15 has no `Layout` protocol, so this measures each item's natural size and the available width
/// with preferences, then places items with plain arithmetic: left to right, wrapping when a row is full.
/// Items keep their natural size, so use it for short items like words and chips.
struct FlowLayout<Content: View>: View {
    let count: Int
    var spacing: CGFloat = 8
    let content: (Int) -> Content

    @State private var sizes: [Int: CGSize] = [:]
    @State private var width: CGFloat = 0

    var body: some View {
        let arrangement = FlowLayout.arrange(sizes: (0..<count).map { sizes[$0] ?? .zero }, width: width, spacing: spacing)
        ZStack(alignment: .topLeading) {
            // Measures the width the layout may use.
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: 0)
                .background(GeometryReader { g in Color.clear.preference(key: FlowWidthKey.self, value: g.size.width) })
            ForEach(0..<count, id: \.self) { i in
                content(i)
                    .fixedSize()
                    .background(GeometryReader { g in Color.clear.preference(key: FlowSizesKey.self, value: [i: g.size]) })
                    .alignmentGuide(.leading) { _ in -arrangement.points[i].x }
                    .alignmentGuide(.top) { _ in -arrangement.points[i].y }
            }
        }
        .frame(height: arrangement.height, alignment: .topLeading)
        .onPreferenceChange(FlowWidthKey.self) { width = $0 }
        .onPreferenceChange(FlowSizesKey.self) { sizes = $0 }
    }

    /// Positions for items of the given sizes in rows no wider than `width`. Pure, so it's easy to test.
    static func arrange(sizes: [CGSize], width: CGFloat, spacing: CGFloat) -> (points: [CGPoint], height: CGFloat) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for size in sizes {
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (points, sizes.isEmpty ? 0 : y + rowHeight)
    }
}

private struct FlowWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

private struct FlowSizesKey: PreferenceKey {
    static var defaultValue: [Int: CGSize] = [:]
    static func reduce(value: inout [Int: CGSize], nextValue: () -> [Int: CGSize]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}
