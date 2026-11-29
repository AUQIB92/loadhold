import Foundation
import IOKit

final class GPUReader {
    func read(chip: String) -> GPUSnapshot {
        var snapshot = GPUSnapshot()
        snapshot.name = chip

        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return snapshot
        }
        defer { IOObjectRelease(iterator) }

        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let props = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any] else {
                continue
            }
            if let utilization = number(props["Device Utilization %"]) {
                snapshot.utilization = utilization
            }
            if let renderer = number(props["Renderer Utilization %"]) {
                snapshot.rendererUtilization = renderer
            }
            if let tiler = number(props["Tiler Utilization %"]) {
                snapshot.tilerUtilization = tiler
            }
            if let memory = number(props["In use system memory"]) {
                snapshot.memoryUsed = UInt64(max(0, memory))
            }
            if snapshot.utilization > 0 || snapshot.memoryUsed > 0 {
                break
            }
        }
        if snapshot.utilization == 0, snapshot.rendererUtilization > 0 {
            snapshot.utilization = snapshot.rendererUtilization
        }
        return snapshot
    }

    private func number(_ value: Any?) -> Double? {
        if let n = value as? NSNumber { return n.doubleValue }
        if let n = value as? Double { return n }
        if let n = value as? Int { return Double(n) }
        return nil
    }
}
