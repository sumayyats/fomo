import SwiftUI

struct DemoAttendee: Identifiable {
    var id:String { name }
    let name:String, role:String, connection:String, color:Color
    var initials:String { name.split(separator:" ").compactMap(\.first).map(String.init).joined() }
    static let all = [
        Self(name:"Sara Ahmed",role:"Product designer",connection:"Studied at Leeds",color:.fomoBlush),
        Self(name:"Maya Iqbal",role:"UX researcher",connection:"Going to Design After Hours",color:.fomoBlue),
        Self(name:"Daniel Okafor",role:"Developer",connection:"Likes AI",color:.fomoSage),
        Self(name:"Priya Shah",role:"Founder",connection:"Met at Founders Brunch",color:.fomoLilac),
        Self(name:"Noor Bello",role:"",connection:"Walked in with you",color:.fomoBlue),
        Self(name:"Omar Hassan",role:"",connection:"Going to AI Builders Night",color:.fomoSage),
        Self(name:"Jay Thomas",role:"Designer",connection:"Likes Design",color:.fomoBlue)
    ]
}

struct InitialTile:View {
    let text:String, color:Color
    var body:some View {
        if !["SA","PS"].contains(text), let person = DemoAttendee.all.first(where:{ $0.initials == text }), let first = person.name.split(separator:" ").first {
            DemoPicture(name:first.lowercased()).frame(width:46,height:46).clipShape(.rect(cornerRadius:16))
        } else { Text(text).font(Brand.title(16)).foregroundStyle(Brand.plum)
            .frame(width:46,height:46).background(color,in:.rect(cornerRadius:16)) }
    }
}

struct CommunityScreen:View {
    @Binding var section:String
    @AppStorage("fomo.followed") private var saved = "Sara Ahmed|Priya Shah|Daniel Okafor|Omar Hassan"
    @State private var query = ""
    var message:(String)->Void
    private var following:Set<String> { Set(saved.split(separator:"|").map(String.init)) }
    private let followers = ["Maya Iqbal","Sara Ahmed","Jay Thomas","Priya Shah","Noor Bello"]
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:14) {
                HStack(spacing:0) {
                    ForEach(["Discover","Following","Followers"],id:\.self) { name in
                        let count = name == "Followers" ? followers.count : following.count
                        Button { section = name } label: {
                            Text(name == "Discover" ? name : "\(name) \(count)").font(Brand.body(13).weight(.semibold)).lineLimit(1)
                                .frame(maxWidth:.infinity,minHeight:42).foregroundStyle(section == name ? Color.white : Color.fomoText)
                                .background(section == name ? Color.fomoBrand : .clear,in:.capsule)
                        }
                    }
                }.padding(3).background(Brand.paper,in:.capsule)
                TextField(section == "Discover" ? "Find people by name or school" : section == "Following" ? "Search people you follow" : "Search your followers",text:$query).padding(12).background(Color.fomoCard,in:.capsule)
                if section == "Discover" { Text("People you may click with").font(Brand.body(14).weight(.semibold)) }
                let people = DemoAttendee.all.filter { person in
                    (section != "Following" || following.contains(person.name)) && (section != "Followers" || followers.contains(person.name)) && (query.isEmpty || [person.name,person.connection].contains { $0.localizedCaseInsensitiveContains(query) })
                }
                ForEach(people) { person in
                    HStack {
                        InitialTile(text:person.initials,color:person.color)
                        Button { message(person.name) } label: {
                            VStack(alignment:.leading,spacing:3) {
                                Text(person.name).font(Brand.title(16))
                                if section == "Discover" { Text(person.role).font(Brand.body(12)) }
                                Text(person.connection).font(Brand.body(11)).foregroundStyle(Color.fomoAccent)
                            }
                        }
                        Spacer(minLength:2)
                        Button(following.contains(person.name) ? "Following" : section == "Followers" ? "Follow back" : "Follow") {
                            var updated = following
                            if !updated.insert(person.name).inserted { updated.remove(person.name) }
                            saved = updated.sorted().joined(separator:"|")
                        }.font(Brand.body(12).weight(.semibold)).padding(9).foregroundStyle(.white).background(Color.fomoBrand,in:.capsule)
                        if section != "Discover" { Button { message(person.name) } label: { Image(systemName:"bubble").frame(width:44,height:44).background(Brand.ground,in:.circle) }.accessibilityLabel("Message " + person.name) }
                    }.padding(12).background(Color.fomoCard,in:.rect(cornerRadius:22))
                }
                if people.isEmpty { Text("No people to show").foregroundStyle(.secondary) }
            }.padding(16)
        }.buttonStyle(.plain)
    }
}

