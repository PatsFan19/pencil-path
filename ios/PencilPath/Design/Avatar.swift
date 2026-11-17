import SwiftUI

/// Built-in avatar drawings: an SF Symbol on a colored circle. No photos, nothing downloaded.
/// Every symbol here exists on iOS 14, so all avatars draw on iOS 15.
enum Avatars {
    struct Item: Identifiable {
        let id: String
        let symbol: String
        let name: String
        let color: Color
    }

    static let all: [Item] = [
        Item(id: "bunny", symbol: "hare.fill", name: "Bunny", color: Color(UIColor(hex: 0xE8875B))),
        Item(id: "turtle", symbol: "tortoise.fill", name: "Turtle", color: Color(UIColor(hex: 0x4FA36C))),
        Item(id: "ladybug", symbol: "ladybug.fill", name: "Ladybug", color: Color(UIColor(hex: 0xD9534F))),
        Item(id: "ant", symbol: "ant.fill", name: "Ant", color: Color(UIColor(hex: 0x8E6BBF))),
        Item(id: "paw", symbol: "pawprint.fill", name: "Paw print", color: Color(UIColor(hex: 0xB07B4F))),
        Item(id: "leaf", symbol: "leaf.fill", name: "Leaf", color: Color(UIColor(hex: 0x3E9E8F))),
        Item(id: "sun", symbol: "sun.max.fill", name: "Sun", color: Color(UIColor(hex: 0xE0A400))),
        Item(id: "moon", symbol: "moon.stars.fill", name: "Moon and stars", color: Color(UIColor(hex: 0x4A6FB5))),
        Item(id: "plane", symbol: "paperplane.fill", name: "Paper plane", color: Color(UIColor(hex: 0x2F8FC9))),
        Item(id: "star", symbol: "star.fill", name: "Star", color: Color(UIColor(hex: 0xD46FA0))),
    ]

    static func item(_ id: String) -> Item { all.first { $0.id == id } ?? all[0] }
}

struct AvatarView: View {
    let id: String
    var size: CGFloat = 56

    var body: some View {
        let item = Avatars.item(id)
        Image(systemName: item.symbol)
            .resizable()
            .scaledToFit()
            .padding(size * 0.22)
            .foregroundColor(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(item.color))
            .accessibilityLabel(item.name)
    }
}
