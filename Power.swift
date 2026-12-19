import Foundation
import IOKit

typealias Dict = [String:Any]
struct Reading {
    let date = Date()
    let load, charge, input: Double?
    let level, minutes, watts, cycles, health: Int?
    let plugged, charging, full: Bool
    init(_ data: Dict) {
        let telemetry = data["PowerTelemetryData"] as? Dict ?? [:]
        let battery = data["BatteryData"] as? Dict ?? [:]
        func number(_ key: String, _ source: Dict) -> Int? {
            (source[key] as? NSNumber)?.intValue
        }
        func power(_ key: String) -> Double? {
            guard let n = number(key, telemetry), (0...500000).contains(n) else { return nil }
            return Double(n)/1000
        }
        plugged = data["ExternalConnected"] as? Bool == true
        full = data["FullyCharged"] as? Bool == true
        charging = plugged && !full && data["IsCharging"] as? Bool == true
        input = plugged ? power("SystemPowerIn") : nil
        let current = number("InstantAmperage", data)
        let voltage = number("Voltage", data)
        var estimate: Double?
        if let a = current, let v = voltage, (-30000...30000).contains(a), (1...30000).contains(v) {
            estimate = Double(a*v)/1e6
        }
        charge = charging ? (power("BatteryPower") ?? estimate.map { max(0,$0) }) : 0
        load = power("SystemLoad") ?? (!plugged ? estimate.map { max(0,-$0) } : nil)
        level = number("CurrentCapacity",data)
        minutes = number("TimeRemaining",data).flatMap { (1...1440).contains($0) ? $0 : nil }
        watts = number("Watts", data["AdapterDetails"] as? Dict ?? [:])
        cycles = number("CycleCount",data)
        if let n = number("NominalChargeCapacity",data) ?? number("NominalChargeCapacity",battery),
           let d = number("DesignCapacity",data) ?? number("DesignCapacity",battery), d > 0, n > 0 {
            health = min(100,Int((100 * Double(n)/Double(d)).rounded()))
        } else { health = nil }
    }
    var status: String {
        if level == nil { return "Waiting for data" }
        if plugged && !charging { return full ? "Fully charged" : "Not charging" }
        guard let m = minutes else { return charging ? "Charging" : "On battery" }
        return (m >= 60 ? "\(m/60)h " : "") + "\(m%60)m " + (charging ? "to full" : "left")
    }
    static func read() -> Reading {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return Reading([:]) }
        defer { IOObjectRelease(service) }
        var props: Unmanaged<CFMutableDictionary>?
        IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0)
        return Reading(props?.takeRetainedValue() as? Dict ?? [:])
    }
}
func display(_ n: Double?, precise: Bool = true) -> String {
    guard let n else { return "–" }
    return String(format: precise ? "%.1f" : "%.0f", n)
}
