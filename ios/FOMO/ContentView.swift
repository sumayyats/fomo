import SwiftUI
import MapKit

struct ContentView: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduced
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage("fomo.onboarding.complete") private var completed = false
    @AppStorage("fomo.onboarding.interests") private var savedInterests = ""

    @AppStorage("fomo.reduceMotion") private var lessMotion = false
    @AppStorage("fomo.contrast") private var contrast = false
    @AppStorage("fomo.textSize") private var textSize = 0.0
    @AppStorage("fomo.matching") private var matching = true
    @AppStorage("fomo.school") private var school = ""
    @State private var communitySection = "Discover"
    @State private var correspondent = ""
    private var reduceMotion: Bool { systemReduced || lessMotion }

    @State private var launching = true
    @AppStorage("fomo.displayName") private var displayName = ""
    @State private var editingInterests = false
    @State private var query = ""
    @State private var categoryFilter: String?
    @State private var selectedEvent: FomoEvent?
    @State private var plusOpen = false
    @State private var soloEvent: FomoEvent?
    @State private var soloStep = 0
    @State private var checkedIn = false
    @AppStorage("fomo.going.events") private var goingData = Data()
    @State private var calendarFocus = Date.now
    @State private var confirmation: FomoEvent?
    @State private var sharingMemory: Memory?
    @State private var cardsFirst = false
    @State private var publishedEvents: [FomoEvent] = []
    private var calendarEntries: [FomoEvent] {
        (try? JSONDecoder().decode([FomoEvent].self,from:goingData)) ?? []
    }
    private var listings: [FomoEvent] {
        publishedEvents.isEmpty ? FomoEvent.researched + FomoEvent.samples : publishedEvents
    }
    private func markGoing(_ event:FomoEvent) {
        let updated = [event] + calendarEntries.filter { $0.id != event.id && (event.link == nil || $0.link != event.link) }
        if let data = try? JSONEncoder().encode(updated) { goingData = data }
        selectedEvent = nil
        confirmation = event
    }
    @State private var inboxQuery = ""
    @State private var chatDraft = ""
    @State private var messages: [String] = []
    @State private var tab: Destination = .map
    @State private var overlay: HeaderOverlay?
    @State private var pinOrigin: CGPoint?
    @State private var activePin: UUID?
    @State private var pendingEvent: FomoEvent?
    @State private var flipAngle = 0.0
    @ScaledMetric(relativeTo: .body) private var tileWidth = 145.0
    @State private var eventDetails = false
    @State private var streetPosition: MapCameraPosition = .region(Self.londonRegion)
    @State private var visibleMapRect: MKMapRect?
    @State private var selectedPinGroup: PinGroup?
    @State private var searchOpen = false
    @State private var captureCategory = "Design After Hours"
    @State private var justSaved = false
    @State private var openMemory: Memory?
    @State private var savedMemories: [Memory] = (try? JSONDecoder().decode([Memory].self, from: Data(contentsOf: Memory.folder.appending(path:"cards.json")))) ?? []
    @AppStorage("fomo.appearance") private var appearance = "System"
    @FocusState private var searchFocused: Bool

    private enum Destination: String, CaseIterable, Identifiable {
        case map = "Map", calendar = "Calendar", camera = "Camera"
        case trophies = "Trophies", profile = "Profile"
        var id: Self { self }
        var symbol: String {
            switch self {
            case .map: "globe.americas.fill"
            case .calendar: "calendar"
            case .camera: "camera"
            case .trophies: "trophy"
            case .profile: "person.crop.circle"
            }
        }
    }

    private enum HeaderOverlay: String, Identifiable {
        case community = "Community", solo = "Going solo", add = "Add your event", filters = "Filters", notifications = "Notifications", chat = "Chats", settings = "Settings", direct = "Conversation"
        var id: Self { self }
    }

    @State private var ownedEvents = (try? JSONDecoder().decode([FomoEvent].self,from:Data(contentsOf:FomoEvent.savedURL))) ?? []
    @State private var tags:Set<String> = []
    @State private var addedEvent:FomoEvent?
    private var allEvents:[FomoEvent] { ownedEvents + FomoEvent.samples }

    private let plum = Color(red: 59/255, green: 55/255, blue: 100/255)

    private var night: Bool { colorScheme == .dark }
    private var action: Color {
        night ? Color(red: 108/255, green: 99/255, blue: 181/255) : plum
    }

    var body: some View {
        ZStack {
            Brand.ground
                .ignoresSafeArea()
            if launching {
                OpeningLogo {
                    withAnimation(reduceMotion ? nil : .easeOut(duration:0.5)) { launching = false }
                }
                    .transition(.opacity)
            } else if completed && !editingInterests {
                discovery
                    .transition(.opacity)
            } else {
                OnboardingFlow(editing:editingInterests, cancel:{ editingInterests = false }) { coordinate in
                    if let coordinate { streetPosition = .region(.init(center:coordinate,span:Self.londonRegion.span)) }
                    completed = true
                    editingInterests = false
                }.transition(reduceMotion ? .opacity : .offset(y:18).combined(with:.opacity))
            }
        }
        .task { if let events = try? await FomoEvent.loadPublishedEvents() { publishedEvents = events } }
        .onChange(of:selectedEvent?.id) { if let event = selectedEvent { captureCategory = event.title } }
        .onChange(of:tab) { confirmation = nil }
        .sheet(item:$sharingMemory) { ShareMemory(memory:$0) }
        .contrast(contrast ? 1.15 : 1)
        .transformEnvironment(\.dynamicTypeSize) { size in
            if textSize >= 1 { size = max(size, textSize >= 2 ? .xxxLarge : .xLarge) }
        }
        .transaction { if reduceMotion && $0.animation != .easeOut(duration: 0.18) { $0.animation = nil } }
        .tint(.fomoAccent)
        .foregroundStyle(Color.fomoText)
        .preferredColorScheme(appearance == "System" ? nil : appearance == "Dark" ? .dark : .light)
        .font(Brand.body(16))
    }

    private var wordmark: some View {
        Image("HandoffLogo")
            .resizable()
            .scaledToFit()
            .frame(width: 76)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(Color.fomoCard, in: Capsule())
            .accessibilityLabel("FOMO")
    }

    private var london: MKCoordinateRegion { Self.londonRegion }

    private static var londonRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 51.513, longitude: -0.107),
            span: MKCoordinateSpan(latitudeDelta: 0.075, longitudeDelta: 0.09)
        )
    }

    private var discovery: some View {
        ZStack {
            if let item = overlay, item != .filters, item != .add {
                overlayContents(item)
            } else if tab == .map {
                if searchOpen { SearchResults(events:visibleEvents,tags:$tags,open:{ event in showEvent(event); eventDetails = true },map:{ searchFocused = false; searchOpen = false }) } else { mapScreen }
            } else if tab == .calendar {
                EventCalendar(events:calendarEntries + allEvents.filter { candidate in !calendarEntries.contains { $0.id == candidate.id || ($0.demoCover != nil && $0.title == candidate.title) } },focus:calendarFocus,open:{ showEvent($0) },chat:{ event in
                    if soloEvent?.id != event.id { messages = []; checkedIn = false }
                    soloEvent = event; soloStep = 2; overlay = .solo
                },findGroup:{ event in
                    if soloEvent?.id != event.id { soloStep = 0; checkedIn = false; messages = [] }
                    soloEvent = event; overlay = .solo
                })
            } else if tab == .camera {
                CameraFlow(events:(ownedEvents + listings).map { ($0.title,$0.category,$0.place) },chosen:$captureCategory,close:{ tab = .map },cards:{ cardsFirst = true; justSaved = false; openMemory = nil; tab = .trophies }) { memory in
                    let next = [memory] + savedMemories
                    try FileManager.default.createDirectory(at:Memory.folder,withIntermediateDirectories:true)
                    try JSONEncoder().encode(next).write(to:Memory.folder.appending(path:"cards.json"),options:.atomic)
                    savedMemories = next
                    animate { justSaved = true; openMemory = memory; tab = .trophies }
                }
            } else if tab == .trophies {
                if justSaved, let memory = openMemory {
                    ScrollView { VStack(spacing:16) {
                        HStack { Spacer(); Button { justSaved = false; openMemory = nil; tab = .map } label: { Image(systemName:"xmark").frame(width:44,height:44).background(Brand.paper,in:.circle) }.accessibilityLabel("Close") }
                        Polaroid(memory:memory,label:memory.title,subtitle:memory.note,large:true).rotationEffect(.degrees(-3)).frame(maxWidth:310).overlay(alignment:.topTrailing) { Image(systemName:"checkmark").foregroundStyle(Brand.plum).padding(12).background(Brand.sage,in:.circle) }
                        Text("Card saved").font(Brand.title(28))
                        Text("Added to your " + memory.date.formatted(.dateTime.month(.wide)) + " memories").font(Brand.body(14))
                        VStack(alignment:.leading,spacing:8) {
                            Label(checkedIn ? "1 more event to Gold" : "2 more events to Gold",systemImage:"star.circle.fill").font(Brand.title(16))
                            Text(checkedIn ? "9 of 10 attended" : "8 of 10 attended").font(Brand.body(12))
                            ProgressView(value:checkedIn ? 0.9 : 0.8)
                        }.padding(14).background(Brand.paper,in:.rect(cornerRadius:22))
                        HStack {
                            Button("View card") { cardsFirst = true; justSaved = false }.buttonStyle(FilledPill())
                            Button { sharingMemory = memory } label: { Image(systemName:"square.and.arrow.up").frame(width:48,height:48).background(.regularMaterial,in:.circle) }.accessibilityLabel("Share card")
                        }
                        Button("Back to map") { justSaved = false; openMemory = nil; tab = .map }
                    }.padding(20) }
                } else { TrophyFlow(memories:savedMemories + Memory.samples,detail:$openMemory,cards:cardsFirst) }
            } else {
                destinationScreen
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if tab != .camera && (overlay == nil || overlay == .filters || overlay == .add) { VStack(spacing: 10) {
                if !(tab == .map && searchOpen) && !(tab == .trophies && justSaved) { HStack(spacing: 6) {
                    if tab == .map { wordmark }
                    else if !justSaved || tab != .trophies {
                        Text(tab == .trophies && openMemory != nil ? "Your card" : tab.rawValue).font(Brand.title(28))
                    }
                    Spacer()
                    if tab == .map {
                        Button {
                            selectedEvent = nil
                            addedEvent = nil
                            plusOpen = false
                            searchOpen = true
                            searchFocused = true
                        } label: {
                            Image(systemName:"magnifyingglass").font(.system(size:18,weight:.medium))
                                .frame(width:44,height:44)
                                .background(Color.fomoCard,in:.circle)
                                .overlay { Circle().strokeBorder(Color.fomoBorder) }
                        }.buttonStyle(.plain).accessibilityLabel("Search events")

                    }

                    tool(.notifications, symbol: "bell")
                    tool(.chat, symbol: "bubble")
                } }
                if tab == .map && !searchOpen && selectedEvent == nil && overlay == nil {
                    Text(publishedEvents.isEmpty ? "Sample events" : "\(publishedEvents.count) live events")
                        .font(Brand.body(12).weight(.semibold))
                        .foregroundStyle(Color(UIColor(hex: 0x1F1D36)))
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(Brand.sage, in: .capsule)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if tab == .map && searchOpen {
                    HStack(spacing: 8) {
                        Button("Back",systemImage:"chevron.left") { searchOpen = false; searchFocused = false; query = "" }.labelStyle(.iconOnly)
                        HStack(spacing: 9) {
                            Image(systemName: "magnifyingglass")
                                .accessibilityHidden(true)
                            TextField("Search events", text: $query)
                                .focused($searchFocused)
                                .submitLabel(.search)
                            if !query.isEmpty {
                                Button("Clear search", systemImage: "xmark.circle.fill") { query = "" }
                                    .labelStyle(.iconOnly)
                            }
                        }
                        .font(Brand.body(15))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background { glass }
                        tool(.filters,symbol:"slider.horizontal.3")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if tab != .camera && overlay != .solo && overlay != .settings && overlay != .direct && !(tab == .trophies && justSaved) { VStack(spacing: 12) {

                if let event = addedEvent, tab == .map && !searchOpen && selectedEvent == nil {
                    VStack(alignment:.leading,spacing:8) {
                        Text(event.latitude == nil ? "Event saved without a map pin" : "Your event is on the map").font(Brand.title(20))
                        Text(event.title + " · " + event.timePlace).font(Brand.body(13))
                        HStack { Button("View event") { showEvent(event) }.buttonStyle(FilledPill()); ShareLink(item:event.title + " · " + event.timePlace) { Text("Share").padding(.horizontal,20) } }
                    }.padding(15).background(Brand.paper,in:.rect(cornerRadius:20))
                }
                if plusOpen {
                    VStack(alignment:.trailing,spacing:8) {
                        plusTile("Trophies","trophy",0) { justSaved = false; openMemory = nil; tab = .trophies }
                        plusTile("Community","person.3",1) { overlay = .community }
                        plusTile("Add event","calendar.badge.plus",2) { overlay = .add }
                    }.frame(maxWidth:.infinity,alignment:.trailing)
                }
                navigation
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6) }
        }
        .foregroundStyle(Color.fomoText)
        .sheet(item:Binding(get:{ overlay == .filters || overlay == .add ? overlay : nil },set:{ if $0 == nil && (overlay == .filters || overlay == .add) { overlay = nil } })) { item in overlayContents(item) }
    }

    @ViewBuilder private func overlayContents(_ item:HeaderOverlay) -> some View {
            if item == .add {
                AddEventForm { event in
                    let next = [event] + ownedEvents
                    try JSONEncoder().encode(next).write(to:FomoEvent.savedURL,options:.atomic)
                    ownedEvents = next; overlay = nil; tags.removeAll(); query = ""; searchOpen = false
                    if let lat = event.latitude, let lon = event.longitude {
                        streetPosition = .region(MKCoordinateRegion(center: .init(latitude: lat, longitude: lon), span: london.span))
                    }
                    selectedEvent = nil; addedEvent = event; tab = .map
                }
            } else {
                VStack(alignment:.leading,spacing:8) {
                    if item != .filters && item != .solo {
                        HStack {
                            if item == .settings || item == .direct {
                                Button { overlay = item == .direct ? .chat : nil } label: { Image(systemName:"chevron.left").frame(width:44,height:44).background { glass } }.accessibilityLabel("Back")
                            }
                            Text(item == .direct ? correspondent : item.rawValue).font(Brand.title(27))
                            Spacer()
                            if [.community,.chat,.notifications].contains(item) { tool(.notifications,symbol:"bell"); tool(.chat,symbol:"bubble") }
                        }.padding(.horizontal,16).padding(.top,16)
                    }
                    switch item {
                    case .community:
                        CommunityScreen(section:$communitySection) { correspondent = $0; overlay = .direct }
                    case .direct:
                        DemoThread(name:correspondent,initial:"Hi! See you at the next event.")
                    case .settings:
                        FomoSettings { overlay = nil; completed = false; tab = .map }
                    case .solo: groupSheet(item)
                    case .filters: EventFilters(selected:$tags,count:visibleEvents.count) { overlay = nil }
                    case .chat, .notifications:
                        ScrollView { VStack(alignment:.leading,spacing:12) {
                            if item == .chat {
                                TextField("Search chats",text:$inboxQuery).padding(12).background(Brand.paper,in:.capsule)
                                Text("Event groups").font(Brand.title(15))
                            } else { Text("New").font(Brand.title(15)) }
                            if let event = soloEvent, item == .notifications || soloStep >= 2 {
                                InboxRow(icon:"3",tint:.fomoBlue,title:item == .chat ? event.title + " · 3" : soloStep < 2 ? "You’re paired with Sara and Maya" : "Your group chat is open",subtitle:item == .chat ? "Maya: meet you at the blue zone!" : event.title) { overlay = .solo }
                                if item == .notifications && soloStep == 1 {
                                    HStack {
                                        Button("Accept") { soloStep = 2; overlay = .solo }.buttonStyle(FilledPill())
                                        Button("Decline") { soloEvent = nil; overlay = nil }.frame(maxWidth:.infinity)
                                    }
                                }
                            }
                            if item == .notifications {
                                Text("Earlier").font(Brand.title(15))
                                if soloStep >= 2 && soloEvent != nil {
                                    InboxRow(icon:"●",tint:.fomoBlue,title:"Your meeting spot is the blue zone",subtitle:"By the front entrance") { soloStep = 3; overlay = .solo }
                                }
                                InboxRow(icon:"JT",tint:.fomoSage,title:"Jay started following you",subtitle:"You both like Design") { communitySection = "Followers"; overlay = .community }
                                InboxRow(icon:"★",tint:.fomoSage,title:checkedIn ? "1 more event to Gold" : "2 more events to Gold",subtitle:checkedIn ? "You’ve attended 9" : "You’ve attended 8") { overlay = nil; openMemory = nil; justSaved = false; tab = .trophies }
                            } else {
                                if let brunch = FomoEvent.samples.first(where:{ $0.title == "Founders Brunch" }), soloEvent?.id != brunch.id,
                                   inboxQuery.isEmpty || brunch.title.localizedCaseInsensitiveContains(inboxQuery) {
                                    InboxRow(icon:"2",tint:.fomoBlush,title:"Founders Brunch · 2",subtitle:"Waiting for 1 more to accept") { showEvent(brunch); overlay = nil }
                                }
                                Text("Messages").font(Brand.title(15))
                                ForEach(DemoAttendee.all.filter { ["Sara Ahmed","Daniel Okafor","Priya Shah"].contains($0.name) && (inboxQuery.isEmpty || $0.name.localizedCaseInsensitiveContains(inboxQuery)) }) { person in
                                    InboxRow(icon:person.initials,tint:person.color,title:person.name,subtitle:["Sara Ahmed":"So good seeing you last week","Daniel Okafor":"Your session at the hack went well","Priya Shah":"Are you going to the AI night?"][person.name] ?? "Direct message") { correspondent = person.name; overlay = .direct }
                                }
                            }
                        }.padding(16) }
                    case .add: EmptyView()
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
                    .background(Brand.ground).foregroundStyle(Color.fomoText).font(Brand.body(16)).tint(.fomoAccent)
            }
    }
    private func groupSheet(_ item:HeaderOverlay)->some View {
        VStack(spacing:16) {
            HStack {
                Button { if soloStep == 3 { soloStep = 2 } else { overlay = soloStep == 2 ? .chat : nil } } label: {
                    Image(systemName:"chevron.left").frame(width:44,height:44).background(Brand.paper,in:.circle)
                }.accessibilityLabel("Back")
                Text(soloStep == 3 ? "Meet your group" : soloEvent?.title ?? "Your group")
                    .font(Brand.title(18)).lineLimit(2).frame(maxWidth:.infinity)
            }
            if soloStep < 2 {
                Spacer()
                VStack(spacing:22) {
                    VStack { DemoFaces(people:["amira"],size:68); Text("You") }
                    HStack(spacing:70) {
                        VStack { DemoFaces(people:["sara"],size:64); Text("Sara") }
                        VStack { DemoFaces(people:["maya"],size:64); Text("Maya") }
                    }
                }.font(Brand.body(14))
                Spacer()
                Text(soloStep == 0 ? "Finding your group…" : "Your group of 3 is ready").font(Brand.title(26))
                Text("Your group chat opens once all three accept.").font(Brand.body(14))
                Spacer()
                if soloStep == 1 {
                    Button("See your invite") { overlay = .notifications }.buttonStyle(FilledPill())
                }
                Button("Stop looking") { soloEvent = nil; overlay = nil }
            } else if soloStep == 2 {
                Button { soloStep = 3 } label: {
                    Label("Meet in the blue zone",systemImage:"mappin.circle.fill").frame(maxWidth:.infinity,alignment:.leading)
                }.padding(14).background(Brand.paper,in:.rect(cornerRadius:18))
                Text("All 3 accepted. Say hello!").font(Brand.body(13))
                ScrollView {
                    VStack(alignment:.leading,spacing:12) {
                        ForEach(Array(["Hi both! First time at one of these for me 🙈","Same! Glad we’re walking in together","I’ll be there a little early, wearing a green jacket","Perfect, see you at the blue zone","Meet you at the blue zone!"].enumerated()),id:\.offset) { index, line in
                            let outgoing = index % 2 == 1
                            HStack(alignment:.bottom) {
                                if outgoing { Spacer(minLength:44) } else { DemoFaces(people:[index == 0 ? "sara" : "maya"]) }
                                Text(line).font(Brand.body(15)).padding(12)
                                    .foregroundStyle(outgoing ? Color.white : Color.fomoText).background(outgoing ? Color.fomoBrand : Brand.paper,in:.rect(cornerRadius:16))
                                if !outgoing { Spacer(minLength:44) }
                            }
                        }
                        ForEach(messages.indices,id:\.self) { i in
                            HStack { Spacer(); Text(messages[i]).padding(12).foregroundStyle(.white).background(Color.fomoBrand,in:.rect(cornerRadius:16)) }
                        }
                    }
                }
                Button("I’m here") { soloStep = 3 }
                HStack { TextField("Message your group",text:$chatDraft); Button("Send") { messages.append(chatDraft); chatDraft = "" }.disabled(chatDraft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty) }.padding(12).background(Brand.paper,in:.capsule)
            } else {
                if let event = soloEvent, let lat = event.latitude, let lon = event.longitude {
                    let point = CLLocationCoordinate2D(latitude:lat,longitude:lon)
                    Map(initialPosition:.region(.init(center:point,span:.init(latitudeDelta:0.006,longitudeDelta:0.006)))) {
                        MapCircle(center:point,radius:95).foregroundStyle(Color.fomoBlue.opacity(0.45))
                        MapCircle(center:point,radius:95).foregroundStyle(.clear).stroke(Color.fomoBrand,style:.init(lineWidth:2,dash:[5,4]))
                        Annotation("Sara · here",coordinate:.init(latitude:lat-0.0005,longitude:lon)) { DemoFaces(people:["sara"],size:34) }
                        Annotation("Maya · 3 min",coordinate:.init(latitude:lat-0.0013,longitude:lon+0.0012)) { DemoFaces(people:["maya"],size:34) }
                        Annotation("Blue zone",coordinate:point) { Text("Front entrance").font(Brand.body(14)).padding(8).background(Brand.paper,in:.capsule) }
                    }.mapStyle(.standard(emphasis:.muted,pointsOfInterest:.excludingAll)).clipShape(.rect(cornerRadius:20))
                }
                HStack { DemoPicture(name:"room").frame(width:70,height:70).clipShape(.rect(cornerRadius:12)); VStack(alignment:.leading) { Text("Meet at the blue zone").font(Brand.title(20)); Text("By the front entrance").font(Brand.body(14)) } }
                Button(checkedIn ? "View walk-in badge" : "I’m here") { checkedIn = true; overlay = nil; tab = .trophies; cardsFirst = false; openMemory = nil }.buttonStyle(FilledPill())
                Button("Message your group") { soloStep = 2 }
            }
            Text("Demo group").font(Brand.body(11)).foregroundStyle(Color.fomoMuted)
        }.padding(18).task(id:soloStep) {
            guard soloStep == 0 else { return }
            do { try await Task.sleep(for:.seconds(reduceMotion ? 0 : 3.9)); soloStep = 1 } catch {}
        }
    }

    private func showEvent(_ event: FomoEvent, from point: CGPoint? = nil, pin: UUID? = nil) {
        pinOrigin = point
        activePin = pin
        flipAngle = 0
        withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .fomoGrow) { tab = .map; searchOpen = false; searchFocused = false; selectedEvent = event; addedEvent = nil; eventDetails = false }
    }
    private func dismissCard() {
        withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .fomoGrow) { selectedEvent = nil }
    }

    private func flipCard(_ event: FomoEvent) {
        guard flipAngle == 0 else { return }
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.18)) { eventDetails = true }
            return
        }
        withAnimation(.easeIn(duration: 0.20), completionCriteria: .logicallyComplete) {
            flipAngle = 90
        } completion: {
            guard selectedEvent?.id == event.id else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                eventDetails = true
                flipAngle = -90
            }
            withAnimation(.easeOut(duration: 0.25)) { flipAngle = 0 }
        }
    }

    private var visibleEvents:[FomoEvent] {
        return (ownedEvents + listings).filter { matchesEvent($0,tags:tags,query:query) }
    }

    private struct PinGroup: Identifiable {
        let event: FomoEvent
        let point: CGPoint
        let coordinate: CLLocationCoordinate2D
        var neighbours: [FomoEvent] = []
        var id: UUID { event.id }
        var count: Int { neighbours.count + 1 }
    }

    private func pinGroups(in size: CGSize, rect: MKMapRect?) -> [PinGroup] {
        guard let rect, rect.size.width > 0, rect.size.height > 0 else { return [] }
        var groups: [PinGroup] = []
        let bounds = CGRect(origin: .zero, size: size).insetBy(dx: -52, dy: -50)
        for event in visibleEvents {
            guard let lat = event.latitude, let lon = event.longitude else { continue }
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            let location = MKMapPoint(coordinate)
            let point = CGPoint(x: (location.x - rect.minX) * size.width / rect.size.width,
                                y: (location.y - rect.minY) * size.height / rect.size.height)
            guard bounds.contains(point) else { continue }
            // Reserve space for the rotated sticker, curved lettering, count and bob animation.
            let collision = groups.indices.filter {
                abs(groups[$0].point.x - point.x) < 108 && abs(groups[$0].point.y - point.y) < 106
            }.min {
                hypot(groups[$0].point.x - point.x, groups[$0].point.y - point.y) <
                    hypot(groups[$1].point.x - point.x, groups[$1].point.y - point.y)
            }
            if let collision { groups[collision].neighbours.append(event) }
            else { groups.append(PinGroup(event: event, point: point, coordinate: coordinate)) }
        }
        return groups
    }

    private var streetScreen: some View {
        let world = MKMapRect.world
        let wash = Color(UIColor(hex: colorScheme == .dark ? 0x17171A : 0xF6F6FA))
        return GeometryReader { geometry in
            let groups = pinGroups(in: geometry.size, rect: visibleMapRect)
            Map(position: $streetPosition, interactionModes: [.pan, .zoom]) {
                MapPolygon(points: [
                    MKMapPoint(x: world.minX, y: world.minY), MKMapPoint(x: world.maxX, y: world.minY),
                    MKMapPoint(x: world.maxX, y: world.maxY), MKMapPoint(x: world.minX, y: world.maxY)
                ])
                .foregroundStyle(wash.opacity(colorScheme == .dark ? 0.50 : 0.45))
                .mapOverlayLevel(level: .aboveLabels)
                ForEach(groups) { group in
                    Annotation(group.event.title, coordinate: group.coordinate, anchor: .center) {
                        Button {
                            searchFocused = false
                            let frame = geometry.frame(in: .global)
                            let origin = CGPoint(x: frame.minX + group.point.x, y: frame.minY + group.point.y)
                            if group.count > 1 {
                                pinOrigin = origin
                                activePin = group.id
                                selectedPinGroup = group
                            } else { showEvent(group.event, from: origin, pin: group.id) }
                        } label: {
                            Sticker(event: group.event)
                                .overlay(alignment: .bottomLeading) {
                                    if group.count > 1 {
                                        Text("\(group.count)")
                                            .font(Brand.body(12).bold()).foregroundStyle(.white)
                                            .padding(.horizontal, 6).padding(.vertical, 2)
                                            .background(Brand.plum, in: .capsule)
                                            .overlay { Capsule().strokeBorder(.white, lineWidth: 1.5) }
                                    }
                                }
                                .modifier(PinPopAndBob(index: groups.firstIndex(where: { $0.id == group.id }) ?? 0))
                        }
                        .buttonStyle(.plain)
                        .opacity(selectedEvent != nil && activePin == group.id ? 0 : 1)
                        .accessibilityLabel(group.count > 1 ? "\(group.count) nearby events" : group.event.title)
                    }
                    .annotationTitles(.hidden)
                }
            }
            .onMapCameraChange(frequency: .continuous) { visibleMapRect = $0.rect }
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls { MapCompass(); MapScaleView() }
        }
        .sheet(item: $selectedPinGroup, onDismiss: {
            if let event = pendingEvent {
                pendingEvent = nil
                showEvent(event, from: pinOrigin, pin: activePin)
            }
        }) { group in
            VStack(alignment: .leading, spacing: 16) {
                Text("\(group.count) nearby events").font(Brand.title(22))
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12, alignment: .top)], spacing: 16) {
                        ForEach([group.event] + group.neighbours) { event in
                            Button {
                                pendingEvent = event
                                selectedPinGroup = nil
                            } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    EventCover(event: event).aspectRatio(1.45, contentMode: .fit)
                                        .clipShape(.rect(cornerRadius: 14))
                                    Text(event.title).font(Brand.body(15).bold()).lineLimit(3)
                                    Text(event.timePlace).font(Brand.body(13))
                                        .foregroundStyle(Color.fomoMuted).lineLimit(2)
                                }.frame(maxWidth: .infinity, alignment: .leading)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }.padding(18).padding(.top, 10)
            .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) {
            if visibleEvents.isEmpty {
                Text("No matching events")
                    .font(Brand.body(14).weight(.semibold))
                    .padding(12)
                    .background { glass }
                    .padding(.top, 8)
            }
        }
    }

    private var mapScreen: some View {
        ZStack {
            streetScreen
            if plusOpen { Color.black.opacity(0.22).ignoresSafeArea().onTapGesture { animate { plusOpen = false } } }
            if let event = confirmation {
                VStack(spacing:18) {
                    Image(systemName:"checkmark").font(.largeTitle.bold()).frame(width:84,height:84).foregroundStyle(Brand.plum).background(Brand.sage,in:.circle)
                    Text("You’re going!").font(Brand.title(28))
                    Text(event.title).font(Brand.title(21))
                    Text(event.timePlace).font(Brand.body(15))
                    Text(event.link == nil ? "Added to your calendar." : "Register on the event page to secure your place.").font(Brand.body(14))
                    if let url = event.link { Link("Register on the event page",destination:url).buttonStyle(FilledPill()) }
                    Button("View calendar") { calendarFocus = event.date; confirmation = nil; tab = .calendar }.buttonStyle(FilledPill())
                    Button("Back to map") { confirmation = nil }
                }.multilineTextAlignment(.center).padding(23).background(Brand.paper,in:.rect(cornerRadius:30)).padding(16)
            } else {
                GeometryReader { geometry in
                    if let event = selectedEvent {
                    Color.black.opacity(0.15).ignoresSafeArea().onTapGesture { dismissCard() }
                    let centre = geometry.frame(in: .global)
                    let origin = pinOrigin ?? CGPoint(x: centre.midX, y: centre.midY)
                    let travel = CGSize(width: origin.x - centre.midX, height: origin.y - centre.midY)
                    VStack(alignment:.leading,spacing:12) {
                    if eventDetails {
                        HStack { Spacer(); Button("Close") { dismissCard() } }
                        ScrollView {
                            VStack(alignment:.leading,spacing:14) {
                                Text(event.title).font(Brand.title(26))
                                Text(event.date.formatted(date:.abbreviated,time:event.dateOnly == true ? .omitted : .shortened) + " · " + event.place)
                                if let host = event.host { Text("Hosted by " + host).font(Brand.body(14)) }
                                ChipWrap { ForEach(Array(event.labels.prefix(3).enumerated()),id:\.offset) { index, tag in
                                    Text(tag).font(Brand.body(12)).padding(7).foregroundStyle(Brand.plum).background([Color.fomoSage,.fomoBlue,.fomoBlush][index],in:.capsule)
                                } }
                                Text(event.about).font(Brand.body(15))
                                EventCover(event:event).frame(width:190,height:128).clipShape(.rect(cornerRadius:16))
                                if event.demoCover != nil { DemoFaces() }
                                if let url = event.link { Link("Event website",destination:url) }
                            }.frame(maxWidth:.infinity,alignment:.leading)
                        }
                    } else {
                        EventCover(event:event).aspectRatio(1.42,contentMode:.fit)
                            .overlay(alignment:.top) {
                                HStack {
                                    EventPinLabel(event: event).frame(width: 94, height: 34).accessibilityHidden(true)
                                    Spacer()
                                    Button { dismissCard() } label: { Image(systemName:"xmark").padding(10).background(Brand.paper,in:.circle) }.accessibilityLabel("Close event")
                                }.padding(8)
                            }.overlay(alignment:.bottomLeading) {
                                Text(event.title).font(Brand.title(21)).foregroundStyle(.white).padding(12).frame(maxWidth:.infinity,alignment:.leading).background(Brand.plum.opacity(0.9))
                            }.clipShape(.rect(cornerRadius:18))
                        Text(event.timePlace).font(Brand.body(14))
                    }
                    if eventDetails {
                        VStack(spacing:10) {
                            Button {
                                if soloEvent?.id != event.id { soloEvent = event; soloStep = 0; checkedIn = false; messages = [] }
                                overlay = .solo
                            } label: {
                                Text("Going solo? Find my group").frame(maxWidth:.infinity,minHeight:52)
                                    .foregroundStyle(.white).background(Color.fomoBrand,in:.capsule)
                            }.disabled(!matching).opacity(matching ? 1 : 0.5)
                            Button {
                                markGoing(event)
                            } label: {
                                Text(calendarEntries.contains { $0.id == event.id } ? "On calendar" : "I’m going")
                                    .frame(maxWidth:.infinity,minHeight:48).foregroundStyle(Color.fomoText)
                                    .background(Brand.paper,in:.capsule)
                                    .overlay { Capsule().strokeBorder(Color.fomoMuted.opacity(0.5)) }
                            }
                        }.buttonStyle(.plain).font(Brand.body(16).weight(.semibold))
                    } else {
                        Button("Let’s see") { flipCard(event) }
                            .buttonStyle(FilledPill())
                    }
                }.padding(16).background(Brand.paper,in:.rect(cornerRadius:26))
                    .shadow(color:.black.opacity(0.14),radius:12,y:6)
                    .frame(maxWidth: min(360, geometry.size.width - 32), maxHeight: eventDetails ? geometry.size.height * 0.89 : nil)
                    .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.65)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.22).combined(with: .offset(travel)).combined(with: .opacity))
                    }
                }.allowsHitTesting(selectedEvent != nil)
            }
        }
    }

    private func plusTile(_ title:String,_ icon:String,_ order:Int,action:@escaping ()->Void)->some View {
        Button { animate { overlay = nil; plusOpen = false; action() } } label: {
            VStack(spacing:5) { Image(systemName:icon); Text(title).font(Brand.body(12).weight(.semibold)) }.frame(width:94,height:68)
                .background(Color.fomoCard,in:.rect(cornerRadius:17))
        }.buttonStyle(.plain).modifier(Entrance(offset:reduceMotion ? .zero : CGSize(width:12,height:20),scale:reduceMotion ? 1 : 0.7,animation:reduceMotion ? .linear(duration:0) : .spring(duration:0.45).delay(Double(order)*0.04)))
    }

    private var navigation: some View {
        HStack(spacing:8) {
            HStack(spacing:0) {
                ForEach([Destination.map,.calendar,.camera,.profile]) { destination in
                    Button {
                        searchFocused = false
                        animate { overlay = nil; selectedEvent = nil; plusOpen = false; addedEvent = nil; searchOpen = false; query = ""; tab = destination }
                    } label: {
                        VStack(spacing:3) {
                            Image(systemName:destination.symbol).font(.system(size:19))
                            Text(destination.rawValue).font(Brand.body(11).weight(.semibold))
                        }.frame(maxWidth:.infinity,minHeight:48)
                            .background(tab == destination ? Color.fomoLilac.opacity(night ? 0.22 : 0.65) : .clear,in:.capsule)
                    }.accessibilityAddTraits(tab == destination ? [.isSelected] : [])
                }
            }.padding(4).background { glass }
            Button { searchFocused = false; animate { plusOpen.toggle() } } label: {
                Image(systemName:"plus").rotationEffect(.degrees(plusOpen ? 45 : 0)).frame(width:54,height:54)
                    .foregroundStyle(plusOpen ? .white : Color.fomoText)
                    .background(plusOpen ? Color.fomoBrand : Color.fomoCard,in:.circle)
            }.accessibilityLabel(plusOpen ? "Close menu" : "Open menu")
        }.buttonStyle(.plain)
    }

    private var glass: some View {
        Capsule()
            .fill(.ultraThinMaterial)
            .overlay {
                if reduceTransparency {
                    Capsule().fill(night ? Color(white: 0.12) : .white)
                }
                Capsule().strokeBorder(.white.opacity(night ? 0.15 : 0.7), lineWidth: 1)
            }
    }

    private func tool(_ item: HeaderOverlay, symbol: String) -> some View {
        Button(item.rawValue, systemImage: symbol) {
            searchFocused = false
            overlay = item
        }
        .labelStyle(.iconOnly)
        .font(.system(size: 17, weight: .medium))
        .frame(width: 44, height: 44)
        .background { glass }
        .overlay {
            if item == .notifications {
                Circle().fill(Color.fomoClay).frame(width:8,height:8).offset(x:7,y:-8).allowsHitTesting(false)
            }
        }
        .buttonStyle(.plain)
    }

    private var destinationScreen: some View {
        ProfileScreen(name:displayName,school:school,
                      interests:savedInterests.split(separator:",").map(String.init),event:allEvents.first,settings:{ overlay = .settings },
                      edit:{ editingInterests = true },
                      trophies:{ justSaved = false; openMemory = nil; tab = .trophies },
                      calendar:{ tab = .calendar },people:{ communitySection = "Discover"; overlay = .community })
    }

    private func animate(_ update: () -> Void) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.85)) { update() }
    }
}
