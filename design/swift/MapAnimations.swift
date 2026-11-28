import SwiftUI

/// Stickers pop in one after another, then float gently.
struct PinPopAndBob: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var up = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.3)
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: up ? -5 : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.6).delay(0.12 * Double(index + 1))) { shown = true }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { up = true }
            }
    }
}

private struct GrowFromPin: ViewModifier {
    let active: Bool
    let anchor: UnitPoint
    func body(content: Content) -> some View {
        content
            .scaleEffect(active ? 0.12 : 1, anchor: anchor)
            .rotationEffect(.degrees(active ? -14 : 0), anchor: anchor)
            .opacity(active ? 0 : 1)
    }
}

private struct FlipY: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(active ? -80 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .scaleEffect(active ? 0.9 : 1)
            .opacity(active ? 0.2 : 1)
    }
}

extension AnyTransition {
    /// Photo card grows out of the tapped pin. `anchor` is the pin position inside the card's frame (0...1).
    static func growFromPin(_ anchor: UnitPoint) -> AnyTransition {
        .modifier(active: GrowFromPin(active: true, anchor: anchor), identity: GrowFromPin(active: false, anchor: anchor))
    }
    /// Event details flip in over the photo card.
    static var flipIn: AnyTransition {
        .modifier(active: FlipY(active: true), identity: FlipY(active: false))
    }
}

extension Animation {
    static let fomoGrow = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.5)
    static let fomoFlip = Animation.easeOut(duration: 0.45)
}

// Usage:
// if let event = selected {
//     PhotoCard(event: event)
//         .transition(.growFromPin(UnitPoint(x: pin.x / cardWidth, y: pin.y / cardHeight)))
// }
// withAnimation(.fomoGrow) { selected = event }
