import SwiftUI
import MapKit
import PhotosUI
import CryptoKit

struct FomoEvent: Identifiable, Codable {
    var id = UUID()
    var category: String
    var title: String
    var place: String
    var date: Date
    var about: String
    var tags: [String]
    var source: String = "FOMO"
    var price: String = "Free"
    var yours = false
    var link: URL?
    var cover: String?
    var imageURL: URL?
    var host: String?
    var dateOnly: Bool?
    var demoCover: String?
    var demoOrganiserLogo: String?
    var latitude: Double?
    var longitude: Double?
    static let calendar = Calendar.current
    static let samples: [Self] = {
        let rows = [
            ("Design","Design After Hours","Shoreditch",0,18,30,["Community","All levels"],"Luma","Free",51.525,-0.077),
            ("Tech","AI Builders Night","Old Street",3,18,0,["AI","Early career"],"Meetup","Free",51.525,-0.087),
            ("Social","Founders Brunch","King’s Cross",1,11,0,["Startups","Community"],"Luma","Free",51.531,-0.124),
            ("Talks","Product Design Meetup","Farringdon",5,18,0,["Design","Product","Early career"],"Eventbrite","£5",51.52,-0.105),
            ("Art","Open Sketchbook Social","Westminster",-7,14,0,["Art","Student"],"Meetup","Free",51.497,-0.136),
            ("Music","Late Set","Southwark",-14,19,30,["Community","Media"],"FOMO","£8",51.505,-0.093)]
        return rows.map { category,title,place,offset,hour,minute,tags,source,price,lat,lon in
            let day = calendar.date(byAdding:.day,value:offset,to:Date())!
            return Self(category:category,title:title,place:place,date:calendar.date(bySettingHour:hour,minute:minute,second:0,of:day)!,about:"A \(category.lowercased()) gathering in \(place). Come solo or go with a group.",tags:tags,source:source,price:price,demoCover:["Design After Hours":"crowd-hall","AI Builders Night":"crowd-hall","Founders Brunch":"ballroom","Product Design Meetup":"ballroom","Open Sketchbook Social":"crowd-hall","Late Set":"crowd-hall"][title],demoOrganiserLogo:["Design After Hours":"vux","AI Builders Night":"dd","Founders Brunch":"vux","Open Sketchbook Social":"vux","Late Set":"vux"][title],latitude:lat,longitude:lon)
        }
    }()
    static let researched: [Self] = {
        guard let url = Bundle.main.url(forResource:"ParallelEvents",withExtension:"json") else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do { return try decoder.decode([Self].self, from: Data(contentsOf: url)) }
        catch { assertionFailure("Invalid bundled Parallel event data: " + error.localizedDescription); return [] }
    }()
    static let savedURL = URL.documentsDirectory.appending(path:"my-events.json")
    var labels: [String] { [category] + tags }
    var timePlace: String { (dateOnly == true ? date.formatted(date:.abbreviated,time:.omitted) : date.formatted(date:.omitted,time:.shortened)) + " · " + place }
}

let eventTypes = ["Hackathons","Talks","Seminars","Workshops","Networking","Meetups","Conferences","Socials"]
private let filterGroups = [
    ("Event type",eventTypes),
    ("Industry",["Tech","Design","Finance","Health","Education","Media"]),
    ("Interests",["AI","Startups","Product","Climate","Community","Women in tech","Art"]),
    ("Experience level",["Student","Early career","Mid","Senior"]),
    ("When",["Today","This week","Weekend","This month"]),
    ("Price",["Free","Paid"])
]

func matchesEvent(_ event:FomoEvent, tags:Set<String>,query:String) -> Bool {
    let cal = Calendar.current
    let term = query.trimmingCharacters(in:.whitespacesAndNewlines)
    guard term.isEmpty || ([event.title,event.place]+event.labels).contains(where:{$0.localizedCaseInsensitiveContains(term)}) else { return false }
    return filterGroups.allSatisfy { _,options in
        let selected = tags.intersection(options)
        return selected.isEmpty || selected.contains { tag in
            switch tag {
            case "Today": return cal.isDateInToday(event.date)
            case "This week": return cal.isDate(event.date,equalTo:.now,toGranularity:.weekOfYear)
            case "This month": return cal.isDate(event.date,equalTo:.now,toGranularity:.month)
            case "Weekend": return cal.isDateInWeekend(event.date)
            case "Free": return event.price == "Free"
            case "Paid": return event.price != "Free" && event.price != "Price unspecified"
            case let type where eventTypes.contains(type):
                let words = ([event.title,event.category] + event.tags).joined(separator:" ").lowercased()
                let stem = type == "Networking" ? "network" : String(type.lowercased().dropLast())
                return words.contains(stem)
            default: return event.labels.contains(tag)
            }
        }
    }
}

