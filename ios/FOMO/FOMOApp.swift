import SwiftUI
import CoreText

@main
struct FOMOApp: App {
    init() {
        #if DEBUG
        if CommandLine.arguments.contains("--replay-onboarding") {
            UserDefaults.standard.removeObject(forKey: "fomo.onboarding.complete")
        }
        #endif
        for name in ["Urbanist", "DMSans", "Caveat"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        if let face = UIFont(name: "DMSans-9ptRegular", size: 14) {
            let scaled = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: face)
            for state: UIControl.State in [.normal, .selected] {
                UISegmentedControl.appearance().setTitleTextAttributes([.font: scaled], for: state)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
