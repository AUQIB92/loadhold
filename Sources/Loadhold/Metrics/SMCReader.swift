import Foundation
import IOKit

/// AppleSMC user-client interface. The kernel ABI is a fixed 80-byte record;
/// it is handled as a byte buffer so Swift layout rules cannot change it.
final class SMCReader {
    private var connection: io_connect_t = 0
    private let kernelIndex: UInt32 = 2
    private let recordSize = 80
    private(set) var isAvailable = false
    private(set) var serviceName: String?
    private var temperatureKeys: [(key: String, label: String)] = []
    private var fansCount = 0

    init() {
        for name in ["AppleSMC"] {
            let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(name))
            guard service != 0 else { continue }
            defer { IOObjectRelease(service) }
            var candidate: io_connect_t = 0
            if IOServiceOpen(service, mach_task_self_, 0, &candidate) == KERN_SUCCESS, candidate != 0 {
                connection = candidate
                isAvailable = true
                serviceName = name
                if keyCount() > 0 { discover() }
                return
            }
        }
    }

    deinit {
        if connection != 0 { IOServiceClose(connection) }
    }

    // MARK: - Public

    func read() -> SensorsSnapshot {
        var snapshot = SensorsSnapshot()
        guard isAvailable, connection != 0 else { return snapshot }

        // Several SMC keys describe the same thermal zone. Collapse them so the
        // page reads like a person's Mac, not a key dump.
        var hottestByLabel: [String: Double] = [:]
        for candidate in temperatureKeys {
            guard let value = readDouble(candidate.key), value > 1, value < 120 else { continue }
            hottestByLabel[candidate.label] = max(hottestByLabel[candidate.label] ?? 0, value)
        }
        snapshot.readings = hottestByLabel
            .map { TempReading(name: $0.key, celsius: $0.value) }
            .sorted { $0.celsius > $1.celsius }
            .prefix(8)
            .map { $0 }

        snapshot.cpuTemp = snapshot.readings.first(where: { $0.name.localizedCaseInsensitiveContains("CPU") })?.celsius
            ?? snapshot.readings.first?.celsius
        snapshot.gpuTemp = snapshot.readings.first(where: { $0.name.localizedCaseInsensitiveContains("GPU") })?.celsius

        var fans: [FanReading] = []
        let count = fanCount()
        for index in 0..<max(0, min(count, 4)) {
            let prefix = "F\(index)"
            let actual = readDouble("\(prefix)Ac") ?? 0
            let minRPM = readDouble("\(prefix)Mn") ?? 1200
            let maxRPM = readDouble("\(prefix)Mx") ?? 6400
            let target = readDouble("\(prefix)Tg") ?? actual
            fans.append(FanReading(index: index, rpm: actual, minRPM: minRPM, maxRPM: maxRPM, targetRPM: target))
        }
        snapshot.fans = fans
        return snapshot
    }

    func keyCount() -> Int {
        guard let value = readRaw("#KEY"), value.count >= 4 else { return 0 }
        return Int(beU32(value, 0))
    }

    func fanCount() -> Int {
        if fansCount > 0 { return fansCount }
        if let value = readDouble("FNum") { fansCount = Int(value) }
        return fansCount
    }

    // MARK: - Discovery

    private func discover() {
        var seen = Set<String>()
        let curated: [(String, String)] = [
            ("Tp09", "CPU Performance Core"), ("Tp0T", "CPU Performance Core"),
            ("Tp01", "CPU Efficiency Core"), ("Tp05", "CPU Efficiency Core"),
            ("Tp0D", "CPU Cluster"), ("Tp0H", "CPU Cluster"),
            ("Tp0L", "CPU Cluster"), ("Tp0P", "CPU Package"),
            ("Tp0X", "CPU Package"), ("Tp0b", "CPU Package"),
            ("TC0P", "CPU Package"), ("TC0D", "CPU Die"), ("TC0E", "CPU Die"),
            ("Tg0P", "GPU"), ("Tg0b", "GPU"), ("Tg05", "GPU"), ("Tg0D", "GPU"),
            ("TB0T", "Battery"), ("Ts0P", "SSD"), ("Ts1P", "SSD"),
            ("TA0P", "Ambient"), ("TA1P", "Ambient")
        ]
        for (key, label) in curated {
            if let info = keyInfo(key), info.size > 0 { seen.insert(key); temperatureKeys.append((key, label)) }
        }

        let count = min(keyCount(), 20_000)
        guard count > 0 else { return }
        for index in 0..<count {
            guard let key = keyAtIndex(index) else { continue }
            let wanted = ["Tp", "Tg", "Te", "TC", "Ts", "TB", "TA"]
            guard wanted.contains(where: { key.hasPrefix($0) }), !seen.contains(key) else { continue }
            guard let info = keyInfo(key), info.size > 0, FourCC.string(info.type) == "flt " else { continue }
            seen.insert(key)
            let label: String
            if key == "TCMb" { label = "Memory" }
            else if key.hasPrefix("Tp") { label = "CPU" }
            else if key.hasPrefix("Te") { label = "CPU Efficiency" }
            else if key.hasPrefix("Tg") { label = "GPU" }
            else if key.hasPrefix("TB") { label = "Battery" }
            else if key.hasPrefix("Ts") { label = "SSD" }
            else if key.hasPrefix("TA") { label = "Ambient" }
            else { label = "CPU Package" }
            temperatureKeys.append((key, label))
        }
    }

    // MARK: - Low level

    private func keyAtIndex(_ index: Int) -> String? {
        var input = blankRecord()
        input[42] = 8 // kSMCGetKeyFromIndex
        setU32(&input, 44, UInt32(index))
        guard let output = call(input) else { return nil }
        let key = FourCC.string(leU32(output, 0))
        return key == "????" ? nil : key
    }

    private func keyInfo(_ key: String) -> (size: Int, type: UInt32)? {
        var input = blankRecord()
        setU32(&input, 0, FourCC.make(key))
        input[42] = 9 // kSMCGetKeyInfo
        guard let output = call(input) else { return nil }
        let size = Int(leU32(output, 28))
        let type = leU32(output, 32)
        guard size > 0, size <= 32 else { return nil }
        return (size, type)
    }

    private func readRaw(_ key: String) -> [UInt8]? {
        guard let info = keyInfo(key) else { return nil }
        var input = blankRecord()
        setU32(&input, 0, FourCC.make(key))
        setU32(&input, 28, UInt32(info.size))
        input[42] = 5 // kSMCReadKey
        guard let output = call(input) else { return nil }
        return Array(output[48..<(48 + info.size)])
    }

    private func readDouble(_ key: String) -> Double? {
        guard let info = keyInfo(key), let bytes = readRaw(key) else { return nil }
        let type = FourCC.string(info.type)
        switch type {
        case "flt ":
            guard bytes.count >= 4 else { return nil }
            return Double(Float(bitPattern: leU32(bytes, 0)))
        case "ui8 ":
            return bytes.first.map(Double.init)
        case "ui16":
            guard bytes.count >= 2 else { return nil }
            return Double(UInt16(bytes[0]) << 8 | UInt16(bytes[1]))
        case "ui32":
            guard bytes.count >= 4 else { return nil }
            return Double(beU32(bytes, 0))
        case "fpe2":
            guard bytes.count >= 2 else { return nil }
            return Double(UInt16(bytes[0]) << 8 | UInt16(bytes[1])) / 4
        case "sp78":
            guard bytes.count >= 2 else { return nil }
            let raw = Int16(bitPattern: UInt16(bytes[0]) << 8 | UInt16(bytes[1]))
            return Double(raw) / 256
        default:
            return nil
        }
    }

    private func call(_ input: [UInt8]) -> [UInt8]? {
        guard connection != 0, input.count == recordSize else { return nil }
        var input = input
        var output = blankRecord()
        var outputSize = recordSize
        let result = input.withUnsafeMutableBytes { inputRaw in
            output.withUnsafeMutableBytes { outputRaw in
                IOConnectCallStructMethod(connection, kernelIndex, inputRaw.baseAddress, recordSize, outputRaw.baseAddress, &outputSize)
            }
        }
        return result == KERN_SUCCESS ? output : nil
    }

    private func blankRecord() -> [UInt8] { [UInt8](repeating: 0, count: recordSize) }

    /// The SMC ABI stores scalar fields in host (little-endian) order.
    private func setU32(_ buffer: inout [UInt8], _ offset: Int, _ value: UInt32) {
        buffer[offset] = UInt8(value & 0xFF)
        buffer[offset + 1] = UInt8((value >> 8) & 0xFF)
        buffer[offset + 2] = UInt8((value >> 16) & 0xFF)
        buffer[offset + 3] = UInt8((value >> 24) & 0xFF)
    }

    private func leU32(_ buffer: [UInt8], _ offset: Int) -> UInt32 {
        guard offset + 4 <= buffer.count else { return 0 }
        return UInt32(buffer[offset]) | UInt32(buffer[offset + 1]) << 8 | UInt32(buffer[offset + 2]) << 16 | UInt32(buffer[offset + 3]) << 24
    }

    private func beU32(_ buffer: [UInt8], _ offset: Int) -> UInt32 {
        guard offset + 4 <= buffer.count else { return 0 }
        return UInt32(buffer[offset]) << 24 | UInt32(buffer[offset + 1]) << 16 | UInt32(buffer[offset + 2]) << 8 | UInt32(buffer[offset + 3])
    }

    private func string(at offset: Int, in buffer: [UInt8]) -> String? {
        guard offset + 4 <= buffer.count else { return nil }
        return String(bytes: buffer[offset..<(offset + 4)], encoding: .ascii)
    }
}

enum FourCC {
    static func make(_ string: String) -> UInt32 {
        let bytes = Array(string.utf8)
        guard bytes.count == 4 else { return 0 }
        return UInt32(bytes[0]) << 24 | UInt32(bytes[1]) << 16 | UInt32(bytes[2]) << 8 | UInt32(bytes[3])
    }

    static func string(_ value: UInt32) -> String {
        let bytes = [UInt8((value >> 24) & 0xFF), UInt8((value >> 16) & 0xFF), UInt8((value >> 8) & 0xFF), UInt8(value & 0xFF)]
        return String(bytes: bytes, encoding: .ascii) ?? "????"
    }
}
