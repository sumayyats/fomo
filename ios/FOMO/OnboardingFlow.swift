import SwiftUI
import AuthenticationServices
import MapKit
import CoreLocation

private final class OnboardingLocation: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var message: String?
    @Published var waiting = false
    var located: ((CLLocationCoordinate2D) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func request() {
        waiting = true
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        else { locationManagerDidChangeAuthorization(manager) }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard waiting else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
        case .denied, .restricted: waiting = false; message = "Location is unavailable. Enter your area to continue."
        default: break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard waiting, let point = locations.last?.coordinate else { return }
        waiting = false
        located?(point)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        waiting = false
        message = "Couldn’t find your location. Enter your area instead."
    }
}

struct OnboardingFlow: View {
    enum Step: Int { case welcome, about, interests, style, ready }
    let editing: Bool
    let cancel: () -> Void
    let finish: (CLLocationCoordinate2D?) -> Void
    @State private var step: Step
    @State private var name: String
    @State private var school: String
    @State private var subject: String
    @State private var year: String
    @State private var situation: String
    @State private var preferences: Set<String>
    @State private var style: String
    @State private var access: Set<String>
    @State private var loggingIn = false
    @State private var areaEntry = false
    @State private var area = ""
    @State private var searching = false
    @StateObject private var location = OnboardingLocation()
    @Environment(\.accessibilityReduceMotion) private var reduced

    init(editing: Bool, cancel: @escaping () -> Void, finish: @escaping (CLLocationCoordinate2D?) -> Void) {
        self.editing = editing
        self.cancel = cancel
        self.finish = finish
        let defaults = UserDefaults.standard
        _step = State(initialValue: editing ? .about : .welcome)
        _name = State(initialValue: editing ? defaults.string(forKey:"fomo.displayName") ?? "" : "")
        _school = State(initialValue: defaults.string(forKey:"fomo.school") ?? "")
        _subject = State(initialValue: defaults.string(forKey:"fomo.subject") ?? "")
        _year = State(initialValue: defaults.string(forKey:"fomo.graduation") ?? "")
        _situation = State(initialValue: defaults.string(forKey:"fomo.situation") ?? "")
        _preferences = State(initialValue: Set((defaults.string(forKey:"fomo.onboarding.interests") ?? "").split(separator:",").map(String.init)))
        _style = State(initialValue: defaults.string(forKey:"fomo.style") ?? "Going solo")
        _access = State(initialValue: Set(defaults.stringArray(forKey:"fomo.accessNeeds") ?? []))
    }

    var body: some View {
        Group {
            if step == .welcome {
                DemoAccountForm(login: $loggingIn) {
                    if loggingIn { finish(nil) } else { go(.about) }
                }
            } else { onboardingSteps }
        }.buttonStyle(.plain).foregroundStyle(Color.fomoText)
    }

    private var onboardingSteps: some View {
        VStack(spacing:0) {
            Group {
                HStack(spacing:8) {
                    Button { back() } label: { Image(systemName:"chevron.left").frame(width:44,height:44).background(Brand.paper,in:.circle) }.accessibilityLabel("Back")
                    ForEach(1...4,id:\.self) { index in
                        Capsule().fill(index <= step.rawValue ? Color.fomoAccent : Color.fomoBorder).frame(height:7)
                    }
                }.padding(.horizontal,20).padding(.bottom,10)
            }
            GeometryReader { bounds in
                ScrollView {
                    VStack(alignment:.leading,spacing:14) {
                        switch step {
                        case .welcome: EmptyView()
                        case .about: about
                        case .interests: interests
                        case .style: attendance
                        case .ready: ready(height:bounds.size.height)
                        }
                    }.padding(.horizontal,20).frame(maxWidth:540).frame(maxWidth:.infinity)
                }.scrollDismissesKeyboard(.interactively)
            }
            VStack(spacing:3) {
                Button(action:advance) {
                    Text(primaryTitle).font(Brand.body(16).weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth:.infinity,minHeight:52).background(Color.fomoBrand,in:.capsule)
                }.disabled(location.waiting || searching)
                if step == .about || step == .ready {
                    Button(step == .about ? "Skip for now" : "Enter my area instead") {
                        switch step {
                        case .about: go(.interests)
                        default: location.waiting = false; areaEntry = true
                        }
                    }.frame(maxWidth:.infinity,minHeight:42).font(Brand.body(15).weight(.semibold))
                }
            }.padding(.horizontal,20).padding(.vertical,7)
        }.buttonStyle(.plain).background(Brand.ground).foregroundStyle(Color.fomoText)
        .sheet(isPresented:$areaEntry) {
            VStack(alignment:.leading,spacing:16) {
                Text("Enter your area").font(Brand.title(26))
                TextField("London area or postcode",text:$area).textFieldStyle(.roundedBorder)
                if let message = location.message { Text(message).font(Brand.body(13)) }
                Button(searching ? "Finding area…" : "Show events on the map") { Task { await findArea() } }
                    .buttonStyle(FilledPill()).disabled(searching || area.trimmingCharacters(in:.whitespaces).isEmpty)
                Button("Use central London") { areaEntry = false; save(nil) }
            }.padding(22).presentationDetents([.medium]).font(Brand.body(16))
        }
    }