struct Chip: View {
    let label:String
    var selected:Bool
    let action:()->Void
    var body: some View {
        Button(action:action) { Text(label).font(Brand.body(14).weight(.semibold)).padding(.horizontal,13).frame(minHeight:44) }.buttonStyle(.plain)
            .foregroundStyle(selected ? Color.white : Color.fomoText).background(selected ? Color.fomoBrand : Brand.paper,in:.capsule)
    }
}

struct ChipWrap: Layout {
    func layout(_ width:CGFloat,_ views:Subviews) -> ([CGPoint],CGSize) {
        var x:CGFloat = 0, y:CGFloat = 0, h:CGFloat = 0
        var points = [CGPoint]()
        for view in views {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += h + 7; h = 0 }
            points.append(.init(x:x,y:y)); x += size.width + 6; h = max(h,size.height)
        }
        return (points,CGSize(width:width,height:y+h))
    }
    func sizeThatFits(proposal:ProposedViewSize,subviews:Subviews,cache:inout ()) -> CGSize { layout(proposal.width ?? 350,subviews).1 }
    func placeSubviews(in bounds:CGRect,proposal:ProposedViewSize,subviews:Subviews,cache:inout ()) {
        for (view,point) in zip(subviews,layout(bounds.width,subviews).0) { view.place(at:.init(x:bounds.minX+point.x,y:bounds.minY+point.y),proposal:.unspecified) }
    }
}

struct EventFilters: View {
    @Binding var selected:Set<String>
    var count:Int
    var done:()->Void
    var body:some View {
        VStack(spacing:16) {
            HStack { Text("Filters").font(Brand.title(27)); Spacer(); Button("Close",systemImage:"xmark",action:done).labelStyle(.iconOnly) }
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    ForEach(filterGroups,id:\.0) { name,options in
                        Text(name).font(Brand.title(16))
                        ChipWrap { ForEach(options,id:\.self) { value in
                            Chip(label:value,selected:selected.contains(value)) { if !selected.insert(value).inserted { selected.remove(value) } }
                        } }
                    }
                }
            }
            HStack { Button("Clear all") { selected.removeAll() }.font(Brand.body(15).weight(.semibold)).foregroundStyle(Color.fomoText); Button("Show \(count) events",action:done).buttonStyle(FilledPill()) }
        }.padding(20).background(Brand.ground)
    }
}

