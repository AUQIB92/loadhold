import Foundation
import IOKit
import IOKit.ps

final class BatteryReader {
    func read() -> BatterySnapshot {
        var snapshot = BatterySnapshot()

        if let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let sources = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef],
           let source = sources.first,
           let description = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any],
           (description[kIOPSTypeKey as String] as? String) == (kIOPSInternalBatteryType as String) {

            snapshot.isPresent = (description[kIOPSIsPresentKey as String] as? Bool) ?? true
            if let current = description[kIOPSCurrentCapacityKey as String] as? Int,
               let maxCapacity = description[kIOPSMaxCapacityKey as String] as? Int, maxCapacity > 0 {
                snapshot.percent = Double(current) / Double(maxCapacity) * 100
            }
            snapshot.isCharging = (description[kIOPSIsChargingKey as String] as? Bool) ?? false
            let state = description[kIOPSPowerSourceStateKey as String] as? String
            snapshot.onAC = state == (kIOPSACPowerValue as String)
            if let minutes = description[kIOPSTimeToEmptyKey as String] as? Int, minutes > 0 {
                snapshot.minutesRemaining = minutes
            }
            if snapshot.isCharging, let minutes = description[kIOPSTimeToFullChargeKey as String] as? Int, minutes > 0 {
                snapshot.minutesRemaining = minutes
            }
        }

        if let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery")) as io_object_t?, service != 0 {
            defer { IOObjectRelease(service) }
            var props: Unmanaged<CFMutableDictionary>?
            if IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
               let dictionary = props?.takeRetainedValue() as? [String: Any] {

                snapshot.isPresent = snapshot.isPresent || (dictionary["Present"] as? Bool ?? false)
                if snapshot.percent == 0, let current = dictionary["CurrentCapacity"] as? Int {
                    snapshot.percent = Double(current)
                }
                if let cycles = dictionary["CycleCount"] as? Int { snapshot.cycles = cycles }
                if let temp = dictionary["Temperature"] as? Int {
                    // AppleSmartBattery reports deci-Celsius on Apple silicon.
                    let celsius = Double(temp) / 10
                    snapshot.temperature = (celsius > 15 && celsius < 120) ? celsius : Double(temp) - 273.15
                }
                if let design = dictionary["DesignCapacity"] as? Int, design > 0,
                   let maxCap = dictionary["AppleRawMaxCapacity"] as? Int ?? dictionary["MaxCapacity"] as? Int {
                    snapshot.health = min(100, Double(maxCap) / Double(design) * 100)
                }
                if let voltage = dictionary["Voltage"] as? Int,
                   let amperage = dictionary["Amperage"] as? Int {
                    snapshot.powerWatts = abs(Double(voltage) * Double(amperage) / 1_000_000)
                }
                if let external = dictionary["ExternalConnected"] as? Bool { snapshot.onAC = external }
                if let charging = dictionary["IsCharging"] as? Bool { snapshot.isCharging = charging }
                if snapshot.minutesRemaining == nil, let remaining = dictionary["TimeRemaining"] as? Int, remaining > 0, remaining < 2000 {
                    snapshot.minutesRemaining = remaining
                }
            }
        }

        snapshot.percent = min(100, max(0, snapshot.percent))
        return snapshot
    }
}
