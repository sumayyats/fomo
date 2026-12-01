import SwiftUI
import Photos
import PhotosUI
import AVFoundation

struct Memory: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var category: String
    var place: String
    var date: Date
    var note: String
    var photo: String?
    static let samples: [Memory] = {
        var result: [Memory] = []
        for (month, count, type) in [(11,7,"Design"),(10,12,"Social"),(9,5,"Talks"),(8,9,"Music")] {
            for i in 0..<count {
                let day = [28,15,15,15,8,8,1][i % 7]
                let category = month == 11 ? ["Tech","Design","Design","Design","Social","Social","Talks"][i] : type
                let title = ["Design":"Design After Hours","Tech":"Sunday Build Club","Social":"Neighbourhood Social","Talks":"Ideas After Work","Music":"Late Set"][category]!
                let date = Calendar.current.date(from: .init(year:2026,month:month,day:day,hour:12))!
                result.append(.init(title:title,category:category,place:"Shoreditch",date:date,note:category == "Design" ? "Walked in with Sam & Maya, met in the blue zone. So glad I went!" : "A day to remember."))
            }
        }
        let recent = result
        for (year, count) in [(2024,9),(2025,31)] {
            for original in recent.prefix(count) {
                var earlier = original
                earlier.id = UUID()
                earlier.date = Calendar.current.date(byAdding:.year,value:year - 2026,to:original.date) ?? original.date
                result.append(earlier)
            }
        }
        return result
    }()
    static let folder = URL.documentsDirectory.appending(path:"Memories",directoryHint:.isDirectory)
}

struct MemoryArt: View {
    let memory: Memory
    var body: some View {
        if let file = memory.photo, let image = UIImage(contentsOfFile:Memory.folder.appending(path:file).path) {
            GeometryReader { geo in
                Image(uiImage:image).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height).clipped()
            }
        } else if memory.photo == nil { DemoPicture(name:"capture") }
        else { EventArtwork(category:memory.category) }
    }
}

struct Polaroid: View {
    let memory: Memory
    let label: String
    let subtitle: String
    var large = false
    var privateNote = true
    var body: some View {
        VStack(alignment:.leading,spacing:large ? 14 : 4) {
            MemoryArt(memory:memory).aspectRatio(large ? 1.08 : 1.38,contentMode:.fit)
                .clipShape(.rect(cornerRadius:3))
                .overlay(alignment:.bottomTrailing) {
                    if large && privateNote {
                        AttendanceStamp(memory: memory)
                            .offset(x: 7, y: 20)

                    }
                }
            Text(label).padding(.top,large && privateNote ? 7 : 0).font(.custom("Caveat-Regular",size:large ? 27 : 19,relativeTo:.headline).bold()).foregroundStyle(Brand.plum)
            if !subtitle.isEmpty { Text(subtitle).font(Brand.body(large ? 15 : 12)).foregroundStyle(Brand.plum.opacity(0.86)) }
            if large && privateNote {
                HStack {
                    Text(memory.date.formatted(.dateTime.day().month().year())).font(Brand.body(11)).foregroundStyle(Brand.plum.opacity(0.75))
                    Spacer()
                    HStack(spacing:-2) { Circle().fill(Brand.clay); Circle().fill(Brand.olive) }.frame(width:23,height:12)
                }
            }
        }.padding(large ? 16 : 9).frame(maxWidth:.infinity,alignment:.leading)
            .background(.white,in:.rect(cornerRadius:5)).shadow(color:.black.opacity(0.12),radius:5,y:4)
    }
}