struct EventListCard: View {
    let event:FomoEvent
    var search = false
    let open:()->Void
    var body:some View {
        Button(action:open) {
            HStack(spacing:12) {
                if search { EventCover(event:event).frame(width:65,height:78).clipShape(.rect(cornerRadius:11)) }
                else {
                    VStack { Text(event.date.formatted(.dateTime.day())).font(Brand.title(22)); Text(event.date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(Brand.body(11)) }
                        .frame(width:52,height:65).foregroundStyle(Brand.plum).background(event.category == "Social" ? Brand.clay.opacity(0.55) : event.category == "Tech" ? Brand.sage : Brand.blue,in:.rect(cornerRadius:13))
                }
                VStack(alignment:.leading,spacing:5) {
                    Text(event.title).font(Brand.title(17))
                    Text(event.timePlace).font(Brand.body(13))
                    HStack { ForEach(Array(event.labels.prefix(2)),id:\.self) { Text($0).font(Brand.body(11)).padding(4).foregroundStyle(Brand.plum).background(Brand.sage,in:.capsule) } }
                    if search { Text("From " + event.source + " · " + event.price).font(Brand.body(11)).foregroundStyle(Color.fomoMuted) }
                }
                Spacer(minLength:0)
            }.padding(11).frame(maxWidth:.infinity,alignment:.leading).background(Brand.paper,in:.rect(cornerRadius:19)).shadow(color:.black.opacity(0.05),radius:5,y:3)
        }.buttonStyle(.plain)
    }
}

private actor ListingCoverStore {
    static let shared = ListingCoverStore()
    private let images = NSCache<NSURL, UIImage>()
    private var pending: [URL: Task<UIImage?, Never>] = [:]

    init() { images.totalCostLimit = 40 * 1024 * 1024 }

    func image(direct: URL?, listing: URL?) async -> UIImage? {
        guard let key = direct ?? listing else { return nil }
        if let image = images.object(forKey: key as NSURL) { return image }
        if let task = pending[key] { return await task.value }
        let task = Task<UIImage?, Never> {
            if let direct, let photo = await Self.download(direct) { return photo }
            guard let listing, let cover = await Self.socialImage(listing), cover != direct else { return nil as UIImage? }
            return await Self.download(cover)
        }
        pending[key] = task
        let photo = await task.value
        pending[key] = nil
        if let photo { images.setObject(photo, forKey: key as NSURL, cost: Int(photo.size.width * photo.size.height * 4)) }
        return photo
    }

    private static func download(_ url: URL) async -> UIImage? {
        guard url.scheme == "https",
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = UIImage(data: data) else { return nil }
        return await image.byPreparingThumbnail(ofSize: CGSize(width: 960, height: 960)) ?? image
    }

    private static func socialImage(_ listing: URL) async -> URL? {
        // Listings from Parallel sometimes publish the cover only in their social preview.
        let publishers = ["meetup.com", "eventbrite.com", "eventbrite.co.uk", "lu.ma", "luma.com"]
        guard listing.scheme == "https", let host = listing.host?.lowercased(),
              publishers.contains(where: { host == $0 || host.hasSuffix("." + $0) }),
              let (data, response) = try? await URLSession.shared.data(for: URLRequest(url: listing, timeoutInterval: 8)),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let html = String(data: data, encoding: .utf8) else { return nil }
        for tag in html.matches(of: /(?i)<meta\s+[^>]*>/) {
            let attributes = tag.output.matches(of: /(?i)([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/)
            var fields: [String: String] = [:]
            for attribute in attributes {
                fields[attribute.1.lowercased()] = String(attribute.2 ?? attribute.3 ?? "")
            }
            guard ["og:image", "twitter:image"].contains(fields["property"] ?? fields["name"] ?? ""),
                  let value = fields["content"]?.replacingOccurrences(of: "&amp;", with: "&"),
                  let url = URL(string: value, relativeTo: listing)?.absoluteURL, url.scheme == "https" else { continue }
            return url
        }
        return nil
    }
}

struct EventCover: View {
    let event: FomoEvent
    @State private var loaded: (id: UUID, photo: UIImage)?

    var body: some View {
        GeometryReader { geo in
            Group {
                if let cover = event.cover, let image = UIImage(contentsOfFile: URL.documentsDirectory.appending(path: cover).path) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else if let loaded, loaded.id == event.id {
                    Image(uiImage: loaded.photo).resizable().scaledToFill()
                } else if let cover = event.demoCover {
                    DemoPicture(name: cover)
                } else {
                    EventArtwork(category: event.tags.first ?? event.category)
                }
            }.frame(width: geo.size.width, height: geo.size.height).clipped()
        }
        .task(id: event.id) {
            if let image = await ListingCoverStore.shared.image(direct: event.imageURL, listing: event.source == "Parallel" ? event.link : nil),
               !Task.isCancelled { loaded = (event.id, image) }
        }
    }
}

struct SearchResults: View {
    var events:[FomoEvent]
    @Binding var tags:Set<String>
    var open:(FomoEvent)->Void
    var map:()->Void
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:12) {
                ScrollView(.horizontal) {
                    HStack {
                        Chip(label:"All",selected:tags.isDisjoint(with:eventTypes)) { tags.subtract(eventTypes) }
                        ForEach(eventTypes,id:\.self) { type in
                            Chip(label:type,selected:tags.contains(type)) {
                                let selecting = !tags.contains(type)
                                tags.subtract(eventTypes)
                                if selecting { tags.insert(type) }
                            }
                        }
                    }
                }.scrollIndicators(.hidden)
                HStack {
                    Text("\(events.count) events near you").font(Brand.body(13))
                    Spacer()
                    HStack(spacing:0) { Chip(label:"List",selected:true) {}; Chip(label:"Map",selected:false,action:map) }
                        .background(Brand.paper,in:.capsule)
                }
                ForEach(events) { event in EventListCard(event:event,search:true) { open(event) } }
                if events.isEmpty { Text("No matching events").font(Brand.body(16)) }
            }.padding(16)
        }
    }
}

