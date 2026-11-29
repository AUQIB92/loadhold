import Foundation
import Darwin
import Security

final class ProcessReader {
    struct Reading {
        var processes: [ProcessSample]
        var apps: [AppUsage]
        var workingDirectories: [Int32: String]
    }

    private struct Previous {
        var user: UInt64
        var system: UInt64
        var diskRead: UInt64
        var diskWrite: UInt64
        var energy: UInt64
    }

    private var previous: [Int32: Previous] = [:]
    private var previousTime: Date?
    private var userNames: [uid_t: String] = [:]
    private var nameCache: [String: String] = [:]
    private var iconCache: [String: String] = [:]

    func read() -> Reading {
        let now = Date()
        let interval = previousTime.map { max(0.05, now.timeIntervalSince($0)) } ?? 1
        let pids = allPIDs()
        var samples: [ProcessSample] = []
        var next: [Int32: Previous] = [:]
        var workingDirectories: [Int32: String] = [:]

        let cpuCount = max(1, ProcessInfo.processInfo.processorCount)

        for pid in pids {
            guard pid > 0, pid != getpid() else { continue }
            guard let task = taskInfo(pid) else { continue }

            let old = previous[pid]
            let deltaUser = old.map { task.user &- $0.user } ?? 0
            let deltaSystem = old.map { task.system &- $0.system } ?? 0
            let deltaSeconds = MachTime.seconds(deltaUser &+ deltaSystem)
            // Percent of the whole machine, so app rows add up to the CPU total.
            let cpu = old == nil ? 0 : min(100, deltaSeconds / interval / Double(cpuCount) * 100)

            let rusage = resourceUsage(pid)
            let memory = rusage?.footprint ?? task.resident
            let diskReadBps = old.map { Double((rusage?.diskRead ?? 0) &- $0.diskRead) / interval } ?? 0
            let diskWriteBps = old.map { Double((rusage?.diskWrite ?? 0) &- $0.diskWrite) / interval } ?? 0
            let energyWatts = old.map { Double((rusage?.energy ?? 0) &- $0.energy) / interval / 1_000_000_000 } ?? 0
            let path = executablePath(pid) ?? ""
            let bsd = bsdInfo(pid)
            let name = processName(pid, path: path)
            let bundlePath = bundlePath(for: path)
            let start = bsd.map { Date(timeIntervalSince1970: TimeInterval($0.start)) } ?? now
            let uid = bsd?.uid ?? 0
            let user = userName(uid)

            if let cwd = workingDirectory(pid) { workingDirectories[pid] = cwd }

            samples.append(ProcessSample(
                pid: pid,
                ppid: Int32(bsd?.ppid ?? 0),
                name: name,
                path: path,
                bundlePath: bundlePath,
                cpu: max(0, cpu),
                memory: memory,
                diskReadBps: max(0, diskReadBps),
                diskWriteBps: max(0, diskWriteBps),
                energyWatts: min(250, max(0, energyWatts)),
                threads: Int(task.threads),
                startDate: start,
                user: user
            ))

            next[pid] = Previous(
                user: task.user,
                system: task.system,
                diskRead: rusage?.diskRead ?? 0,
                diskWrite: rusage?.diskWrite ?? 0,
                energy: rusage?.energy ?? 0
            )
        }

        let previousSnapshot = previous
        previous = next
        previousTime = now

        let apps = group(samples: samples, old: previousSnapshot, interval: interval)
        return Reading(processes: samples, apps: apps, workingDirectories: workingDirectories)
    }

    // MARK: - Grouping

    private func group(samples: [ProcessSample], old: [Int32: Previous], interval: TimeInterval) -> [AppUsage] {
        struct Aggregate {
            var name: String
            var bundlePath: String?
            var cpu: Double = 0
            var memory: UInt64 = 0
            var diskRead: Double = 0
            var diskWrite: Double = 0
            var count: Int = 0
        }

        // Helpers normally carry their bundle in the path; command-line tools do
        // not. Walk the parent chain so a node server is counted under Terminal.
        let byPID = Dictionary(uniqueKeysWithValues: samples.map { ($0.pid, $0) })
        var aggregates: [String: Aggregate] = [:]

        for sample in samples {
            var bundle = sample.bundlePath
            var cursor = sample
            var hops = 0
            while bundle == nil, hops < 6, let parent = byPID[cursor.ppid] {
                cursor = parent
                bundle = parent.bundlePath
                hops += 1
            }

            // Do not turn every system daemon into an "app" row.
            if bundle == nil && (sample.path.hasPrefix("/usr/") || sample.path.hasPrefix("/System/Library/") || sample.path.hasPrefix("/sbin/")) {
                continue
            }
            guard sample.memory > 2_000_000 || sample.cpu > 0.2 else { continue }

            let key: String
            let name: String
            if let bundle {
                key = bundle
                name = bundleDisplayName(bundle)
            } else {
                key = sample.name
                name = sample.name
            }
            var aggregate = aggregates[key] ?? Aggregate(name: name, bundlePath: bundle)
            aggregate.cpu += sample.cpu
            aggregate.memory &+= sample.memory
            aggregate.diskRead += sample.diskReadBps
            aggregate.diskWrite += sample.diskWriteBps
            aggregate.count += 1
            aggregates[key] = aggregate
        }

        return aggregates.values
            .map { AppUsage(name: $0.name, bundlePath: $0.bundlePath, cpu: $0.cpu, memory: $0.memory, diskRead: $0.diskRead, diskWrite: $0.diskWrite, processCount: $0.count) }
            .sorted { $0.memory > $1.memory }
    }