    private var primaryTitle:String {
        switch step { case .ready: location.waiting ? "Finding your location…" : "Allow location"; default: "Continue" }
    }
    private func go(_ next:Step) { withAnimation(reduced ? nil : .easeInOut(duration:0.2)) { step = next } }
    private func back() {
        if editing && step == .about { cancel() }
        else if let previous = Step(rawValue:step.rawValue - 1) { go(previous) }
    }
    private func advance() {
        switch step {
        case .welcome: go(.about)
        case .about: go(.interests)
        case .interests: if editing { save(nil) } else { go(.style) }
        case .style: go(.ready)
        case .ready: location.located = { save($0) }; location.request()
        }
    }
    private func save(_ point:CLLocationCoordinate2D?) {
        let d = UserDefaults.standard
        for (key,value) in [("fomo.displayName",name),("fomo.school",school),("fomo.subject",subject),("fomo.graduation",year),("fomo.situation",situation),("fomo.style",style),("fomo.onboarding.interests",preferences.sorted().joined(separator:","))] { d.set(value,forKey:key) }
        d.set(access.sorted(),forKey:"fomo.accessNeeds")
        finish(point)
    }

    @MainActor private func findArea() async {
        searching = true
        defer { searching = false }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = area + ", London, UK"
        do {
            let response = try await MKLocalSearch(request:request).start()
            guard let result = response.mapItems.first else { throw CLError(.geocodeFoundNoResult) }
            areaEntry = false
            save(result.placemark.coordinate)
        } catch { location.message = "Area not found. Try a London postcode or use central London." }
    }

    private func heading(_ title:String,_ subtitle:String? = nil) -> some View {
        VStack(alignment:.leading,spacing:5) {
            Text(title).font(Brand.title(28)).accessibilityAddTraits(.isHeader)
            if let subtitle { Text(subtitle).font(Brand.body(14)).foregroundStyle(Color.fomoMuted) }
        }
    }