struct EventCalendar: View {
    var events:[FomoEvent]
    var focus:Date
    var open:(FomoEvent)->Void
    var chat:(FomoEvent)->Void
    var findGroup:(FomoEvent)->Void
    @State private var month = false
    @State private var past = false
    @State private var selected = Calendar.current.startOfDay(for:.now)
    @State private var weekStart = Calendar.current.startOfDay(for:.now)
    private let cal = Calendar.current
    private var first:Date { cal.dateInterval(of:.month,for:selected)!.start }
    private func offset(_ date:Date,_ days:Int)->Date { cal.date(byAdding:.day,value:days,to:date)! }
    private var listed:[FomoEvent] {
        events.filter { event in
            if month { return cal.isDate(event.date,inSameDayAs:selected) }
            if past { return event.date < cal.startOfDay(for:.now) }
            return event.date >= selected && event.date < offset(weekStart,7)
        }.sorted { past ? $0.date > $1.date : $0.date < $1.date }
    }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:14) {
                HStack { Spacer(); HStack(spacing:0) { Chip(label:"Week",selected:!month){ month = false; weekStart = selected }; Chip(label:"Month",selected:month){ month = true } }.padding(2).background(Brand.paper,in:.capsule) }
                if month {
                    VStack(spacing:8) {
                        HStack { Button("‹") { selected = cal.date(byAdding:.month,value:-1,to:first)! }; Spacer(); Text(selected.formatted(.dateTime.month(.wide).year())).bold(); Spacer(); Button("›") { selected = cal.date(byAdding:.month,value:1,to:first)! } }.padding(6)
                        LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:7),spacing:5) {
                            ForEach(["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],id:\.self) { Text($0).font(Brand.body(11)) }
                            ForEach(0..<((cal.component(.weekday,from:first)+5)%7),id:\.self) { _ in Color.clear.frame(height:28) }
                            ForEach(0..<(cal.range(of:.day,in:.month,for:selected)?.count ?? 30),id:\.self) { i in dayCell(offset(first,i)) }
                        }
                        HStack(spacing:12) {
                            ForEach(["Today","Going","Attended"],id:\.self) { label in
                                HStack(spacing:3) { Circle().fill(label == "Today" ? Brand.clay : label == "Going" ? Brand.violet : Brand.olive).frame(width:6,height:6); Text(label).font(Brand.body(11)) }
                            }
                        }.foregroundStyle(Color.fomoMuted)
                    }.padding(12).background(Brand.paper,in:.rect(cornerRadius:20))
                    Text(selected.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(Brand.body(14))
                } else {
                    HStack(spacing:4) { ForEach(0..<7) { i in dayCell(offset(weekStart,i),weekday:true) } }
                    HStack(spacing:0) {
                        ForEach(["Going","Past"],id:\.self) { label in
                            let selected = (label == "Past") == past
                            Button { past = label == "Past" } label: {
                                Text(label).font(Brand.body(14).weight(.semibold))
                                    .frame(maxWidth:.infinity,minHeight:40)
                                    .foregroundStyle(selected ? Color.white : Color.fomoText)
                                    .background(selected ? Color.fomoBrand : .clear,in:.capsule)
                            }.accessibilityAddTraits(selected ? [.isSelected] : [])
                        }
                    }.buttonStyle(.plain).padding(4).background(Brand.paper,in:.capsule)
                        .overlay { Capsule().strokeBorder(Color.fomoBorder) }
                }
                if month || past {
                    ForEach(listed) { event in calendarCard(event) }
                } else {
                    ForEach([true,false],id:\.self) { today in
                        let group = listed.filter { cal.isDateInToday($0.date) == today }
                        if !group.isEmpty {
                            Text(today ? "Today" : "Coming up").font(Brand.title(14)).foregroundStyle(Color.fomoMuted)
                            ForEach(group) { event in calendarCard(event) }
                        }
                    }
                }
                if listed.isEmpty { Text("No events for these dates.").font(Brand.body(14)) }
            }.padding(16)
        } .onAppear {
            selected = cal.startOfDay(for:focus)
            weekStart = selected
        }
    }
    private func calendarCard(_ event:FomoEvent) -> some View {
        let sample = event.yours ? nil : FomoEvent.samples.firstIndex { $0.id == event.id }
        let tint:Color = sample == 0 ? .fomoLilac : sample == 2 ? .fomoBlush : .fomoSage
        return HStack(alignment:.top,spacing:12) {
            Button { open(event) } label: {
                VStack(spacing:2) {
                    Text(event.date.formatted(.dateTime.day())).font(Brand.title(22))
                    Text(event.date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(Brand.body(11).weight(.semibold))
                }.frame(width:56,height:64).foregroundStyle(Brand.plum).background(tint,in:.rect(cornerRadius:17))
            }
            VStack(alignment:.leading,spacing:6) {
                Button { open(event) } label: {
                    VStack(alignment:.leading,spacing:3) {
                        Text(event.title).font(Brand.title(17))
                        Text(event.timePlace).font(Brand.body(13)).foregroundStyle(Color.fomoMuted)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }
                if sample == 0 || sample == 2 {
                    HStack(spacing:6) {
                        DemoFaces(people:sample == 0 ? ["amira","sara","maya"] : ["amira","sara"],size:24)
                        Text(sample == 0 ? "Your group of 3 is in" : "Waiting for 1 to accept").font(Brand.body(12).weight(.semibold))
                        if sample == 0 {
                            Spacer(minLength:0)
                            Button("Chat") { chat(event) }.font(Brand.body(12).weight(.semibold)).padding(.horizontal,11).padding(.vertical,6).foregroundStyle(.white).background(Color.fomoBrand,in:.capsule)
                        }
                    }
                } else if sample == 1 {
                    HStack {
                        Text("Going solo").padding(.horizontal,10).padding(.vertical,5).background(Color.fomoLilac.opacity(0.4),in:.capsule)
                        Button("Find a group") { findGroup(event) }.foregroundStyle(Color.fomoAccent)
                    }.font(Brand.body(12).weight(.semibold))
                }
            }
        }.buttonStyle(.plain).padding(12).frame(maxWidth:.infinity,alignment:.leading)
            .background(Brand.paper,in:.rect(cornerRadius:22)).shadow(color:.black.opacity(0.05),radius:7,y:4)
    }
    private func dayCell(_ date:Date,weekday:Bool = false)->some View {
        let active = cal.isDate(selected,inSameDayAs:date)
        return Button { selected = cal.startOfDay(for:date) } label: {
            VStack(spacing:3) {
                if weekday { Text(date.formatted(.dateTime.weekday(.abbreviated))).font(Brand.body(11)) }
                Text(date.formatted(.dateTime.day())).font(Brand.body(14).weight(.semibold))
                Circle().fill(cal.isDateInToday(date) ? Brand.clay : events.contains { cal.isDate($0.date,inSameDayAs:date) } ? (date < cal.startOfDay(for:.now) ? Brand.olive : Brand.violet) : .clear).frame(width:5,height:5)
            }.frame(maxWidth:.infinity,minHeight:weekday ? 56 : 31).foregroundStyle(active ? Color.white : Color.fomoText).background(active ? Color.fomoBrand : Brand.paper,in:.rect(cornerRadius:14))
        }
    }
}

struct AddEventForm:View {
    var save:(FomoEvent)throws->Void
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var place = ""
    @State private var about = ""
    @State private var link = ""
    @State private var category = "Social"
    @State private var date = Date()
    @State private var cover:PhotosPickerItem?
    @State private var image:UIImage?
    @State private var error:String?
    @State private var saving = false
    @State private var placingPin = false
    @State private var pin: CLLocationCoordinate2D?
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:13) {
                HStack { Button("Close",systemImage:"xmark"){ dismiss() }.labelStyle(.iconOnly); Text("Add your event").font(Brand.title(25)) }
                PhotosPicker(selection:$cover,matching:.images) {
                    if let image { Image(uiImage:image).resizable().scaledToFit().frame(maxWidth:.infinity,maxHeight:118) }
                    else { Label("Add a cover photo",systemImage:"camera").frame(maxWidth:.infinity,minHeight:92).overlay { RoundedRectangle(cornerRadius:16).stroke(style:StrokeStyle(lineWidth:1,dash:[4])) } }
                }
                field("Event name","Sunday Chai Social",$name)
                HStack { DatePicker("Date",selection:$date,displayedComponents:.date); DatePicker("Time",selection:$date,displayedComponents:.hourAndMinute) }.font(Brand.body(13))
                field("Location","Shoreditch, London",$place)
                DisclosureGroup("Adjust map pin",isExpanded:$placingPin) {
                MapReader { proxy in
                    Map(initialPosition: .region(MKCoordinateRegion(center: .init(latitude: 51.513, longitude: -0.107), span: .init(latitudeDelta: 0.075, longitudeDelta: 0.09)))) {
                        if let pin { Marker("Event location", coordinate: pin).tint(Brand.plum) }
                    }
                    .onTapGesture { point in pin = proxy.convert(point, from: .local) }
                }.frame(height: 150).clipShape(.rect(cornerRadius: 12))
                }.font(Brand.body(13))
                Text("Type (picks your sticker)").font(Brand.body(14))
                ChipWrap { ForEach(["Design","Tech","Social","Talks","Art","Music"],id:\.self) { label in Chip(label:label,selected:category == label){ category = label } } }
                field("About","What’s happening?",$about)
                field("Event link (optional)","Luma, Eventbrite or Meetup link",$link).textInputAutocapitalization(.never)
                if let error { Text(error).font(Brand.body(13)) }
                Button(saving ? "Adding…" : "Add to map") { Task { await submit() } }.buttonStyle(FilledPill()).disabled(saving || name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || place.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            }.padding(20)
        }.background(Brand.ground).interactiveDismissDisabled(saving)
            .task(id:cover) { if let cover,let data = try? await cover.loadTransferable(type:Data.self),!Task.isCancelled { image = UIImage(data:data) } }
    }
    private func field(_ label:String,_ hint:String,_ value:Binding<String>)->some View {
        VStack(alignment:.leading,spacing:6) { Text(label).font(Brand.body(14)); TextField(hint,text:value,axis:.vertical).padding(11).background(Brand.paper,in:.rect(cornerRadius:12)) }
    }
    @MainActor private func submit() async {
        guard !saving else { return }
        saving = true; defer { saving = false }
        let url = URL(string:link)
        if !link.isEmpty && (!(["https","http"].contains(url?.scheme?.lowercased() ?? "")) || url?.host == nil) { error = "Enter a full event link beginning with https://."; return }
        var event = FomoEvent(category:category,title:name,place:place,date:date,about:about,tags:[],price:"Price unspecified",yours:true,link:url,latitude:pin?.latitude,longitude:pin?.longitude)
        do {
            if let data = image?.jpegData(compressionQuality:0.8) {
                let filename = "cover-" + event.id.uuidString + ".jpg"
                try data.write(to:URL.documentsDirectory.appending(path:filename),options:.atomic); event.cover = filename
            }
            try save(event)
        } catch { self.error = error.localizedDescription }
    }
}

