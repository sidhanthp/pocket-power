import SwiftUI
import ServiceManagement

struct Buddy: View {
    let r: Reading
    var body: some View {
        ZStack {
            Capsule().frame(width:5,height:9).offset(x:16)
            RoundedRectangle(cornerRadius:7).fill(r.charging ? Color.mint : r.plugged ? .orange : .cyan)
                .overlay(RoundedRectangle(cornerRadius:7).stroke(lineWidth:1.7))
            HStack(spacing:8) {
                ForEach(0..<2) { _ in Capsule().frame(width:r.plugged && !r.charging ? 5 : 3,height:r.charging ? 5 : 3) }
            }.offset(y:-2)
            Capsule().trim(from:0.0,to:0.5).stroke(style:StrokeStyle(lineWidth:1.7,lineCap:.round)).frame(width:6,height:4).offset(y:3)
            HStack(spacing:14) { ForEach(0..<2) { _ in Capsule().fill(.pink.opacity(0.65)).frame(width:4,height:2) } }.offset(y:3)
        }.foregroundStyle(Color(red:0.09,green:0.18,blue:0.19)).frame(width:30,height:21).rotationEffect(.degrees(r.charging ? -7 : 0)).padding(.trailing,5)
    }
}

struct Panel: View {
    @ObservedObject var model: Pocket
    @Environment(\.colorScheme) var theme
    @State var settings = false
    @State var login = SMAppService.mainApp.status == .enabled
    @State var error = ""
    var r: Reading { model.latest }
    var green: Color { theme == .dark ? .mint : Color(red:0,green:0.46,blue:0.34) }
    var coral: Color { theme == .dark ? Color(red:1,green:0.63,blue:0.49) : Color(red:0.7,green:0.23,blue:0.11) }
    func metric(_ label:String, _ value:Double?, _ tint:Color) -> some View {
        VStack(alignment:.leading,spacing:3) {
            Text(label).font(.system(size:12,weight:.semibold))
            HStack(alignment:.firstTextBaseline,spacing:3) {
                Text(display(value)).font(.system(size:30,weight:.semibold,design:.rounded)).monospacedDigit()
                Text("W").font(.system(size:15,weight:.medium))
            }
        }.foregroundStyle(tint).frame(maxWidth:.infinity,alignment:.leading)
    }
    @State private var cursor: Double?
    @State private var hovered: String?
    func stats(_ key: KeyPath<Reading,Double?>) -> String {
        let values = model.history.compactMap { $0[keyPath:key] }
        guard !values.isEmpty else { return "Waiting for a reading" }
        return "Recent average  \(display(values.reduce(0,+)/Double(values.count))) W\nPeak  \(display(values.max())) W  ·  Low  \(display(values.min())) W"
    }
    var apps: some View {
        VStack(spacing:6) {
            Button { model.expanded.toggle() } label: {
                HStack {
                    Text("Top energy users").fontWeight(.semibold)
                    Spacer()
                    Text(model.expanded ? "Less" : "More").font(.caption)
                    Image(systemName:model.expanded ? "chevron.up" : "chevron.down").font(.caption2)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).help("Estimated process power over the last sample. Includes app helpers where identifiable. Display and other hardware power may be missing.")
            if model.consumers.isEmpty { Text("Sampling activity…").foregroundStyle(.secondary).font(.caption) }
            ForEach(model.consumers.prefix(model.expanded ? 5 : 3)) { app in
                HStack(spacing:7) {
                    if let icon = app.icon { Image(nsImage:icon).resizable().frame(width:19,height:19) }
                    else { Image(systemName:"terminal").foregroundStyle(.secondary).frame(width:19,height:19) }
                    Text(app.name).lineLimit(1).truncationMode(.middle)
                    Spacer(minLength:3)
                    Capsule().fill(coral.opacity(0.13)).frame(width:48,height:5)
                        .overlay(alignment:.leading) { Capsule().fill(coral.opacity(0.83)).frame(width:max(2,48*app.watts/(model.consumers.first?.watts ?? 1))) }
                    Text(String(format:"%.2f W",app.watts)).monospacedDigit().frame(minWidth:51,alignment:.trailing)
                }.font(.system(size:12,weight:.medium)).padding(.vertical,2)
                .background(RoundedRectangle(cornerRadius:6).fill(coral.opacity(hovered == app.id ? 0.10 : 0)).padding(.horizontal,-5))
                .contentShape(Rectangle()).onHover { inside in
                    if inside { hovered = app.id } else if hovered == app.id { hovered = nil }
                }.help(app.name + "\n" + app.details + "\n100% CPU represents one core.")
            }
            Text(model.consumers.first(where: { $0.id == hovered })?.details ?? "Estimated watts · Hover for CPU and memory")
                .lineLimit(1).minimumScaleFactor(0.85).font(.system(size:11)).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    var chart: some View {
        let points = model.history
        let target = r.date.addingTimeInterval(-900*(1-(cursor ?? 1)))
        let nearest = points.min { abs($0.date.timeIntervalSince(target)) < abs($1.date.timeIntervalSince(target)) }
        let selected = nearest.flatMap { cursor != nil && abs($0.date.timeIntervalSince(target)) < 8 ? $0 : nil }
        let peak = max(1,ceil((points.map { max($0.load ?? 0,$0.charge ?? 0) }.max() ?? 0)/10))*10
        return VStack(spacing:5) {
            HStack {
                if let sample = selected {
                    Text(sample.date,format:.dateTime.hour().minute().second())
                    Spacer()
                    Text("⚡ \(display(sample.charge)) W").foregroundStyle(green)
                    Text("Mac \(display(sample.load)) W").foregroundStyle(coral)
                } else {
                    Text(cursor == nil ? "Last 15 minutes" : "No sample here")
                    Spacer()
                    Text("0–\(Int(peak)) W")
                }
            }.monospacedDigit()
            Canvas { ctx,size in
                let width = size.width-6, height = size.height-8
                for y in [4,height/2+4,height+4] {
                    var line = Path()
                    line.move(to:.init(x:3,y:y)); line.addLine(to:.init(x:width+3,y:y))
                    ctx.stroke(line,with:.color(.secondary.opacity(0.24)),style:.init(lineWidth:1,dash:[3,4]))
                }
                if let sample = selected {
                    let x = 3+width*(1-r.date.timeIntervalSince(sample.date)/900)
                    ctx.fill(Path(CGRect(x:x-0.5,y:0,width:1,height:size.height)),with:.color(.secondary.opacity(0.55)))
                    for charge in [true,false] {
                        if let w = charge ? sample.charge : sample.load {
                            ctx.fill(Path(ellipseIn:CGRect(x:x-3.5,y:0.5+height*(1-w/peak),width:7,height:7)),with:.color(charge ? green : coral))
                        }
                    }
                }
                for isCharge in [true,false] {
                    let color = isCharge ? green : coral
                    var path = Path(), previous: Date?, end: CGPoint?
                    for item in points {
                        guard let w = isCharge ? item.charge : item.load else { previous = nil; continue }
                        let p = CGPoint(x:3+width*(1-r.date.timeIntervalSince(item.date)/900),y:4+height*(1-w/peak))
                        if let last = previous, item.date.timeIntervalSince(last) < 15 { path.addLine(to:p) }
                        else { path.move(to:p) }
                        previous = item.date; end = p
                    }
                    ctx.stroke(path,with:.color(color),style:.init(lineWidth:2,lineCap:.round,lineJoin:.round))
                    if let p = end,previous != nil {
                        ctx.fill(Path(ellipseIn:CGRect(x:p.x-3,y:p.y-3,width:6,height:6)),with:.color(color))
                    }
                }
            }.frame(height:70).overlay {
                GeometryReader { g in
                    Color.clear.contentShape(Rectangle()).onContinuousHover { phase in
                        switch phase {
                        case .active(let p): cursor = min(1,max(0,(p.x-3)/max(1,g.size.width-6)))
                        case .ended: cursor = nil
                        }
                    }
                }
            }
            HStack { Text("−15m"); Spacer(); Text("−10m"); Spacer(); Text("−5m"); Spacer(); Text("Now") }
        }.font(.system(size:11,weight:.medium)).foregroundStyle(.secondary)
    }
    var body: some View {
        VStack(spacing:14) {
            HStack {
                Buddy(r:r).help("Estimated health  \(r.health.map { "\($0)%" } ?? "–")\n\(r.cycles.map(String.init) ?? "–") battery cycles")
                Text(r.level.map { "\($0)%" } ?? "–").fontWeight(.semibold)
                Spacer()
                Text(r.status).foregroundStyle(.secondary).help("macOS estimate based on current charging and usage")
            }
            HStack(spacing:14) {
                metric("To battery",r.charge,green).contentShape(Rectangle()).help("Power flowing into the battery\n" + stats(\.charge))
                Divider().frame(height:40)
                metric("Mac use",r.load,coral).contentShape(Rectangle()).help("Power running your Mac, including the display\n" + stats(\.load))
            }
            if r.plugged, let a = r.charge, let b = r.load, a+b > 0 {
                GeometryReader { g in
                    ZStack(alignment:.leading) { coral; green.frame(width:g.size.width*a/(a+b)) }.clipShape(Capsule())
                }.frame(height:6).help("\(Int((100*a/(a+b)).rounded()))% to battery · \(100-Int((100*a/(a+b)).rounded()))% to Mac")
            }
            if model.graph { chart }
            HStack {
                Image(systemName:r.plugged ? "powerplug" : "battery.50percent")
                Text(r.plugged ? "Charger input" : "On battery")
                Spacer()
                if r.plugged { Text(display(r.input)+" W").fontWeight(.semibold).monospacedDigit() }
            }.contentShape(Rectangle()).help(r.plugged ? "Power reaching your Mac from the adapter\n" + stats(\.input) : "Your Mac is running on battery power.")
            Divider()
            if model.showApps && !settings { apps; Divider() }
            if settings {
                VStack(alignment:.leading,spacing:10) {
                    Toggle("Compact menu bar",isOn:$model.compact)
                    Toggle("Show top energy users",isOn:$model.showApps)
                    Toggle("Show history",isOn:$model.graph)
                    Toggle("Launch at login",isOn:$login).onChange(of:login) { _,value in
                        do {
                            if value { try SMAppService.mainApp.register() }
                            else { try SMAppService.mainApp.unregister() }
                            error = SMAppService.mainApp.status == .requiresApproval ? "Allow Pocket in Login Items." : ""
                        } catch { self.error = error.localizedDescription }
                        login = SMAppService.mainApp.status == .enabled
                    }
                    if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.secondary) }
                    Text("Est. health  \(r.health.map { "\($0)%" } ?? "–")   ·   \(r.cycles.map(String.init) ?? "–") cycles").foregroundStyle(.secondary)
                }.toggleStyle(.switch).controlSize(.small).frame(maxWidth:.infinity,alignment:.leading)
                Divider()
            }
            HStack {
                Text(r.plugged ? (r.watts.map { "\($0) W adapter" } ?? "Power adapter") : "Battery power")
                .help("Adapter rating reported by macOS. Actual input varies with demand.")
                Spacer()
                Button { settings.toggle() } label: { Image(systemName:settings ? "chevron.up" : "slider.horizontal.3").frame(width:24,height:18) }.help("Settings")
                Button { NSApp.terminate(nil) } label: { Image(systemName:"power").frame(width:20,height:18) }.help("Quit Pocket")
            }.buttonStyle(.plain).foregroundStyle(.secondary).font(.system(size:12,weight:.medium))
        }.padding(18).frame(width:296).fixedSize(horizontal:false,vertical:true)
        .background(theme == .dark ? Color(red:0.09,green:0.14,blue:0.15) : Color(red:1,green:0.98,blue:0.94))
    }
}
