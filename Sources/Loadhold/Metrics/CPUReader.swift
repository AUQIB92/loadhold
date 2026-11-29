import Foundation
import Darwin

/// Reads cumulative CPU ticks from Mach and reports usage since the previous call.
final class CPUReader {
    private var previousTicks: [UInt32] = []

    func read() -> (total: Double, user: Double, system: Double, idle: Double, cores: [Double]) {
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &info,
            &infoCount
        )

        guard result == KERN_SUCCESS, let info else {
            return (0, 0, 0, 100, [])
        }
        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        }

        let stateMax = Int(CPU_STATE_MAX)
        let count = Int(cpuCount) * stateMax
        var ticks = [UInt32](repeating: 0, count: count)
        for i in 0..<count {
            ticks[i] = UInt32(bitPattern: info[i])
        }

        if previousTicks.count != ticks.count {
            previousTicks = ticks
            // First sample: derive a lifetime average rather than reporting zero.
            var cores: [Double] = []
            var totalBusy = 0.0, totalAll = 0.0, totalUser = 0.0, totalSystem = 0.0
            for core in 0..<Int(cpuCount) {
                let base = core * stateMax
                let user = Double(ticks[base + Int(CPU_STATE_USER)])
                let system = Double(ticks[base + Int(CPU_STATE_SYSTEM)])
                let nice = Double(ticks[base + Int(CPU_STATE_NICE)])
                let idle = Double(ticks[base + Int(CPU_STATE_IDLE)])
                let busy = user + system + nice
                let all = busy + idle
                cores.append(all > 0 ? busy / all * 100 : 0)
                totalBusy += busy; totalAll += all; totalUser += user + nice; totalSystem += system
            }
            guard totalAll > 0 else { return (0, 0, 0, 100, cores) }
            return (
                totalBusy / totalAll * 100,
                totalUser / totalAll * 100,
                totalSystem / totalAll * 100,
                (totalAll - totalBusy) / totalAll * 100,
                cores
            )
        }

        var cores: [Double] = []
        var sumBusy = 0.0, sumAll = 0.0, sumUser = 0.0, sumSystem = 0.0

        for core in 0..<Int(cpuCount) {
            let base = core * stateMax
            func delta(_ offset: Int) -> Double {
                Double(ticks[base + offset] &- previousTicks[base + offset])
            }
            let user = delta(Int(CPU_STATE_USER))
            let system = delta(Int(CPU_STATE_SYSTEM))
            let nice = delta(Int(CPU_STATE_NICE))
            let idle = delta(Int(CPU_STATE_IDLE))
            let busy = user + system + nice
            let all = busy + idle
            cores.append(all > 0 ? busy / all * 100 : 0)
            sumBusy += busy; sumAll += all; sumUser += user + nice; sumSystem += system
        }
        previousTicks = ticks

        guard sumAll > 0 else { return (0, 0, 0, 100, cores) }
        return (
            sumBusy / sumAll * 100,
            sumUser / sumAll * 100,
            sumSystem / sumAll * 100,
            (sumAll - sumBusy) / sumAll * 100,
            cores
        )
    }

    func loadAverage() -> (Double, Double, Double) {
        var loads = [Double](repeating: 0, count: 3)
        getloadavg(&loads, 3)
        return (loads[0], loads[1], loads[2])
    }
}
