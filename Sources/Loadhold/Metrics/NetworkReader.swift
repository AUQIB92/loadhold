import Foundation
import Darwin
import SystemConfiguration
import CoreWLAN

final class NetworkReader {
    private struct Counters {
        var down: UInt64
        var up: UInt64
    }

    private var previous: [String: Counters] = [:]
    private var previousTime: Date?
    private var hasPrevious = false
    private var sessionDown: UInt64 = 0
    private var sessionUp: UInt64 = 0

    func read() -> (down: Double, up: Double, sessionDown: UInt64, sessionUp: UInt64, interfaces: [NetworkInterface], primary: String) {
        let counters = currentCounters()
        let now = Date()
        let primary = primaryInterface() ?? counters.keys.sorted().first ?? "—"
        var interfaces: [NetworkInterface] = []
        var totalDown = 0.0, totalUp = 0.0

        let dt = previousTime.map { max(0.05, now.timeIntervalSince($0)) } ?? 1

        for (name, current) in counters {
            let previousCounters = previous[name] ?? current
            let deltaDown = current.down &- previousCounters.down
            let deltaUp = current.up &- previousCounters.up
            let downBps = hasPrevious ? Double(deltaDown) / dt : 0
            let upBps = hasPrevious ? Double(deltaUp) / dt : 0
            if name == primary {
                totalDown += downBps
                totalUp += upBps
            }
            interfaces.append(NetworkInterface(
                name: name,
                address: address(for: name) ?? "—",
                downBps: downBps,
                upBps: upBps,
                isPrimary: name == primary
            ))
        }

        if hasPrevious {
            sessionDown &+= UInt64(max(0, totalDown) * dt)
            sessionUp &+= UInt64(max(0, totalUp) * dt)
        }

        previous = counters
        previousTime = now
        hasPrevious = true

        interfaces.sort { ($0.isPrimary ? 0 : 1, $0.name) < ($1.isPrimary ? 0 : 1, $1.name) }
        return (totalDown, totalUp, sessionDown, sessionUp, interfaces, primary)
    }

    /// Uses the 64-bit route-table counters; getifaddrs truncates at 4 GiB.
    private func currentCounters() -> [String: Counters] {
        var result: [String: Counters] = [:]
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard sysctl(&mib, 6, nil, &length, nil, 0) == 0, length > 0 else { return result }
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&mib, 6, &buffer, &length, nil, 0) == 0 else { return result }

        buffer.withUnsafeBytes { raw in
            var offset = 0
            while offset + MemoryLayout<if_msghdr>.size <= raw.count {
                guard let header = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr.self) as if_msghdr? else { break }
                let messageLength = Int(header.ifm_msglen)
                guard messageLength > 0 else { break }
                if header.ifm_type == RTM_IFINFO2, offset + MemoryLayout<if_msghdr2>.size <= raw.count {
                    var nameBuffer = [CChar](repeating: 0, count: Int(IF_NAMESIZE) + 1)
                    if if_indextoname(UInt32(header.ifm_index), &nameBuffer) != nil {
                        let name = String(cString: nameBuffer)
                        let message = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                        result[name] = Counters(
                            down: message.ifm_data.ifi_ibytes,
                            up: message.ifm_data.ifi_obytes
                        )
                    }
                }
                offset += messageLength
            }
        }
        return result
    }

    private func address(for name: String) -> String? {
        var pointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&pointer) == 0 else { return nil }
        defer { freeifaddrs(pointer) }
        var cursor = pointer
        while let entry = cursor {
            defer { cursor = entry.pointee.ifa_next }
            let interface = entry.pointee
            guard String(cString: interface.ifa_name) == name,
                  let addr = interface.ifa_addr,
                  addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                return String(cString: host)
            }
        }
        return nil
    }

    private func primaryInterface() -> String? {
        guard let store = SCDynamicStoreCreate(nil, "LoadholdNetwork" as CFString, nil, nil),
              let value = SCDynamicStoreCopyValue(store, "State:/Network/Global/IPv4" as CFString) as? [String: Any]
        else { return nil }
        return value["PrimaryInterface"] as? String
    }

    func wifiName() -> String? {
        CWWiFiClient.shared().interface()?.ssid()
    }

    func wifiInterfaceName() -> String? {
        CWWiFiClient.shared().interface()?.interfaceName
    }
}