private struct AttendanceStamp: View {
    let memory: Memory
    private let ink = Color(UIColor(hex: 0x56631A))
    var body: some View {
        ZStack {
            Circle().fill(.white.opacity(0.94))
            Circle().strokeBorder(ink, lineWidth: 3)
            Circle().inset(by: 8).stroke(ink, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            VStack(spacing: 2) {
                Text(memory.place.uppercased()).font(Brand.title(10)).frame(maxWidth: 68)
                Text(memory.date.formatted(.dateTime.day().month(.abbreviated)).uppercased()).font(Brand.title(20))
                Text("I WAS THERE").font(Brand.title(10))
            }.frame(width: 78).lineLimit(1).minimumScaleFactor(0.5)
        }
        .frame(width: 100, height: 100).foregroundStyle(ink).rotationEffect(.degrees(-12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("I was there, " + memory.place + ", " + memory.date.formatted(date: .long, time: .omitted))
    }
}

struct CameraFlow: View {
    var events: [(title:String,category:String,place:String)]
    @Binding var chosen: String
    var close: () -> Void
    var cards: () -> Void
    var save: (Memory) throws -> Void
    @State private var photo: UIImage?
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var choosingPhoto = false
    @State private var item: PhotosPickerItem?
    @StateObject private var camera = InlineCamera()
    @State private var capturing = false
    @State private var flash = false
    @Environment(\.scenePhase) private var phase
    @State private var permissionDenied = false
    @Environment(\.openURL) private var openURL

    @MainActor private func openCamera() async {
        #if targetEnvironment(simulator)
        return
        #else
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .restricted {
            error = "Camera access is restricted on this iPhone. You can choose a photo instead."
            return
        }
        var allowed = status == .authorized
        if status == .notDetermined { allowed = await AVCaptureDevice.requestAccess(for: .video) }
        guard !Task.isCancelled else { return }
        guard allowed else { permissionDenied = true; return }
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            error = "The camera is unavailable. You can choose a photo instead."
            return
        }
        error = nil
        if !(await camera.start()), !Task.isCancelled {
            error = "The camera could not start. You can choose a photo instead."
        }
        #endif
    }
    @State private var note = ""
    @State private var error: String?
    private var event: (title:String,category:String,place:String) { events.first { $0.title == chosen } ?? events.first ?? ("Event memory", "Social", "London") }
    private var eventPicker: some View {
        Picker("Event",selection:Binding(get: { event.title }, set: { chosen = $0 })) {
            ForEach(Array(Set(events.map { $0.title })).sorted(), id: \.self) { Text($0).tag($0) }
        }
    }

    private var cameraBody: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .top) {
                Color.black.overlay {
                    #if targetEnvironment(simulator)
                    DemoPicture(name: "capture")
                    #else
                    InlinePreview(session: camera.session)
                    #endif
                }
                Text("●  At the event").font(Brand.body(12).weight(.semibold))
                    .foregroundStyle(Brand.plum).padding(8).background(.white, in: .capsule).padding(.top, 14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(.rect(cornerRadius: 28))
            HStack {
                Button { flash.toggle() } label: {
                    Image(systemName: flash ? "bolt.fill" : "bolt.slash").frame(width: 50, height: 50).background(.regularMaterial, in: .circle)
                }.accessibilityLabel(flash ? "Turn flash off" : "Turn flash on")
                Spacer()
                Button {
                    #if targetEnvironment(simulator)
                    choosingPhoto = true
                    #else
                    guard !capturing else { return }
                    capturing = true
                    camera.capture(flash: flash) { image in
                        capturing = false
                        if let image { photo = image }
                        else { error = "Couldn’t take that photo. Try again or choose one from your library." }
                    }
                    #endif
                } label: {
                    Circle().fill(.white).overlay { Circle().strokeBorder(Brand.plum, lineWidth: 5) }.frame(width: 72, height: 72)
                }.accessibilityLabel("Take photo")
                Spacer()
                Button {
                    Task { if !(await camera.flip()) { error = "A second camera is unavailable." } }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera").frame(width: 50, height: 50).background(.regularMaterial, in: .circle)
                }.accessibilityLabel("Switch camera")
            }.padding(.horizontal, 12)
        }.buttonStyle(.plain)
    }

    private var cameraHeader:some View {
        HStack {
            Image("HandoffLogo").resizable().scaledToFit().frame(width:78,height:28).padding(.horizontal,12).padding(.vertical,7).background(Brand.paper,in:.capsule)
            Spacer()
            Button(action:close) { Image(systemName:"xmark").frame(width:44,height:44).background(.regularMaterial,in:.circle) }.accessibilityLabel("Close camera")
        }
    }

    var body: some View {
        Group {
            if let photo {
                ScrollView {
                  VStack(alignment:.leading,spacing:16) {
                    cameraHeader.padding(.bottom,14)
                    VStack(alignment:.leading,spacing:12) {
                        Color.clear.aspectRatio(1, contentMode:.fit).overlay {
                            Image(uiImage:photo).resizable().scaledToFill()
                        }.clipped().overlay(alignment:.bottomTrailing) {
                            AttendanceStamp(memory: Memory(title:event.title,category:event.category,place:event.place,date:.now,note:"")).scaleEffect(0.75,anchor:.bottomTrailing)
                        }
                        Text(event.title).font(.custom("Caveat-Regular",size:30).bold()).foregroundStyle(Brand.plum)
                        Text(Date.now.formatted(.dateTime.day().month(.abbreviated)) + " · " + event.place).font(Brand.body(13)).foregroundStyle(Brand.plum)
                        TextField("Write a little note…",text:$note,axis:.vertical).font(.custom("Caveat-Regular",size:22)).foregroundStyle(Brand.plum).colorScheme(.light)
                    }.padding(14).background(.white,in:.rect(cornerRadius:5)).overlay(alignment:.top) { Rectangle().fill(Color.fomoSage.opacity(0.8)).frame(width:86,height:18).offset(y:-9) }.shadow(radius:4).rotationEffect(.degrees(-2))

                Spacer(minLength:20)
                Button("Save to my cards") {
                    do {
                        var memory = Memory(title:event.title,category:event.category,place:event.place,date:.now,note:note)
                        do {
                            guard let data = photo.jpegData(compressionQuality:0.8) else { throw CocoaError(.fileWriteUnknown) }
                            try FileManager.default.createDirectory(at:Memory.folder,withIntermediateDirectories:true)
                            let name = memory.id.uuidString + ".jpg"
                            try data.write(to:Memory.folder.appending(path:name),options:.atomic); memory.photo = name
                        }
                        try save(memory)
                    } catch { self.error = error.localizedDescription }
                }.buttonStyle(FilledPill())
                Button { self.photo = nil; item = nil } label: { Text("Retake").frame(maxWidth:.infinity,minHeight:48).background(Brand.paper,in:.capsule) }.buttonStyle(.plain)
                if let error { Text(error).font(Brand.body(13)) }
                  }.padding(18)
                }
            } else {
                GeometryReader { geo in
                    ZStack {
                        Brand.ground.ignoresSafeArea()
                        VStack(spacing:12) {
                            cameraHeader
                            eventPicker.pickerStyle(.menu).font(Brand.body(14)).padding(.horizontal,10).background(Brand.paper,in:.capsule)
                            cameraBody.frame(maxWidth:440)
                            HStack(spacing:16) {
                                Button("Upload") { choosingPhoto = true }
                                Button("My cards",action:cards)
                            }.font(Brand.body(15).weight(.semibold)).buttonStyle(.bordered).buttonBorderShape(.capsule)
                            if let error { Text(error).font(Brand.body(13)) }
                        }.padding(18)
                    }.frame(width:geo.size.width,height:geo.size.height)
                }
            }
        }.task(id: phase == .active && photo == nil) {
            if phase == .active && photo == nil { await openCamera() }
            else { camera.stop() }
        }
        .onDisappear { camera.stop() }
        .alert("Allow camera access",isPresented:$permissionDenied) {
            Button("Open Settings") { if let url = URL(string:UIApplication.openSettingsURLString) { openURL(url) } }
            Button("Choose a photo") { choosingPhoto = true }
            Button("Cancel",role:.cancel) {}
        } message: { Text("Turn on Camera for FOMO in Settings to take event photos.") }
        .photosPicker(isPresented:$choosingPhoto,selection:$item,matching:.images)
        .task(id:item) {
            guard let item else { return }
            do {
                guard let data = try await item.loadTransferable(type:Data.self), let decoded = UIImage(data:data) else { throw CocoaError(.fileReadCorruptFile) }
                try Task.checkCancellation(); photo = decoded
            } catch { if !Task.isCancelled { self.error = "Couldn’t load that photo. Choose another image." } }
        }
    }
}

private struct InlinePreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class Surface: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> Surface {
        let surface = Surface()
        surface.preview.videoGravity = .resizeAspectFill
        surface.preview.session = session
        return surface
    }

