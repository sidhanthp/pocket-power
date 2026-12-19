import AppKit

struct Consumer: Identifiable {
    let id: String
    let name: String
    var icon: NSImage?
    var watts = 0.0
    var cpu = 0.0
    var memory: UInt64 = 0
    var count = 0
    var details: String {
        let footprint = ByteCountFormatter.string(fromByteCount:Int64(memory),countStyle:.memory)
        return "\(Int(cpu.rounded()))% CPU  ·  \(footprint)  ·  \(count) process" + (count == 1 ? "" : "es")
    }
}

final class Meter {
    private struct Entry {
        let start, energy, ticks: UInt64
        let key: String
    }
    private var previous = [Int32:Entry]()
    private var last = ProcessInfo.processInfo.systemUptime
    private var icons = [String: NSImage]()
    private var scale: Double = {
        var t = mach_timebase_info_data_t()
        mach_timebase_info(&t)
        return Double(t.numer)/Double(t.denom)
    }()
    func sample() -> [Consumer] {
        let now = ProcessInfo.processInfo.systemUptime
        let seconds = now-last
        last = now
        var pids = [Int32](repeating:0,count:8192)
        let n = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress,Int32($0.count)) }
        var current = [Int32:Entry]()
        var groups = [String:Consumer]()
        for pid in pids.prefix(max(0,Int(n))) where pid > 0 {
            var info = rusage_info_v6()
            guard readUsage(pid,&info) == 0 else { continue }
            let old = previous[pid].flatMap { $0.start == info.ri_proc_start_abstime ? $0 : nil }
            let key: String
            if let old { key = old.key }
            else {
                var buf = [CChar](repeating:0,count:4096)
                guard proc_pidpath(pid,&buf,4096) > 0 else { continue }
                let path = String(cString:buf)
                if let app = path.range(of:".app/") {
                    key = String(path[..<app.upperBound].dropLast())
                } else {
                    key = (path as NSString).lastPathComponent
                }
            }
            let ticks = info.ri_user_time + info.ri_system_time
            current[pid] = Entry(start:info.ri_proc_start_abstime,energy:info.ri_energy_nj,ticks:ticks,key:key)
            guard let old, seconds > 0.2, seconds < 20, info.ri_energy_nj >= old.energy, ticks >= old.ticks else { continue }
            let watts = Double(info.ri_energy_nj-old.energy)/1e9/seconds
            guard watts < 500 else { continue }
            if groups[key] == nil {
                let name = key.hasSuffix(".app") ? ((key as NSString).lastPathComponent as NSString).deletingPathExtension : key
                groups[key] = Consumer(id:key,name:name,icon:nil)
            }
            groups[key]!.watts += watts
            groups[key]!.cpu += Double(ticks-old.ticks)*scale/1e9/seconds*100
            groups[key]!.memory += info.ri_phys_footprint
            groups[key]!.count += 1
        }
        previous = current
        return groups.values.filter { $0.watts >= 0.005 }.sorted { $0.watts > $1.watts }.prefix(5).map { item in
            var result = item
            if item.id.hasSuffix(".app") {
                if icons[item.id] == nil { icons[item.id] = NSWorkspace.shared.icon(forFile:item.id) }
                result.icon = icons[item.id]
            }
            return result
        }
    }
}