    func bundleDisplayName(_ path: String) -> String {
        if let cached = nameCache[path] { return cached }
        var name = (path as NSString).lastPathComponent
        if name.hasSuffix(".app") { name = String(name.dropLast(4)) }
        nameCache[path] = name
        return name
    }

    private func bundlePath(for path: String) -> String? {
        guard let range = path.range(of: ".app/") else { return nil }
        return String(path[..<range.lowerBound]) + ".app"
    }

    // MARK: - Mach / libproc

    private func allPIDs() -> [Int32] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 64)
        let bytes = Int32(pids.count * MemoryLayout<pid_t>.stride)
        let written = proc_listallpids(&pids, bytes)
        guard written > 0 else { return [] }
        return Array(pids.prefix(Int(written))).filter { $0 > 0 }
    }

    private func taskInfo(_ pid: Int32) -> (user: UInt64, system: UInt64, resident: UInt64, threads: Int)? {
        var info = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.stride)
        guard proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, size) == size else { return nil }
        return (info.pti_total_user, info.pti_total_system, info.pti_resident_size, Int(info.pti_threadnum))
    }

    private struct Rusage {
        var footprint: UInt64
        var diskRead: UInt64
        var diskWrite: UInt64
        var energy: UInt64
    }

    private func resourceUsage(_ pid: Int32) -> Rusage? {
        var info = rusage_info_v6()
        let result = withUnsafeMutablePointer(to: &info) { pointer -> Int32 in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rebound in
                proc_pid_rusage(pid, RUSAGE_INFO_V6, rebound)
            }
        }
        guard result == 0 else { return nil }
        return Rusage(
            footprint: info.ri_phys_footprint,
            diskRead: info.ri_diskio_bytesread,
            diskWrite: info.ri_diskio_byteswritten,
            energy: info.ri_energy_nj
        )
    }

    private func executablePath(_ pid: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: 4096)
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return String(cString: buffer)
    }

    private func processName(_ pid: Int32, path: String) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        if length > 0 { return String(cString: buffer) }
        return (path as NSString).lastPathComponent
    }

    private struct BSDInfo {
        var ppid: Int
        var uid: uid_t
        var start: UInt64
    }

    private func bsdInfo(_ pid: Int32) -> BSDInfo? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.stride)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return BSDInfo(ppid: Int(info.pbi_ppid), uid: info.pbi_uid, start: UInt64(info.pbi_start_tvsec))
    }

    private func userName(_ uid: uid_t) -> String {
        if let cached = userNames[uid] { return cached }
        var name = String(uid)
        if let pw = getpwuid(uid), let pointer = pw.pointee.pw_name {
            name = String(cString: pointer)
        }
        userNames[uid] = name
        return name
    }

    func workingDirectory(_ pid: Int32) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.stride)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        return withUnsafePointer(to: &info.pvi_cdir.vip_path) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { chars in
                let path = String(cString: chars)
                return path.isEmpty ? nil : path
            }
        }
    }

    // MARK: - Inspector

    func arguments(for pid: Int32) -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 0, size < 1_000_000 else { return [] }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0 else { return [] }

        let argc = buffer.withUnsafeBytes { $0.load(as: Int32.self) }
        guard argc > 0, argc < 512 else { return [] }

        var args: [String] = []
        var index = MemoryLayout<Int32>.size
        // Skip the executable path.
        while index < buffer.count, buffer[index] != 0 { index += 1 }
        while index < buffer.count, buffer[index] == 0 { index += 1 }

        for _ in 0..<Int(argc) {
            guard index < buffer.count else { break }
            let start = index
            while index < buffer.count, buffer[index] != 0 { index += 1 }
            if index > start {
                args.append(String(cString: Array(buffer[start..<index]) as [CChar]))
            }
            index += 1
        }
        return args
    }

    struct Signature {
        var identifier: String?
        var teamID: String?
        var authority: String?
        var hardenedRuntime: Bool
        var sandboxed: Bool
        var entitlements: [String: Any]
    }

    func signature(for pid: Int32) -> Signature? {
        var code: SecCode?
        let attributes = [kSecGuestAttributePid as String: pid] as CFDictionary
        guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess, let code else { return nil }

        var information: CFDictionary?
        guard SecCodeCopySigningInformation(code as! SecStaticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &information) == errSecSuccess,
              let info = information as? [String: Any] else { return nil }

        let identifier = info[kSecCodeInfoIdentifier as String] as? String
        let team = info["teamid"] as? String
        let authorities = info["certificates"] as? [[String: Any]]
        let authority = authorities?.first?["subject"] as? String
        let flags = (info["flags"] as? NSNumber)?.uint32Value ?? 0
        let hardened = (flags & 0x10000) != 0
        let entitlements = info["entitlements-dict"] as? [String: Any] ?? [:]
        let sandboxed = entitlements["com.apple.security.app-sandbox"] as? Bool ?? false

        return Signature(identifier: identifier, teamID: team, authority: authority, hardenedRuntime: hardened, sandboxed: sandboxed, entitlements: entitlements)
    }
}