private struct PublishedListing: Decodable {
    let id, title, type, area, start: String
    let url, image: URL?
    let tags: [String]?
    let host, price, about: String?
    let lat, lng: Double?
    let dateOnly: Bool?

    var event: FomoEvent? {
        guard let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds:start.contains(".")).parse(start) else { return nil }
        let bytes = Array(SHA256.hash(data:Data(id.utf8)).prefix(16))
        let stableID = bytes.withUnsafeBytes { $0.loadUnaligned(as:uuid_t.self) }
        return FomoEvent(id:UUID(uuid:stableID),category:type,title:title,place:area,date:date,
                         about:about.flatMap { $0.isEmpty ? nil : $0 } ?? "See the original listing for the full description.",
                         tags:tags ?? [],source:"Parallel",price:price ?? "See listing",link:url,
                         imageURL:image,host:host,dateOnly:dateOnly,latitude:lat,longitude:lng)
    }
}

extension FomoEvent {
    static func loadPublishedEvents() async throws -> [Self] {
        struct Feed: Decodable { let events: [PublishedListing] }
        let endpoint = URL(string:"https://fomoevent.netlify.app/.netlify/functions/events")!
        let (data,response) = try await URLSession.shared.data(from:endpoint)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Feed.self,from:data).events.compactMap(\.event)
    }
}
