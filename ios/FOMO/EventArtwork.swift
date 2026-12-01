import SwiftUI

enum Brand {
    static let plum = Color(red: 0.231, green: 0.216, blue: 0.392)
    static let violet = Color(red: 0.424, green: 0.388, blue: 0.710)
    static let sage = Color.fomoSage
    static let olive = Color.fomoOlive
    static let clay = Color.fomoClay
    static let blue = Color.fomoBlue
    static let paper = Color.fomoCard
    static let ground = Color.fomoBackground
    static func title(_ size: CGFloat) -> Font { .custom("Urbanist-Regular", size: size, relativeTo: .headline).bold() }
    static func body(_ size: CGFloat) -> Font { .custom("DMSans-9ptRegular", size: size, relativeTo: .body) }
}

struct EventArtwork: View {
    let category: String
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 80)
            let violet = Brand.violet, plum = Brand.plum, clay = Brand.clay, sage = Brand.sage
            let peach = Color(red: 0.95, green: 0.76, blue: 0.61), brown = Color(red: 0.62, green: 0.39, blue: 0.27)
            func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Color, _ radius: Double = 0) {
                context.fill(Path(roundedRect: CGRect(x: x,y: y,width: w,height: h), cornerRadius: radius), with: .color(color))
            }
            func dot(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
                context.fill(Path(ellipseIn: CGRect(x: x-r,y: y-r,width: 2*r,height: 2*r)), with: .color(color))
            }
            func line(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ color: Color, _ width: Double) {
                var path = Path(); path.move(to: a); path.addQuadCurve(to: c, control: b)
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            func person(_ x: Double, _ y: Double, _ r: Double, _ skin: Color, _ shirt: Color) {
                dot(x,y+r*2.7,r*1.5,shirt); dot(x,y,r,skin)
                line(.init(x:x-r*0.32,y:y+1),.init(x:x,y:y+r*0.65),.init(x:x+r*0.32,y:y+1),plum,1.7)
            }
            switch category {
            case "Design":
                box(0,0,100,80,sage); box(15,7,26,40,.white,3); dot(28,20,8,clay); box(55,11,29,40,violet,3)
                person(28,53,11,brown,plum); person(68,55,11,peach,clay)
            case "Social":
                box(0,0,100,80,clay); line(.init(x:0,y:5),.init(x:50,y:30),.init(x:100,y:5),.white,2)
                for (x,y) in [(16,12),(50,18),(83,12)] { dot(Double(x),Double(y),3,.yellow) }
                person(23,48,11,peach,plum); person(49,57,12,clay,violet); person(76,46,12,brown,sage)
            case "Music":
                box(0,0,100,80,plum); dot(21,5,13,violet); dot(78,6,16,brown)
                context.draw(Text("♫").font(.system(size: 32)).foregroundColor(.white), at: .init(x:52,y:24))
                person(31,54,12,peach,sage); person(72,60,11,brown,Brand.blue)
            case "Art":
                box(0,0,100,80,Brand.blue); box(17,8,69,51,plum); box(20,11,63,45,.white); dot(38,27,10,clay)
                var p = Path(); p.move(to:.init(x:46,y:49)); p.addLine(to:.init(x:65,y:16)); p.addLine(to:.init(x:78,y:49)); p.closeSubpath(); context.fill(p,with:.color(Brand.olive))
                person(28,62,10,brown,plum)
            case "Talks":
                box(0,0,100,80,violet); box(24,0,46,80,plum.opacity(0.3)); person(53,46,12,brown,peach); box(77,42,4,38,plum,2); box(75,36,7,14,plum,3)
            default:
                box(0,0,100,80,plum); dot(79,13,10,sage); person(49,38,12,brown,violet); box(23,56,54,23,.white,3); dot(50,66,3,clay); box(13,77,74,4,violet,2)
            }
        }.accessibilityHidden(true)
    }
}

struct DemoPicture: View {
    let name: String
    var body: some View {
        GeometryReader { bounds in
            Image("Demo-" + name).resizable().scaledToFill()
                .frame(width:bounds.size.width,height:bounds.size.height).clipped()
        }.accessibilityHidden(true)
    }
}

struct DemoFaces: View {
    var people = ["amira","sara","maya"]
    var size: CGFloat = 28
    var body: some View {
        HStack(spacing:-5) {
            ForEach(people,id:\.self) { name in
                Group {
                    if name == "sara" || name == "priya" {
                        Text(name == "sara" ? "SA" : "PS").font(Brand.title(size * 0.32)).foregroundStyle(Brand.plum)
                            .frame(maxWidth:.infinity,maxHeight:.infinity).background(name == "sara" ? Color.fomoBlush : .fomoLilac)
                    } else { DemoPicture(name:name) }
                }.frame(width:size,height:size).clipShape(Circle())
                    .overlay { Circle().strokeBorder(Brand.paper) }
            }
        }
    }
}

struct Sticker: View {
    let event: FomoEvent
    private var category: String { event.category }
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            EventCover(event: event).frame(width: 76,height: 65)
                .clipShape(.rect(cornerRadius: 15))
                .overlay { RoundedRectangle(cornerRadius: 15).stroke(.white,lineWidth: 4) }
            HStack(spacing: -2) {
                ForEach([Brand.clay, Brand.olive].indices,id: \.self) { i in
                    Circle().fill(i == 0 ? Brand.clay : Brand.olive).frame(width: 12,height: 12)
                        .overlay { Circle().stroke(.white,lineWidth: 2) }.offset(y:i == 0 ? 3 : -2)
                }
            }.offset(x:4)
        }.overlay(alignment:.top) {
            EventPinLabel(event: event)
                .frame(width: 94, height: 35).offset(y: -19)
                .accessibilityHidden(true)
        }.rotationEffect(.degrees(["Design","Art","Music"].contains(category) ? -7 : 6))
        .padding(.top,14).padding(.horizontal,7).padding(.bottom,6)
        .shadow(color:.black.opacity(0.16),radius:5,y:5)
    }
}

