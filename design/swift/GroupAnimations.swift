import SwiftUI

/// Expanding rings while we look for a group, and the pulse around the meeting zone.
struct PulseRing: View {
    var delay: Double = 0
    var duration: Double = 2.4
    var from: CGFloat = 0.4
    var to: CGFloat = 1.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animate = false

    var body: some View {
        Circle()
            .stroke(Color.fomoAccent, lineWidth: 2)
            .scaleEffect(animate ? to : from)
            .opacity(reduceMotion ? 0 : (animate ? 0 : 0.9))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: duration).repeatForever(autoreverses: false).delay(delay)) { animate = true }
            }
    }
}
// Finding screen: three PulseRing at delays 0, 0.8, 1.6
// Meeting zone:   PulseRing(duration: 2, from: 0.85, to: 1.35)

/// A person "joins" after a delay (1.8s for the second, 3.6s for the third).
struct JoinAfter: ViewModifier {
    let seconds: Double
    @State private var joined = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(joined ? 1 : 0.2)
            .opacity(joined ? 1 : 0)
            .task {
                try? await Task.sleep(for: .seconds(seconds))
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { joined = true }
            }
    }
}

/// Someone walking towards the meeting spot.
struct WalkIn: ViewModifier {
    var from = CGSize(width: 50, height: 60)
    @State private var arrived = false
    func body(content: Content) -> some View {
        content
            .offset(arrived ? .zero : from)
            .onAppear { withAnimation(.easeOut(duration: 4)) { arrived = true } }
    }
}
