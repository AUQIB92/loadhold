import Foundation
import Darwin

final class MemoryReader {
    private struct SwapUsage {
        var total: UInt64 = 0
        var available: UInt64 = 0
        var used: UInt64 = 0
        var pageSize: UInt64 = 0
        var encrypted: Int32 = 0
    }

    func read() -> (app: UInt64, wired: UInt64, compressed: UInt64, cached: UInt64, free: UInt64, total: UInt64, swapUsed: UInt64, swapTotal: UInt64, pressure: MemoryPressure) {
        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }

        let pageSize = UInt64(vm_kernel_page_size)
        let total = Sysctl.uint64("hw.memsize") ?? ProcessInfo.processInfo.physicalMemory

        guard result == KERN_SUCCESS else {
            return (0, 0, 0, 0, 0, total, 0, 0, .unknown)
        }

        let free = UInt64(stats.free_count) * pageSize
        let speculative = UInt64(stats.speculative_count) * pageSize
        let wired = UInt64(stats.wire_count) * pageSize
        let compressed = UInt64(stats.compressor_page_count) * pageSize
        let purgeable = UInt64(stats.purgeable_count) * pageSize
        let external = UInt64(stats.external_page_count) * pageSize
        let internalPages = UInt64(stats.internal_page_count) * pageSize

        // App memory: anonymous, non-purgeable pages.
        let app = internalPages > purgeable ? internalPages - purgeable : 0
        let cached = external + purgeable + speculative
        let swap = swapUsage()
        let pressure = memoryPressure()

        return (app, wired, compressed, cached, free, total, swap.used, swap.total, pressure)
    }

    private func swapUsage() -> SwapUsage {
        var usage = SwapUsage()
        var size = MemoryLayout<SwapUsage>.stride
        let result = withUnsafeMutablePointer(to: &usage) { pointer in
            sysctlbyname("vm.swapusage", pointer, &size, nil, 0)
        }
        return result == 0 ? usage : SwapUsage()
    }

    private func memoryPressure() -> MemoryPressure {
        var level: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 else {
            return .unknown
        }
        switch level {
        case 1: return .normal
        case 2: return .warning
        case 4: return .critical
        default: return .normal
        }
    }
}