    private var about: some View {
        VStack(alignment:.leading,spacing:8) {
            heading("Nice to meet you","Mostly taps. Takes about 20 seconds.")
            HStack {
                Text(name.isEmpty ? "+" : name.split(separator:" ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased())
                    .font(Brand.title(17)).frame(width:48,height:48).background(Color.fomoBlush,in:.rect(cornerRadius:16)).foregroundStyle(Brand.plum).rotationEffect(.degrees(-6))
                VStack(alignment:.leading,spacing:2) {
                    Text("Your name").font(Brand.body(11)).foregroundStyle(Color.fomoMuted)
                    TextField("Type your name",text:$name).font(Brand.title(18))
                }
            }.padding(12).frame(maxWidth:.infinity,alignment:.leading).background(Brand.paper,in:.rect(cornerRadius:20))
            formGroup("Where did you study?",.fomoBlue) {
                TextField("Search school or university",text:$school).font(Brand.body(15)).padding(10).background(Brand.ground,in:.rect(cornerRadius:12))
                single(["Leeds","UCL","King’s","Manchester"],$school)
            }
            formGroup("What did you study?",.fomoSage) { single(["Design","Computing","Business","Other"],$subject) }
            formGroup("Graduation year",.fomoClay) { single(["2024","2025","2026","2027","Other"],$year) }
            formGroup("Right now I’m",.fomoLilac) { single(["Studying","Working","Looking"],$situation) }
        }
    }

    private func formGroup<V:View>(_ label:String,_ tint:Color,@ViewBuilder content:()->V) -> some View {
        VStack(alignment:.leading,spacing:8) {
            HStack { RoundedRectangle(cornerRadius:5).fill(tint).frame(width:17,height:17); Text(label).font(Brand.body(14).weight(.semibold)) }
            content()
        }.padding(11).frame(maxWidth:.infinity,alignment:.leading).background(Brand.paper,in:.rect(cornerRadius:18))
    }
    private func single(_ choices:[String],_ value:Binding<String>) -> some View {
        ViewThatFits(in:.horizontal) {
            HStack(spacing:4) { singleChoices(choices,value) }
            ChipWrap { singleChoices(choices,value) }
        }
    }
    @ViewBuilder private func singleChoices(_ choices:[String],_ value:Binding<String>) -> some View {
        ForEach(choices,id:\.self) { item in
            Button { value.wrappedValue = item } label: {
                Text(item).font(Brand.body(12).weight(.semibold)).fixedSize().padding(.horizontal,6).frame(maxWidth:.infinity,minHeight:39)
                    .foregroundStyle(value.wrappedValue == item ? Color.white : Color.fomoText)
                    .background(value.wrappedValue == item ? Color.fomoBrand : Brand.paper,in:.rect(cornerRadius:10))
                    .overlay { RoundedRectangle(cornerRadius:10).strokeBorder(Color.fomoBorder) }
            }.accessibilityAddTraits(value.wrappedValue == item ? [.isSelected] : [])
        }
    }
    private func options(_ title:String,_ items:[String],_ values:Binding<Set<String>>,exclusive:Bool = false) -> some View {
        VStack(alignment:.leading,spacing:9) {
            Text(title).font(Brand.body(15).weight(.semibold))
            ChipWrap {
                ForEach(items,id:\.self) { item in
                    Chip(label:item,selected:values.wrappedValue.contains(item)) {
                        var selection = values.wrappedValue
                        if selection.contains(item) { selection.remove(item) }
                        else {
                            if exclusive { selection.subtract(items) }
                            selection.insert(item)
                        }
                        values.wrappedValue = selection
                    }.accessibilityAddTraits(values.wrappedValue.contains(item) ? [.isSelected] : [])
                }
            }
        }
    }

    private var interests:some View {
        VStack(alignment:.leading,spacing:18) {
            heading("What are you into?","Pick a few. They shape your map.")
            options("Industry",["Tech","Design","Finance","Health","Education","Media"],$preferences)
            options("Interests",["AI","Startups","Product","Climate","Community","Women in tech","Art"],$preferences)
            options("Experience level",["Student","Early career","Mid","Senior"],$preferences,exclusive:true)
        }
    }
    private var attendance:some View {
        VStack(alignment:.leading,spacing:14) {
            heading("How do you usually go?")
            ForEach(["Going solo","With friends","Not sure yet"],id:\.self) { item in
                Button { style = item } label: {
                    HStack(spacing:14) {
                        RoundedRectangle(cornerRadius:16).fill(item == "Going solo" ? Color.fomoLilac : item == "With friends" ? .fomoBlush : .fomoSage).frame(width:50,height:50)
                        VStack(alignment:.leading,spacing:4) {
                            Text(item).font(Brand.title(18))
                            Text(item == "Going solo" ? "Match me into a group of 3" : item == "With friends" ? "I bring my own people" : "Ask me each time").font(Brand.body(13)).foregroundStyle(Color.fomoMuted)
                        }
                        Spacer()
                    }.padding(14).background(Brand.paper,in:.rect(cornerRadius:20))
                        .overlay { RoundedRectangle(cornerRadius:20).strokeBorder(style == item ? Color.fomoBrand : .clear,lineWidth:2) }
                }.accessibilityAddTraits(style == item ? [.isSelected] : [])
            }
            options("Anything that helps you attend?",["Step-free access","Quiet space","Seating","Captions","Prayer space"],$access)
            Text("Optional. You can change this in settings.").font(Brand.body(12)).foregroundStyle(Color.fomoMuted)
        }
    }
    private func ready(height:CGFloat)->some View {
        VStack(spacing:16) {
            Spacer().frame(height:max(30,height*0.19))
            Image(systemName:"mappin.circle").font(.system(size:36,weight:.semibold))
                .foregroundStyle(.white).frame(width:98,height:98).background(Color.fomoBrand,in:.rect(cornerRadius:28))
                .overlay { RoundedRectangle(cornerRadius:28).strokeBorder(Brand.paper,lineWidth:5) }
                .shadow(color:Color.fomoAccent.opacity(0.4),radius:20,y:8)
            Spacer().frame(height:38)
            Text("See what’s near you").font(Brand.title(28))
            Text("Your location puts nearby events on your map. Other people don’t see it.").font(Brand.body(15)).foregroundStyle(Color.fomoMuted)
            if let message = location.message { Text(message).font(Brand.body(13)) }
        }.multilineTextAlignment(.center).frame(maxWidth:.infinity)
    }
}

private struct WelcomeMap: View {
    var body: some View {
        Map(initialPosition: .region(MKCoordinateRegion(
            center: .init(latitude: 51.509, longitude: -0.105),
            span: .init(latitudeDelta: 0.016, longitudeDelta: 0.016)
        )), interactionModes: [])
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControlVisibility(.hidden)
            .opacity(0.35).background(Brand.ground)
            .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct OpeningLogo: View {
    let finished: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    @State private var start = Date.now

    private func value(_ t: Double, _ stops: [(Double, Double)]) -> Double {
        for (a, b) in zip(stops, stops.dropFirst()) where t < b.0 {
            let u = max(0, (t - a.0) / (b.0 - a.0))
            return a.1 + (b.1 - a.1) * u * u * (3 - 2 * u)
        }
        return stops.last?.1 ?? 0
    }

    var body: some View {
        ZStack {
            WelcomeMap()
            TimelineView(.animation) { clock in
                let t = reduced ? 3 : max(0, clock.date.timeIntervalSince(start))
                Canvas { ctx, size in
                    ctx.scaleBy(x: size.width / 204, y: size.width / 204)
                    ctx.translateBy(x: 0, y: 56)
                    let ink = GraphicsContext.Shading.color(scheme == .dark ? Color(white: 0.96) : Brand.plum)
                    var letters = Path()
                    letters.move(to: .init(x:18,y:77.5))
                    letters.addLine(to: .init(x:18,y:30))
                    letters.addQuadCurve(to: .init(x:36,y:16), control: .init(x:18,y:15))
                    letters.move(to: .init(x:8,y:38))
                    letters.addLine(to: .init(x:34,y:38))
                    for x in [43,156] { letters.addEllipse(in: CGRect(x:x,y:38,width:34,height:34)) }
                    ctx.stroke(letters, with: ink, lineWidth: 11)

                    let angle = value(t, [(0,0),(0.78,0),(0.92,-13),(1.2,-5),(1.4,-7),(1.62,-4),(1.77,13),(2.02,-7),(2.24,4),(2.44,-2),(2.62,0)])
                    var middle = ctx
                    middle.translateBy(x:116,y:62)
                    middle.rotate(by:.degrees(angle))
                    middle.translateBy(x:-116,y:-62)
                    var m = Path()
                    for x: CGFloat in [92,116] {
                        m.move(to:.init(x:x,y:77.5))
                        m.addLine(to:.init(x:x,y:50))
                        m.addCurve(to:.init(x:x+24,y:50), control1:.init(x:x,y:34), control2:.init(x:x+24,y:34))
                        m.addLine(to:.init(x:x+24,y:77.5))
                    }
                    middle.stroke(m,with:ink,lineWidth:11)
                    for (x, delay, color) in [(104.0,0.38,scheme == .dark ? 0xE4A796 : 0xDE9C89),(128.0,1.22,scheme == .dark ? 0xC9D18F : 0xA9B866)] where t >= delay {
                        let y = value(t-delay,[(0,-90),(0.40,4),(0.54,9),(0.80,-17),(1.02,0)])
                        ctx.fill(Path(ellipseIn:CGRect(x:x-7.5,y:14.5+y,width:15,height:15)),with:.color(Color(UIColor(hex:UInt(color)))))
                    }
                }
                .frame(width:240,height:240)
                .offset(y:-24)
                .scaleEffect(value(t,[(0,0.4),(0.245,1.08),(0.35,1)]))
                .opacity(value(t,[(0,0),(0.245,1)]))
            }
        }.accessibilityLabel("FOMO")
        .task {
            if !reduced {
                do { try await Task.sleep(for:.milliseconds(2950)) } catch { return }
            }
            finished()
        }
    }
}

private struct DemoAppleButton: UIViewRepresentable {
    let continueDemo: () -> Void
    @Environment(\.colorScheme) private var scheme
    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: .continue, style: scheme == .dark ? .black : .whiteOutline)
        button.cornerRadius = 26
        button.addAction(UIAction { _ in continueDemo() }, for: .touchUpInside)
        return button
    }
    func updateUIView(_ view: ASAuthorizationAppleIDButton, context: Context) {}
}

private struct DemoAccountForm: View {
    @Binding var login: Bool
    let proceed: () -> Void
    @FocusState private var field: DemoField?
    private enum DemoField { case identifier, password }
    @State private var identifier = ""
    @State private var password = ""
    @State private var visible = false
    @State private var recovery = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing:12) {
                    Image("HandoffLogo").resizable().scaledToFit().frame(width:110,height:44).accessibilityLabel("FOMO")
                    if login { Text("Log in").font(Brand.title(34)) }
                    Text(login ? "Welcome back" : "Never walk in alone").font(Brand.body(15)).foregroundStyle(Color.fomoMuted)
                    if !login {
                        Text("Sign Up").font(Brand.title(25)).frame(maxWidth:.infinity,alignment:.leading).padding(.top,48).padding(.bottom,8)
                    }
                    TextField(login ? "Email or username" : "Email",text:$identifier)
                        .focused($field,equals:.identifier).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.emailAddress)
                        .modifier(AccountField()).padding(.top,login ? 12 : 0)
                    HStack {
                        if visible { TextField("Password",text:$password).focused($field,equals:.password) }
                        else { SecureField("Password",text:$password).focused($field,equals:.password) }
                        Button { visible.toggle() } label: {
                            Image(systemName:visible ? "eye.slash" : "eye").frame(width:44,height:44)
                        }.accessibilityLabel(visible ? "Hide password" : "Show password")
                    }.modifier(AccountField())
                    if login {
                        Button("Forgot your password?") { recovery = true }
                            .font(Brand.body(14).weight(.semibold)).underline().frame(maxWidth:.infinity,alignment:.leading)
                    }
                    Button(action:proceed) {
                        Text(login ? "Log in" : "Create account").font(Brand.body(17).weight(.semibold))
                            .frame(maxWidth:.infinity,minHeight:56).foregroundStyle(.white).background(Color.fomoBrand,in:.capsule)
                    }.padding(.top,login ? 8 : 18)
                    Button(action:proceed) {
                        Text("Continue with Google").font(Brand.body(15).weight(.semibold))
                            .frame(maxWidth:.infinity,minHeight:52).overlay(alignment:.leading) {
                                Image("GoogleProvider").resizable().frame(width:34,height:34).padding(.leading,16)
                            }.background(Brand.paper,in:.capsule).overlay { Capsule().strokeBorder(Color.fomoBorder) }
                    }.padding(.top,8)
                    DemoAppleButton(continueDemo:proceed).frame(height:52).id("\(login)-\(scheme)")
                    Spacer(minLength:32)
                    HStack(spacing:4) {
                        Text(login ? "New to FOMO?" : "Already have an account?").foregroundStyle(Color.fomoMuted)
                        Button(login ? "Sign up here" : "Log in") {
                            login.toggle(); password = ""; identifier = ""; visible = false
                        }.underline().fontWeight(.semibold)
                    }.font(Brand.body(14)).frame(minHeight:44)
                }.padding(.horizontal,24).padding(.top,12).padding(.bottom,4)
                    .frame(maxWidth:540).frame(minHeight:geometry.size.height).frame(maxWidth:.infinity)
            }.scrollDismissesKeyboard(.interactively)
        }.background {
            WelcomeMap().overlay { LinearGradient(colors:[Brand.ground.opacity(0.12),Brand.ground.opacity(0.92),Brand.ground],startPoint:.top,endPoint:.center).ignoresSafeArea() }
        }.onChange(of:field) {
            if field == .identifier && identifier.isEmpty { identifier = "demo123@gmail.com" }
            if field == .password && password.isEmpty { password = "demo1234" }
        }.alert("Password recovery is unavailable in the demo.",isPresented:$recovery) { Button("OK") {} }
    }
}

private struct AccountField: ViewModifier {
    func body(content: Content) -> some View {
        content.font(Brand.body(16)).padding(.horizontal,16).frame(height:52)
            .background(Brand.paper,in:.rect(cornerRadius:14))
            .overlay { RoundedRectangle(cornerRadius:14).strokeBorder(Color.fomoBorder,lineWidth:1.5) }
    }
}