struct ProfileScreen:View {
    let name:String, school:String, interests:[String], event:FomoEvent?
    var settings:()->Void, edit:()->Void, trophies:()->Void, calendar:()->Void, people:()->Void
    @Environment(\.colorScheme) private var scheme
    private var chip:Color { Color(UIColor(hex:scheme == .dark ? 0x2C2A45 : 0xEDEDF8)) }
    private var demo:Bool { name.isEmpty }
    private var visibleName:String { demo ? "Amira Khan" : name }
    private var topics:[String] { demo && interests.isEmpty ? ["Design","AI","Community","Early career"] : interests }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:10) {
                VStack(spacing:0) {
                    ZStack(alignment:.topTrailing) {
                        LinearGradient(colors:[Brand.violet,Color(UIColor(hex:0xA59DE8)),.fomoBlush],startPoint:.leading,endPoint:.trailing)
                        GeometryReader { geo in
                            decoration(.fomoSage,42,36,-12).position(x:41,y:34)
                            decoration(.fomoBlue,34,28,10).position(x:93,y:48)
                            decoration(.fomoClay,38,32,8).position(x:geo.size.width*0.70,y:36)
                        }.accessibilityHidden(true)
                        Button(action:settings) {
                            Image(systemName:"gearshape").frame(width:44,height:44).background(Brand.paper.opacity(0.92),in:.circle)
                        }.padding(10).accessibilityLabel("Settings")
                    }.frame(height:80)
                    VStack(spacing:6) {
                        Text(visibleName.split(separator:" ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased())
                            .font(Brand.title(28)).foregroundStyle(Brand.plum).frame(width:80,height:80)
                            .background(Color.fomoBlush,in:.rect(cornerRadius:28))
                            .overlay { if demo { DemoPicture(name:"amira").clipShape(.rect(cornerRadius:28)) } }
                            .overlay { RoundedRectangle(cornerRadius:28).strokeBorder(Brand.paper,lineWidth:5) }
                            .overlay(alignment:.bottomTrailing) {
                                HStack(spacing:-2) {
                                    Circle().fill(Color.fomoClay).offset(y:6)
                                    Circle().fill(Color.fomoOlive)
                                }.frame(width:28,height:14).offset(x:8)
                            }.rotationEffect(.degrees(-4)).padding(.top,-40)
                        Text(visibleName).font(Brand.title(26))
                        Text(demo ? "Junior product designer · London" : "London").font(Brand.body(13)).foregroundStyle(Color.fomoMuted)
                        if !school.isEmpty || demo {
                            HStack {
                                Text(school.isEmpty ? "University of Leeds" : school).padding(.horizontal,10).padding(.vertical,5).background(chip,in:.capsule)
                                if demo { Text("LinkedIn ✓").padding(.horizontal,10).padding(.vertical,5).background(chip,in:.capsule) }
                            }.font(Brand.body(12).weight(.semibold))
                        }
                        Divider().padding(.top,6)
                        HStack {
                            metric("8","Events",calendar); Divider(); metric("5","Badges",trophies); Divider(); metric("14","People met",people)
                        }.padding(.vertical,4)
                        Divider()
                        HStack {
                            Button(action:edit) { Text("Edit profile").frame(maxWidth:.infinity,minHeight:44).foregroundStyle(.white).background(Color.fomoBrand,in:.capsule) }
                            ShareLink(item:"Meet " + visibleName + " on FOMO") { Text("Share").frame(maxWidth:.infinity,minHeight:44).background(chip,in:.capsule) }
                        }.font(Brand.body(14).weight(.semibold)).padding(.top,5)
                    }.padding(.horizontal,16).padding(.bottom,14)
                }.background(Brand.paper).clipShape(.rect(cornerRadius:30))
                    .shadow(color:.black.opacity(0.10),radius:12,y:6)
                VStack(alignment:.leading,spacing:8) {
                    Text("Into").font(Brand.body(14).weight(.semibold))
                    ChipWrap { ForEach(topics,id:\.self) { value in
                        Text(value).font(Brand.body(13).weight(.semibold)).padding(.horizontal,12).padding(.vertical,7).background(chip,in:.capsule)
                    } }
                }.padding(14).frame(maxWidth:.infinity,alignment:.leading).background(Brand.paper,in:.rect(cornerRadius:22))
                if let event {
                    Button(action:calendar) {
                        HStack {
                            VStack(alignment:.leading,spacing:3) {
                                Text("Next up").font(Brand.body(14).weight(.semibold))
                                Text(event.title + " · " + (Calendar.current.isDateInToday(event.date) ? "Today " + event.date.formatted(date:.omitted,time:.shortened) : event.date.formatted(date:.abbreviated,time:.shortened))).font(Brand.body(13)).foregroundStyle(Color.fomoMuted)
                            }
                            Spacer(); Image(systemName:"chevron.right")
                        }.padding(14).background(Brand.paper,in:.rect(cornerRadius:22))
                    }
                }
            }.padding(.horizontal,18).padding(.vertical,10)
        }.buttonStyle(.plain)
    }
    private func decoration(_ color:Color,_ width:CGFloat,_ height:CGFloat,_ angle:Double)->some View {
        RoundedRectangle(cornerRadius:13).fill(color).overlay { RoundedRectangle(cornerRadius:13).strokeBorder(.white,lineWidth:4) }
            .frame(width:width,height:height).rotationEffect(.degrees(angle))
    }
    private func metric(_ n:String,_ label:String,_ action:@escaping ()->Void)->some View {
        Button(action:action){ VStack { Text(n).font(Brand.title(22)); Text(label).font(Brand.body(12)) }.frame(maxWidth:.infinity) }
    }
}