    func updateUIView(_ view: Surface, context: Context) {}
}

private final class InlineCamera: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "fomo.camera")
    private let output = AVCapturePhotoOutput()
    private var completion: ((UIImage?) -> Void)?

    func start() async -> Bool {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                if session.inputs.isEmpty {
                    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                          let input = try? AVCaptureDeviceInput(device: device) else {
                        continuation.resume(returning: false)
                        return
                    }
                    session.beginConfiguration()
                    session.sessionPreset = .photo
                    guard session.canAddInput(input) else {
                        session.commitConfiguration()
                        continuation.resume(returning: false)
                        return
                    }
                    session.addInput(input)
                    guard session.canAddOutput(output) else {
                        session.removeInput(input)
                        session.commitConfiguration()
                        continuation.resume(returning: false)
                        return
                    }
                    session.addOutput(output)
                    session.commitConfiguration()
                }
                if !session.isRunning { session.startRunning() }
                continuation.resume(returning: session.isRunning)
            }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    func flip() async -> Bool {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                guard completion == nil, let old = session.inputs.first as? AVCaptureDeviceInput,
                      let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: old.device.position == .back ? .front : .back),
                      let input = try? AVCaptureDeviceInput(device: device) else {
                    continuation.resume(returning: false)
                    return
                }
                session.beginConfiguration()
                session.removeInput(old)
                let available = session.canAddInput(input)
                session.addInput(available ? input : old)
                session.commitConfiguration()
                continuation.resume(returning: available)
            }
        }
    }

    func capture(flash: Bool, _ finished: @escaping (UIImage?) -> Void) {
        queue.async { [self] in
            guard session.isRunning, let connection = output.connection(with: .video),
                  completion == nil else {
                DispatchQueue.main.async { finished(nil) }
                return
            }
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            completion = finished
            let settings = AVCapturePhotoSettings()
            if flash && output.supportedFlashModes.contains(.on) { settings.flashMode = .on }
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = error == nil ? photo.fileDataRepresentation().flatMap { UIImage(data: $0) } : nil
        finish(image)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
        if error != nil { finish(nil) }
    }

    private func finish(_ image: UIImage?) {
        queue.async { [self] in
            guard let callback = completion else { return }
            completion = nil
            DispatchQueue.main.async { callback(image) }
        }
    }
}

