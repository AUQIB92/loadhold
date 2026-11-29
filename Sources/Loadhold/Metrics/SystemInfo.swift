import Foundation
import Darwin

enum Sysctl {
    static func string(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static func int(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }

    static func uint64(_ name: String) -> UInt64? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return value
    }
}

enum MachTime {
    private static let timebase: mach_timebase_info_data_t = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return info
    }()

    /// proc_taskinfo reports CPU time in Mach absolute units, not microseconds.
    static func seconds(_ ticks: UInt64) -> Double {
        Double(ticks) * Double(timebase.numer) / Double(timebase.denom) / 1_000_000_000
    }
}

enum HostInfo {
    static func processUptime() -> TimeInterval {
        var boot = timeval()
        var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0 else { return 0 }
        return Date().timeIntervalSince1970 - Double(boot.tv_sec)
    }

    static func hardware() -> HardwareInfo {
        var info = HardwareInfo()
        info.chip = Sysctl.string("machdep.cpu.brand_string") ?? "Apple silicon"
        info.cores = Sysctl.int("hw.ncpu") ?? ProcessInfo.processInfo.processorCount
        info.performanceCores = Sysctl.int("hw.perflevel0.logicalcpu") ?? max(info.cores / 2, 0)
        info.efficiencyCores = Sysctl.int("hw.perflevel1.logicalcpu") ?? max(info.cores - info.performanceCores, 0)
        info.memoryBytes = Sysctl.uint64("hw.memsize") ?? ProcessInfo.processInfo.physicalMemory
        info.uptime = processUptime()
        info.hostname = ProcessInfo.processInfo.hostName
        info.architecture = Sysctl.string("hw.optional.arm64") == "1" ? "arm64" : "x86_64"
        let v = ProcessInfo.processInfo.operatingSystemVersion
        info.osVersion = "macOS \(v.majorVersion).\(v.minorVersion)"
        info.model = Sysctl.string("hw.model") ?? "Mac"
        if let name = marketingName(model: info.model) { info.model = name }
        return info
    }

    private static func marketingName(model: String) -> String? {
        if model.hasPrefix("MacBookPro18") { return "MacBook Pro" }
        if model.hasPrefix("MacBookPro") { return "MacBook Pro" }
        if model.hasPrefix("MacBookAir") { return "MacBook Air" }
        if model.hasPrefix("Macmini") { return "Mac mini" }
        if model.hasPrefix("MacStudio") { return "Mac Studio" }
        if model.hasPrefix("MacPro") { return "Mac Pro" }
        if model.hasPrefix("iMac") { return "iMac" }
        return nil
    }
}