struct FomoSettings:View {
    @AppStorage("fomo.appearance") private var mode = "System"
    @AppStorage("fomo.textSize") private var size = 0.0
    @AppStorage("fomo.contrast") private var contrast = false
    @AppStorage("fomo.reduceMotion") private var reduced = false
    @AppStorage("fomo.stepFree") private var access = false
    @AppStorage("fomo.publicBadges") private var badges = true
    @AppStorage("fomo.matching") private var matching = true
    @AppStorage("fomo.reminders") private var reminders = true
    @AppStorage("fomo.invites") private var invites = true
    var logout:()->Void
    var body:some View {
        Form {
            Section("Appearance") {
                HStack(spacing:4) {
                    ForEach(["Light","Dark","System"],id:\.self) { option in
                        Button { mode = option } label: { Text(option).font(Brand.body(14).weight(.semibold)).frame(maxWidth:.infinity,minHeight:44)
                            .foregroundStyle(mode == option ? Color.white : Color.fomoText).background(mode == option ? Color.fomoBrand : Brand.ground,in:.capsule) }
                    }
                }.buttonStyle(.plain)
            }
            Section("Accessibility") {
                HStack { Text("Text size"); Slider(value:$size,in:0...2,step:1) }
                Toggle("High contrast",isOn:$contrast); Toggle("Reduce motion",isOn:$reduced); Toggle("Show step-free venues first",isOn:$access)
            }
            Section("Privacy") { Toggle("Show my badges on my profile",isOn:$badges); Toggle("Match me when going solo",isOn:$matching) }
            Section("Notifications") { Toggle("Event reminders",isOn:$reminders); Toggle("Group invites and chat",isOn:$invites) }
            Button("Log out",action:logout).foregroundStyle(.red)
        }.scrollContentBackground(.hidden).tint(.fomoBrand).scrollIndicators(.hidden)
    }
}

struct InboxRow:View {
    let icon:String, tint:Color, title:String, subtitle:String
    var action:()->Void
    var body:some View {
        Button(action:action){ HStack {
            InitialTile(text:icon,color:tint)
            VStack(alignment:.leading,spacing:4){ Text(title).font(Brand.title(16)); Text(subtitle).font(Brand.body(13)).foregroundStyle(.secondary) }
            Spacer(); Image(systemName:"chevron.right").font(.caption)
        }.padding(12).background(Color.fomoCard,in:.rect(cornerRadius:20)) }.buttonStyle(.plain)
    }
}

struct DemoThread:View {
    let name:String, initial:String
    @State private var draft = ""
    @AppStorage private var stored:Data
    init(name:String,initial:String) {
        self.name = name; self.initial = initial
        _stored = AppStorage(wrappedValue:Data(), "fomo.chat."+name)
    }
    private var messages:[String] { (try? JSONDecoder().decode([String].self,from:stored)) ?? [] }
    var body:some View {
        VStack {
            ScrollView { VStack(alignment:.leading,spacing:12){
                HStack { if let person = DemoAttendee.all.first(where:{ $0.name == name }) { InitialTile(text:person.initials,color:person.color) }; Text(initial).padding(12).background(Color.fomoCard,in:.rect(cornerRadius:16)) }
                ForEach(messages.indices,id:\.self) { i in HStack { Spacer(); Text(messages[i]).padding(12).foregroundStyle(.white).background(Color.fomoBrand,in:.rect(cornerRadius:16)) } }
            } }
            HStack { TextField("Message",text:$draft); Button("Send") {
                if let data = try? JSONEncoder().encode(messages + [draft]) { stored = data; draft = "" }
            }.disabled(draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty) }.padding(12).background(Color.fomoCard,in:.capsule)
        }.padding(16)
    }
}