struct EventPinLabel: View {
    let event: FomoEvent
    private var category: String { event.category }
    private var pinLabel: String {
        let tag = event.tags.first ?? category
        guard event.source == "Parallel" else { return category }
        return tag.count <= 9 ? tag : String((tag.split(separator: " ").first ?? "").prefix(9))
    }

    private var labelColor: Color {
        switch category {
        case "Design", "Music": Color(UIColor(hex:0x56631A))
        case "Tech": Color(UIColor(hex:0x2F4C85))
        case "Social", "Art": Color(UIColor(hex:0xA13F31))
        default: Brand.plum
        }
    }
    var body: some View { CurvedPinLabel(text: pinLabel, colour: labelColor) }
}

private struct CurvedPinLabel: View {
    let text: String
    let colour: Color

    var body: some View {
        Canvas { canvas, size in
            let base = UIFont(name: "Urbanist-Regular", size: 23) ?? UIFont.systemFont(ofSize: 23)
            let font = UIFont(descriptor: base.fontDescriptor.withSymbolicTraits(.traitBold) ?? base.fontDescriptor, size: 23)
            let letters = text.map { String($0) as NSString }
            let widths = letters.map { $0.size(withAttributes: [.font: font]).width }
            let tracking: CGFloat = 2
            let length = widths.reduce(0, +) + tracking * CGFloat(max(letters.count - 1, 0))
            let scale = min(88 / 130.0, (size.width - 8) / max(1, length))
            canvas.withCGContext { context in
                UIGraphicsPushContext(context)
                defer { UIGraphicsPopContext() }
                context.translateBy(x: size.width / 2, y: size.height * 0.57)
                context.scaleBy(x: scale, y: scale)
                // Centred form of the handoff's quadratic path M6 46 Q65 16 124 46.
                let curvature: CGFloat = 15 / (59 * 59.0)
                for outline in [true, false] {
                    var cursor = -length / 2
                    for (letter, width) in zip(letters, widths) {
                        let x = cursor + width / 2
                        context.saveGState()
                        context.translateBy(x: x, y: curvature * x * x)
                        context.rotate(by: atan(2 * curvature * x))
                        var attributes: [NSAttributedString.Key: Any] = [
                            .font: font, .foregroundColor: outline ? UIColor.white : UIColor(colour)
                        ]
                        if outline {
                            attributes[.strokeColor] = UIColor.white
                            attributes[.strokeWidth] = -39
                            context.setLineJoin(.round)
                        }
                        letter.draw(at: CGPoint(x: -width / 2, y: -font.ascender), withAttributes: attributes)
                        context.restoreGState()
                        cursor += width + tracking
                    }
                }
            }
        }
    }
}

struct LondonPaperMap: View {
    @Environment(\.colorScheme) var scheme
    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x:size.width/390,y:size.height/800)
            let dark = scheme == .dark
            func road(_ points: [CGPoint], _ colour: Color, _ width: CGFloat) {
                var path = Path(); path.addLines(points); ctx.stroke(path,with:.color(colour),lineWidth:width)
            }
            func park(_ points: [CGPoint]) {
                var path = Path(); path.addLines(points); path.closeSubpath(); ctx.fill(path,with:.color(Brand.sage.opacity(dark ? 0.25 : 1)))
            }
            park([.init(x:250,y:110),.init(x:340,y:122),.init(x:331,y:199),.init(x:260,y:175)])
            park([.init(x:48,y:561),.init(x:130,y:520),.init(x:170,y:580),.init(x:100,y:630)])
            var river = Path(); river.move(to:.init(x:-10,y:558)); river.addCurve(to:.init(x:195,y:605),control1:.init(x:71,y:525),control2:.init(x:115,y:620)); river.addCurve(to:.init(x:405,y:505),control1:.init(x:278,y:595),control2:.init(x:307,y:487))
            ctx.stroke(river,with:.color(Brand.blue.opacity(dark ? 0.4 : 1)),lineWidth:46)
            let street: Color = dark ? Color(white:0.19) : .white
            for (start,end) in [(66,130),(232,189),(328,370)] { road([.init(x:start,y:0),.init(x:end,y:800)],street,7) }
            for (start,end) in [(23,380),(144,225),(331,289),(452,398),(705,762)] { road([.init(x:0,y:start),.init(x:390,y:end)],street,6) }
            let lane = dark ? Color(white:0.15) : Color(white:0.91)
            for (a,b) in [(100,85),(253,492),(649,609)] { road([.init(x:0,y:a),.init(x:390,y:b)],lane,2) }
            road([.init(x:149,y:0),.init(x:292,y:800)],lane,2)
            for (label,x,y) in [("SHOREDITCH",299,173),("WESTMINSTER",100,501),("SOUTHWARK",300,686)] {
                ctx.draw(Text(label).font(Brand.body(10)).tracking(2).foregroundColor(.secondary),at:.init(x:x,y:y))
            }
        }.accessibilityHidden(true)
    }
}
