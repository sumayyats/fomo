// Opening animation, then the Create account screen. NOT compiled yet: treat as a starting point.
// Background: a real MapKit map at low opacity (about 0.35) behind both splash and form.
import SwiftUI

struct WelcomeSplash: View {
    var onFinished: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false
    @State private var firstY: CGFloat = -90
    @State private var secondY: CGFloat = -90
    @State private var firstShown = false
    @State private var secondShown = false
    @State private var tilt: Double = 0   // negative = left side dips, positive = right side dips

    var body: some View {
        // Replace LetterF / LetterO / LetterM with shapes from the logo paths in design/logo-light.svg
        // (without the two dots). Only the "m" rotates.
        HStack(alignment: .bottom, spacing: 4) {
            Text("fo")
            Text("m")
                .rotationEffect(.degrees(tilt))
                .overlay(alignment: .top) {
                    HStack(spacing: 14) {
                        Circle().fill(Color(red: 0.87, green: 0.61, blue: 0.54)).frame(width: 18)
                            .offset(y: firstY).opacity(firstShown ? 1 : 0)
                        Circle().fill(Color(red: 0.66, green: 0.72, blue: 0.40)).frame(width: 18)
                            .offset(y: secondY).opacity(secondShown ? 1 : 0)
                    }
                }
            Text("o")
        }
        .font(.system(size: 84, weight: .bold, design: .rounded))
        .scaleEffect(popped ? 1 : 0.4)
        .opacity(popped ? 1 : 0)
        .task { await play() }
        .accessibilityLabel("fomo")
    }

    private func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1_000_000_000)) }

    private func bounce(_ y: Binding<CGFloat>, tiltTo angle: Double) async {
        withAnimation(.easeIn(duration: 0.40)) { y.wrappedValue = 4 }
        await wait(0.40)
        withAnimation(.easeOut(duration: 0.14)) { y.wrappedValue = 9; tilt = angle }
        await wait(0.14)
        withAnimation(.easeOut(duration: 0.26)) { y.wrappedValue = -17; tilt = angle * 0.4 }
        await wait(0.26)
        withAnimation(.easeIn(duration: 0.22)) { y.wrappedValue = 0 }
    }

    @MainActor private func play() async {
        if reduceMotion { onFinished(); return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { popped = true }
        await wait(0.38)
        firstShown = true
        await bounce($firstY, tiltTo: -13)          // left side dips
        await wait(0.05)
        secondShown = true
        await bounce($secondY, tiltTo: 13)          // right side dips
        for angle in [-7.0, 4.0, -2.0, 0.0] {       // finds its balance
            withAnimation(.easeInOut(duration: 0.19)) { tilt = angle }
            await wait(0.19)
        }
        await wait(0.3)
        onFinished()                                // crossfade to Create account (0.45s)
    }
}
