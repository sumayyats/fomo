import SwiftUI

/// Polaroid photo "develops" from washed out to full colour.
struct Develop: ViewModifier {
    @State private var done = false
    func body(content: Content) -> some View {
        content
            .saturation(done ? 1 : 0)
            .brightness(done ? 0 : 0.6)
            .onAppear { withAnimation(.easeOut(duration: 1.6)) { done = true } }
    }
}

/// Generic entrance: starts offset and scaled, then settles.
struct Entrance: ViewModifier {
    var offset: CGSize = .zero
    var scale: CGFloat = 1
    var animation: Animation
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : scale)
            .offset(shown ? .zero : offset)
            .opacity(shown ? 1 : 0)
            .onAppear { withAnimation(animation) { shown = true } }
    }
}

extension View {
    func develops() -> some View { modifier(Develop()) }
    /// Card and sheet rising from below.
    func risesIn() -> some View { modifier(Entrance(offset: CGSize(width: 0, height: 60), animation: .easeOut(duration: 0.5))) }
    /// Badges and stickers.
    func popsIn(delay: Double = 0) -> some View { modifier(Entrance(scale: 0.3, animation: .spring(response: 0.45, dampingFraction: 0.6).delay(delay))) }
    /// Plus-menu tiles, delays 0, 0.04, 0.08.
    func springsFromMenu(delay: Double) -> some View { modifier(Entrance(offset: CGSize(width: 30, height: 40), scale: 0.4, animation: .timingCurve(0.3, 1.5, 0.5, 1, duration: 0.45).delay(delay))) }
    /// A newly added event landing on the map.
    func landsOnMap() -> some View { modifier(Entrance(offset: CGSize(width: 0, height: -90), scale: 1.5, animation: .timingCurve(0.3, 1.5, 0.5, 1, duration: 0.8).delay(0.3))) }
}
