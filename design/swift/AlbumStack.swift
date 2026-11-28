import SwiftUI

/// Stacked album cards. Tap a strip to bring it to the front, tap the front card to open it.
/// Use it three times: years, then months, then days.
struct AlbumStack<Item: Identifiable, Card: View>: View {
    let items: [Item]
    let onOpen: (Item) -> Void
    @ViewBuilder let card: (Item) -> Card

    @State private var frontID: Item.ID?
    private let strip: CGFloat = 54

    private func slot(of item: Item) -> Int {
        let front = frontID ?? items.last?.id
        if item.id == front { return items.count - 1 }
        let others = items.filter { $0.id != front }
        return others.firstIndex { $0.id == item.id } ?? 0
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                ForEach(items) { item in
                    let position = slot(of: item)
                    card(item)
                        .frame(height: max(geo.size.height - CGFloat(position) * strip, 0))
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .shadow(color: .black.opacity(0.14), radius: 9, y: -4)
                        .offset(y: CGFloat(position) * strip)
                        .zIndex(Double(position))
                        .onTapGesture {
                            if item.id == (frontID ?? items.last?.id) {
                                onOpen(item)
                            } else {
                                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45)) { frontID = item.id }
                            }
                        }
                }
            }
        }
        .transition(.asymmetric(insertion: .offset(y: 80).combined(with: .opacity), removal: .opacity))
    }
}
