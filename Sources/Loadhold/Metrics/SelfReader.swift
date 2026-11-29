import Foundation
import Darwin

/// Loadhold's own footprint. A monitor that hides its cost is not trustworthy.
final class SelfReader {
    private var previousUser: UInt64 = 0
    private var previousSystem: UInt64 = 0
    private var previousTime: Date?

    func read() -> SelfUsage {
        let pid = getpid()
        var usage = SelfUsage()

        var info = rusage_info_v6()
        let result = withUnsafeMutablePointer(to: &info) { pointer -> Int32 in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rebound in
                proc_pid_rusage(pid, RUSAGE_INFO_V6, rebound)
            }
        }
        if result == 0 {
            usage.memory = info.ri_phys_footprint
        } else if let task = taskInfo(pid) {
            usage.memory = task.resident
        }

        if let task = taskInfo(pid) {
            let now = Date()
            if let previousTime {
                let interval = max(0.05, now.timeIntervalSince(previousTime))
                let deltaUser = task.user &- previousUser
                let deltaSystem = task.system &- previousSystem
                let seconds = MachTime.seconds(deltaUser &+ deltaSystem)
                usage.cpu = min(100, seconds / interval / Double(max(1, ProcessInfo.processInfo.processorCount)) * 100)
            }
            previousUser = task.user
            previousSystem = task.system
            previousTime = now
        }
        return usage
    }

    private func taskInfo(_ pid: Int32) -> (user: UInt64, system: UInt64, resident: UInt64)? {
        var info = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.stride)
        guard proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, size) == size else { return nil }
        return (info.pti_total_user, info.pti_total_system, info.pti_resident_size)
    }
}
