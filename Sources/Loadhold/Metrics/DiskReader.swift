import Foundation
import IOKit
import Darwin

final class DiskReader {
    private var previousRead: UInt64 = 0
    private var previousWrite: UInt64 = 0
    private var previousTime: Date?
    private(set) var sessionWritten: UInt64 = 0
    private var hasPrevious = false

    func read() -> (readBps: Double, writeBps: Double, writtenSession: UInt64) {
        let (read, write) = ioCounters()
        let now = Date()
        var readBps = 0.0, writeBps = 0.0

        if hasPrevious, let previousTime {
            let dt = max(0.05, now.timeIntervalSince(previousTime))
            readBps = Double(read &- previousRead) / dt
            writeBps = Double(write &- previousWrite) / dt
            sessionWritten &+= (write &- previousWrite)
        }
        previousRead = read
        previousWrite = write
        previousTime = now
        hasPrevious = true

        // Guard against driver resets producing an absurd single frame.
        return (min(readBps, 60_000_000_000), min(writeBps, 60_000_000_000), sessionWritten)
    }

    private func ioCounters() -> (UInt64, UInt64) {
        var read: UInt64 = 0
        var write: UInt64 = 0
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iterator) == KERN_SUCCESS else {
            return (0, 0)
        }
        defer { IOObjectRelease(iterator) }

        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            if let stats = IORegistryEntryCreateCFProperty(service, "Statistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any] {
                if let r = stats["Bytes (Read)"] as? NSNumber { read &+= r.uint64Value }
                if let w = stats["Bytes (Write)"] as? NSNumber { write &+= w.uint64Value }
            }
        }
        return (read, write)
    }

    func volumes() -> [DiskVolume] {
        var result: [DiskVolume] = []
        let keys: [URLResourceKey] = [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeIsInternalKey, .volumeIsBrowsableKey]
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: [.skipHiddenVolumes]) ?? []

        for url in urls {
            guard let values = try? url.resourceValues(forKeys: Set(keys)),
                  let name = values.volumeName,
                  let total = values.volumeTotalCapacity, total > 0,
                  let free = values.volumeAvailableCapacity
            else { continue }
            result.append(DiskVolume(
                name: name,
                total: UInt64(total),
                free: UInt64(free),
                isInternal: values.volumeIsInternal ?? false
            ))
        }

        result.sort { ($0.isInternal ? 0 : 1, $0.name) < ($1.isInternal ? 0 : 1, $1.name) }
        if result.isEmpty, let attrs = try? FileManager.default.attributesOfFileSystem(forPath: "/") {
            let total = (attrs[.systemSize] as? NSNumber)?.uint64Value ?? 0
            let free = (attrs[.systemFreeSize] as? NSNumber)?.uint64Value ?? 0
            result = [DiskVolume(name: "Macintosh HD", total: total, free: free, isInternal: true)]
        }
        return result
    }
}