struct FilledPill: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.font(Brand.body(16).weight(.semibold)).foregroundStyle(.white).padding(.vertical,13)
            .frame(maxWidth:.infinity).background(Color.fomoBrand,in:.capsule).opacity(enabled ? configuration.isPressed ? 0.8 : 1 : 0.45)
    }
}

struct TrophyFlow: View {
    let memories: [Memory]
    @Binding var detail: Memory?
    @State var cards = false
    @State private var yearSelected = false
    @State private var year = 2026
    @State private var month: Int?
    @State private var day: Int?
    @State private var sharing = false
    @State private var badge: Int?
    @Environment(\.accessibilityReduceMotion) private var reduced
    let calendar = Calendar.current
    private var yearItems: [Memory] { memories.filter { calendar.component(.year,from:$0.date) == year } }
    private var monthItems: [Memory] { yearItems.filter { calendar.component(.month,from:$0.date) == month } }
    private let names = ["Bronze","Silver","Regular","First walk-in","Walk-ins","Photo cards","Gold","Platinum","New people"]
    private let values = [1,5,3,1,3,5,10,25,10]
    private let progress = ["3 Oct","14 Nov","31 Oct","10 Oct","7 Nov","1 Nov","3 to go","18 to go","In progress"]
    private let rules = ["Attend one event","Attend five events","Attend three distinct events in a month","Check in with your first group","Check in with three groups","Create five photo cards","Attend ten events","Attend twenty-five events","Connect with ten people"]
    private let colors = [Brand.clay,Color.gray,Brand.olive,Brand.clay,Brand.blue,Brand.violet]
    private var grid: [GridItem] { Array(repeating:GridItem(.flexible(),spacing:14),count:2) }
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                if detail == nil {
                    HStack(spacing:2) {
                        ForEach(["Badges","Cards"],id:\.self) { label in
                            Button {
                                cards = label == "Cards"
                                if !cards { month = nil; day = nil; yearSelected = false }
                            } label: {
                                Text(label).font(Brand.body(14).weight(.semibold)).frame(maxWidth:.infinity,minHeight:42)
                                    .foregroundStyle((label == "Cards") == cards ? Color.white : Color.fomoText)
                                    .background((label == "Cards") == cards ? Color.fomoBrand : .clear,in:.capsule)
                            }
                        }
                    }.padding(4).background(Brand.paper,in:.capsule)
                }
                if let detail {

                    Polaroid(memory:detail,label:detail.title,subtitle:detail.note,large:true)
                        .rotationEffect(.degrees(-2)).padding(6).overlay(alignment:.top) { Rectangle().fill(Brand.sage.opacity(0.88)).frame(width:82,height:16).rotationEffect(.degrees(-5)) }
                    HStack {
                        Button("Back to cards") { cards = true; month = nil; day = nil; self.detail = nil }.buttonStyle(FilledPill())
                        Button { sharing = true } label: { Image(systemName:"square.and.arrow.up").padding(14).background(.regularMaterial,in:.circle) }.accessibilityLabel("Share your memory")
                    }
                } else if let month {
                    Button(day == nil ? "‹  Albums" : "‹  Month album") { if day == nil { self.month = nil } else { day = nil } }
                    Text(day == nil ? calendar.monthSymbols[month-1] + " " + String(year) : calendar.monthSymbols[month-1] + " " + String(day!)).font(Brand.title(28))
                    if day == nil {
                        let groups = Dictionary(grouping:monthItems) { calendar.component(.day,from:$0.date) }
                        
                        albumStack(groups,component:.day) { key in
                            day = key
                            if let group = groups[key], group.count == 1 { detail = group[0] }
                        }
                    } else {
                        LazyVGrid(columns:grid,spacing:16) {
                            ForEach(monthItems.filter { calendar.component(.day,from:$0.date) == day }) { memory in
                                Button { detail = memory } label: { Polaroid(memory:memory,label:memory.title,subtitle:"") }
                            }
                        }
                    }
                } else {
                    HStack { Text(cards ? "Your albums" : "Your milestones").font(Brand.title(28)); Spacer(); if !cards { Text("7 events").font(Brand.body(12)) } }
                    if cards {
                        if yearSelected { Button("‹  Years") { yearSelected = false } }
                        let groups = Dictionary(grouping:yearSelected ? yearItems : memories) { calendar.component(yearSelected ? .month : .year,from:$0.date) }
                        albumStack(groups,component:yearSelected ? .month : .year) { key in
                            if yearSelected { month = key } else { year = key; yearSelected = true }
                        }
                    } else {
                        LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:22) {
                            ForEach(names.indices,id:\.self) { index in
                                Button { badge = index } label: {
                                    VStack(spacing:4) {
                                        medal(index)
                                        Text(names[index]).font(Brand.title(15))
                                        Text(progress[index]).font(Brand.body(12))
                                    }
                                }
                            }
                        }.padding(.vertical,20).padding(.horizontal,8).background(Brand.paper,in:.rect(cornerRadius:26))
                    }
                }
            }.padding(.horizontal,16).padding(.vertical,12)
        }.buttonStyle(.plain)
        .animation(reduced ? nil : .snappy(duration:0.32),value:detail?.id)
        .sheet(isPresented:$sharing) { if let detail { ShareMemory(memory:detail) } }
        .alert(badge.map { names[$0] } ?? "",isPresented:Binding(get:{badge != nil},set:{ if !$0 { badge = nil } })) {
            Button("Done") { badge = nil }
        } message: { if let badge { Text(rules[badge] + " · " + progress[badge]) } }
    }
    private func openDay(_ memory:Memory) {
        year = calendar.component(.year,from:memory.date); month = calendar.component(.month,from:memory.date); day = calendar.component(.day,from:memory.date); cards = true
    }
    private struct Album:Identifiable { let id:Int; let title:String; let memories:[Memory] }
    private func albumStack(_ groups:[Int:[Memory]],component:Calendar.Component,open:@escaping(Int)->Void)->some View {
        let albums = groups.keys.sorted().compactMap { key -> Album? in
            guard let group = groups[key], !group.isEmpty else { return nil }
            let title = component == .year ? String(key) : component == .month ? calendar.monthSymbols[key-1] : String(key) + ordinalSuffix(key)
            return Album(id:key,title:title,memories:group)
        }
        return AlbumStack(items:albums,onOpen:{open($0.id)}) { album in
            VStack(alignment:.leading,spacing:12) {
                HStack { Text(album.title).font(Brand.title(21)); Spacer(); Text("\(album.memories.count) photos").font(Brand.body(13)) }
                MemoryArt(memory:album.memories[0]).clipShape(.rect(cornerRadius:18))
                HStack {
                    Text(String(yearFor(album.memories[0])) + " memories").font(.custom("Caveat-Regular",size:18).bold())
                    Spacer(); Image(systemName:"arrow.right").font(Brand.body(15)).padding(8).foregroundStyle(.white).background(Brand.plum,in:.circle)
                }
            }.padding(16).frame(maxWidth:.infinity,maxHeight:.infinity).foregroundStyle(Brand.plum)
                .background([Color.fomoLilac,.fomoBlue,.fomoBlush,.fomoSage][(albums.firstIndex(where: { $0.id == album.id }) ?? 0) % 4])
        }.frame(height:352+CGFloat(max(0,albums.count-1))*54).id(component)
    }
    private func ordinalSuffix(_ day:Int)->String {
        if (11...13).contains(day) { return "th" }
        return [1:"st",2:"nd",3:"rd"][day % 10] ?? "th"
    }
    private func yearFor(_ memory:Memory)->Int { calendar.component(.year,from:memory.date) }
    private func medal(_ index:Int) -> some View {
        let tint = index < 6 ? colors[index] : Color.gray.opacity(0.45)
        return ZStack {
            Circle().fill(Color.white).overlay { Circle().fill(tint.opacity(0.24)) }.overlay { Circle().strokeBorder(.white,lineWidth:4) }
            Circle().inset(by:8).stroke(tint,lineWidth:3)
            Circle().inset(by:13).stroke(tint,style:StrokeStyle(lineWidth:index % 3 == 1 ? 7 : 2,dash:index % 3 == 1 ? [2,3] : []))
            Circle().inset(by:21).fill(.white.opacity(0.88))
            Text(String(values[index])).font(Brand.title(20)).foregroundStyle(Brand.plum)
        }.aspectRatio(1,contentMode:.fit).frame(maxWidth:96)
            .shadow(color:.black.opacity(0.13),radius:4,y:4)
            .overlay(alignment:.bottomTrailing) { if index < 6 { HStack(spacing:-2) { Circle().fill(Brand.clay).offset(y:5); Circle().fill(Brand.olive) }.frame(width:23,height:12).padding(3) } }
    }
}

