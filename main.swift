import SwiftUI

class Pocket: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var latest = Reading.read()
    var history: [Reading] = []
    let meter = Meter()
    @Published var consumers: [Consumer] = []
    @Published var expanded = false
    @Published var showApps = !UserDefaults.standard.bool(forKey:"hideApps") {
        didSet { UserDefaults.standard.set(!showApps,forKey:"hideApps") }
    }
    @Published var compact = UserDefaults.standard.bool(forKey:"compact") {
        didSet { UserDefaults.standard.set(compact,forKey:"compact"); render() }
    }
    @Published var graph = !UserDefaults.standard.bool(forKey:"hideGraph") {
        didSet { UserDefaults.standard.set(!graph,forKey:"hideGraph") }
    }
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let pop = NSPopover()
    func applicationDidFinishLaunching(_ note:Notification) {
        item.button?.target = self
        item.button?.action = #selector(toggle)
        pop.behavior = .transient
        let host = NSHostingController(rootView:Panel(model:self))
        host.sizingOptions = [.preferredContentSize]
        pop.contentViewController = host
        pop.contentSize = host.view.fittingSize
        update()
        let timer = Timer(timeInterval:5,repeats:true) { [weak self] _ in self?.update() }
        timer.tolerance = 0.75
        RunLoop.main.add(timer,forMode:.common)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector:#selector(update), name:NSWorkspace.didWakeNotification,object:nil)
    }
    @objc func update() {
        let sample = Reading.read()
        if showApps { consumers = meter.sample() }
        history.removeAll { sample.date.timeIntervalSince($0.date) > 900 || $0.date > sample.date }
        history.append(sample)
        latest = sample
        render()
    }
    func render() {
        guard let button = item.button else { return }
        let r = latest
        let rows = (r.charging ? [("battery.100percent.bolt",r.charge)] : []) + [("laptopcomputer",r.load)]
        let small = compact && rows.count == 2
        let font = NSFont.monospacedDigitSystemFont(ofSize:small ? 10 : 13, weight:.semibold)
        let style:[NSAttributedString.Key:Any] = [.font:font,.foregroundColor:NSColor.black]
        let labels = rows.map { (display($0.1,precise:false)+"W") as NSString }
        let widths = labels.map { ceil($0.size(withAttributes:style).width) + (small ? 17 : 24) }
        let width = small ? widths.max()! : widths.reduce(0,+) + (rows.count == 2 ? 10 : 0)
        let icon = NSImage(size:NSSize(width:width,height:22))
        icon.lockFocus()
        var x:CGFloat = 0
        for (j,row) in rows.enumerated() {
            let y:CGFloat = small ? (j == 0 ? 16.5 : 5.5) : 11
            let w:CGFloat = small ? 14 : 20
            if let symbol = NSImage(systemSymbolName:row.0,accessibilityDescription:nil) {
                let h = min(small ? 10 : 16,w*symbol.size.height/symbol.size.width)
                symbol.draw(in:NSRect(x:x,y:y-h/2,width:w,height:h))
            }
            let size = labels[j].size(withAttributes:style)
            labels[j].draw(at:NSPoint(x:x+w+(small ? 3 : 4),y:round(y-size.height/2)),withAttributes:style)
            if !small { x += widths[j]+10 }
        }
        icon.unlockFocus()
        icon.isTemplate = true
        button.image = icon
        let title = (r.charging ? "To battery \(display(r.charge)) W · " : "")+"Mac use \(display(r.load)) W · "+r.status
        button.toolTip = title
        button.setAccessibilityLabel("Pocket · "+title)
    }
    @objc func toggle() {
        guard let button = item.button else { return }
        if pop.isShown { pop.performClose(nil) }
        else { pop.show(relativeTo:button.bounds,of:button,preferredEdge:.minY) }
    }
}
let app = NSApplication.shared
let delegate = Pocket()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
