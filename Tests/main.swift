import Foundation
var d: Dict = ["ExternalConnected": true,"IsCharging":true,"TimeRemaining":65,"CurrentCapacity":68,"PowerTelemetryData":["SystemPowerIn":53331,"BatteryPower":36803,"SystemLoad":16528]]
let r = Reading(d)
precondition(r.charging && display(r.charge) == "36.8" && display(r.load) == "16.5" && r.status == "1h 5m to full")
d["IsCharging"] = false
precondition(Reading(d).charge == 0 && Reading(d).status == "Not charging")
d["FullyCharged"] = true
precondition(Reading(d).status == "Fully charged")
d["ExternalConnected"] = false
d["FullyCharged"] = false
let b = Reading(d)
precondition(!b.charging && b.input == nil && b.charge == 0 && b.status == "1h 5m left")
d["PowerTelemetryData"] = nil
d["InstantAmperage"] = -1200
d["Voltage"] = 12500
precondition(Reading(d).load == 15)
precondition(Reading([:]).load == nil)
let live = Reading.read()
print("Tests passed. Live watts:",display(live.input),display(live.charge),display(live.load))