struct ShareMemory: View {
    let memory: Memory
    @Environment(\.dismiss) var dismiss
    @State private var shareStatus = ""
    var preview: some View {
        Polaroid(memory:memory,label:memory.title,subtitle:memory.date.formatted(.dateTime.day().month()) + " · " + memory.place + " · fomo",privateNote:false)
    }
    var body: some View {
        ScrollView { VStack(spacing:18) {
            HStack { Text("Share your memory").font(Brand.title(24)); Spacer(); Button("Close",systemImage:"xmark") { dismiss() }.labelStyle(.iconOnly) }
            preview.frame(width:250).rotationEffect(.degrees(-3))
            if let image = rendered() {
                HStack(spacing:14) {
                    ForEach(["Stories","WhatsApp","LinkedIn","More"],id:\.self) { channel in
                        ShareLink(item:Image(uiImage:image),preview:SharePreview(memory.title,image:Image(uiImage:image))) {
                            VStack(spacing:5) {
                                Image(systemName:["Stories":"camera","WhatsApp":"bubble.left","LinkedIn":"briefcase"][channel] ?? "ellipsis")
                                    .frame(maxWidth:.infinity,minHeight:52).foregroundStyle(Brand.plum)
                                    .background(["Stories":Color.fomoBlush,"WhatsApp":.fomoSage,"LinkedIn":.fomoBlue][channel] ?? .fomoLilac,in:.rect(cornerRadius:14))
                                Text(channel).font(Brand.body(12))
                            }
                        }.accessibilityHint("Choose the destination in the iOS share sheet")
                    }
                }.buttonStyle(.plain)
                Button("Save image",systemImage:"square.and.arrow.down") {
                    Task {
                        guard let data = image.jpegData(compressionQuality:0.94) else { shareStatus = "Couldn’t prepare the photo."; return }
                        let status = await PHPhotoLibrary.requestAuthorization(for:.addOnly)
                        guard status == .authorized || status == .limited else { shareStatus = "Allow photo access in Settings to save the image."; return }
                        do {
                            try await PHPhotoLibrary.shared().performChanges {
                                PHAssetCreationRequest.forAsset().addResource(with:.photo,data:data,options:nil)
                            }
                            shareStatus = "Saved to Photos"
                        } catch { shareStatus = "Couldn’t save to Photos. Try again." }
                    }
                }
                .frame(maxWidth:.infinity,minHeight:46).background(Brand.paper,in:.rect(cornerRadius:14))
                Button("Copy image",systemImage:"doc.on.doc") { UIPasteboard.general.image = image; shareStatus = "Copied image" }
                    .frame(maxWidth:.infinity,minHeight:46).background(Brand.paper,in:.rect(cornerRadius:14))
                if !shareStatus.isEmpty { Text(shareStatus).font(Brand.body(13)) }
            }
        }.padding(20) }.background(Brand.ground).presentationDetents([.fraction(0.74),.large]).presentationDragIndicator(.visible)
    }
    @MainActor func rendered() -> UIImage? {
        let renderer = ImageRenderer(content:preview.frame(width:330).padding(12).background(Color.white))
        renderer.scale = 2; return renderer.uiImage
    }
}
