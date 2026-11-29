import SwiftUI
import AppKit
import CoreImage.CIFilterBuiltins

struct SessionReceipt: Equatable {
    var agent: String
    var project: String?
    var memory: UInt64
    var risk: Int
    var state: String
    var processes: Int
    var children: Int
    var ports: [Int]
    var wallSeconds: Double
    var energyKWh: Double
    var cpuPercent: Double
    var action: String
    var timestamp: Date
    var model: String? = nil
    var tokens: TokenCounts? = nil
    var costUSD: Double? = nil

    static let demo = SessionReceipt(
        agent: "Claude",
        project: "storefront",
        memory: UInt64(12.4 * 1_073_741_824),
        risk: 72,
        state: "HELD",
        processes: 3,
        children: 42,
        ports: [3000],
        wallSeconds: 8_040,
        energyKWh: 0.08,
        cpuPercent: 61.8,
        action: "Held with SIGSTOP · work preserved",
        timestamp: Date(timeIntervalSince1970: 1_795_827_200),
        model: "Claude Opus 5.5",
        tokens: TokenCounts(input: 18_400, output: 96_000, cacheRead: 1_420_000, cacheWrite: 61_000),
        costUSD: 8.42
    )
}

struct ReceiptRiskRing: View {
    var risk: Int
    var signal: Color
    var green: Color
    var line: Color
    var ink: Color
    var muted: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(line.opacity(0.55), lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(max(0, min(100, risk))) / 100)
                .stroke(
                    risk >= 70 ? signal : green,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(risk)")
                    .font(.system(size: 54, weight: .regular, design: .serif))
                    .foregroundStyle(ink)
                Text("/100")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(muted)
                Text("RISK")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(muted)
                    .padding(.top, 3)
            }
        }
        .frame(width: 210, height: 210)
    }
}

struct SessionReceiptView: View {
    var receipt: SessionReceipt

    private let paper = Color(hex: 0xF2EDE2)
    private let ink = Color(hex: 0x12110E)
    private let muted = Color(hex: 0x5A5449)
    private let faint = Color(hex: 0x8B8375)
    private let signal = Color(hex: 0xC2410C)
    private let green = Color(hex: 0x2E6B4F)
    private let line = Color.black.opacity(0.16)

    private var dateText: String {
        receipt.timestamp.formatted(date: .abbreviated, time: .shortened)
    }

    private var portsText: String {
        receipt.ports.isEmpty ? "None" : receipt.ports.map(String.init).joined(separator: ", ")
    }

    private var memoryText: String {
        String(format: "%.1f GB", Double(receipt.memory) / 1_073_741_824)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("LOADHOLD")
                    .font(.system(size: 26, weight: .regular, design: .serif))
                    .tracking(-0.8)
                    .foregroundStyle(ink)
                Text("/ SESSION RECEIPT")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(muted)
                Spacer()
                Text("FROM ARWAALABS")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(faint)
            }

            Rectangle().fill(line).frame(height: 1).padding(.top, 22)

            HStack(alignment: .center, spacing: 46) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(receipt.state)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(2.2)
                        .foregroundStyle(receipt.state == "HELD" ? signal : green)
                    Text(receipt.agent)
                        .font(.system(size: 48, weight: .regular, design: .serif))
                        .tracking(-1.5)
                        .foregroundStyle(ink)
                        .padding(.top, 4)
                    Text(receipt.project ?? "No project folder")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundStyle(muted)
                        .padding(.top, 2)

                    Text(memoryText)
                        .font(.system(size: 108, weight: .regular, design: .serif))
                        .tracking(-5)
                        .foregroundStyle(ink)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .padding(.top, 22)

                    Text(receipt.state == "HELD" ? "held by the session" : "current session")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(muted)
                }
                Spacer(minLength: 0)
                ReceiptRiskRing(
                    risk: receipt.risk,
                    signal: signal,
                    green: green,
                    line: line,
                    ink: ink,
                    muted: muted
                )
            }
            .padding(.top, 56)

            Rectangle().fill(line).frame(height: 1).padding(.top, 34)

            HStack(spacing: 0) {
                receiptMetric("PROCESSES", "\(receipt.processes) + \(receipt.children) children")
                receiptMetric("PORTS", portsText)
                receiptMetric("RUNTIME", Fmt.duration(receipt.wallSeconds))
            }
            .padding(.top, 22)

            HStack(spacing: 0) {
                receiptMetric("ENERGY", String(format: "%.2f kWh", receipt.energyKWh))
                receiptMetric("CPU", "\(Int(receipt.cpuPercent))%")
                receiptMetric("RISK", "\(receipt.risk)/100")
            }
            .padding(.top, 18)

            if let tokens = receipt.tokens {
                HStack(spacing: 0) {
                    receiptMetric("TOKENS", Fmt.compactCount(tokens.total))
                    receiptMetric("CACHE HIT", "\(Int(tokens.cacheHit * 100))%")
                    receiptMetric("AGENT COST", receipt.costUSD.map { String(format: "$%.2f", $0) } ?? "—")
                }
                .padding(.top, 18)

                HStack(spacing: 8) {
                    Text("MODEL")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(faint)
                    Text(receipt.model ?? "unknown")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(muted)
                    Spacer()
                    Text("\(Fmt.compactCount(tokens.output)) output · \(Fmt.compactCount(tokens.cacheRead)) cache read · \(Fmt.compactCount(tokens.cacheWrite)) cache write")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(faint)
                }
                .padding(.top, 10)
            }

            HStack(spacing: 8) {
                Text("TREE")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(faint)
                Text("agent → \(receipt.processes) processes → \(receipt.children) children → \(receipt.ports.isEmpty ? "no ports" : "port \(portsText)")")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(muted)
            }
            .padding(.top, 22)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("MEMORY")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(faint)
                    Spacer()
                    Text("\(memoryText) peak · hold after")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(faint)
                }
                Sparkline(
                    values: [1.2, 1.4, 1.8, 2.4, 3.1, 3.9, 4.8, 6.0, 7.1, 8.4, 9.6, 10.7, 11.6, 12.4, 12.4],
                    tint: signal,
                    fill: true,
                    lineWidth: 2
                )
                .frame(height: 92)
            }
            .padding(.top, 28)

            HStack(alignment: .center, spacing: 12) {
                Rectangle()
                    .fill(receipt.state == "HELD" ? signal : green)
                    .frame(width: 3, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(receipt.action.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(receipt.state == "HELD" ? signal : green)
                    Text("Loadhold holds the whole session tree. Work is preserved; memory is held until you stop it.")
                        .font(.system(size: 10))
                        .foregroundStyle(muted)
                }
                Spacer()
            }
            .padding(16)
            .background(line.opacity(0.18), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .padding(.top, 22)

            Spacer(minLength: 24)

            Text("A 32 GB upgrade won’t save you from a 44 GB leak.")
                .font(.system(size: 27, weight: .regular, design: .serif))
                .tracking(-0.6)
                .foregroundStyle(ink)
                .fixedSize(horizontal: false, vertical: true)

            Text("HOLD THE SESSION. NOT THE HARDWARE BUDGET.")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(1.4)
                .foregroundStyle(signal)
                .padding(.top, 8)

            Spacer(minLength: 24)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("loadhold.arwaalabs.com")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(faint)
                    Text("LOCAL-ONLY · NO ACCOUNT · \(dateText)")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(faint)
                    Text("THE 30 GB CLUB / LOADHOLD.ARWAALABS.COM/CLUB")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(signal)
                        .padding(.top, 4)
                }
                Spacer()
                ReceiptQRCode(text: "https://loadhold.arwaalabs.com/club")
            }
        }
        .padding(64)
        .frame(width: 1080, height: 1350, alignment: .topLeading)
        .background(paper)
    }

    private func receiptMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(faint)
            Text(value)
                .font(.system(size: 18, weight: .medium, design: .monospaced))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
enum ReceiptExporter {
    static func make(_ receipt: SessionReceipt) -> (data: Data, image: NSImage)? {
        let view = SessionReceiptView(receipt: receipt)
            .frame(width: 1080, height: 1350)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        renderer.isOpaque = true
        if #available(macOS 26.0, *) {
            renderer.allowedDynamicRange = .standard
        }
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let data = rep.representation(using: .png, properties: [:])
        else { return nil }
        return (data, image)
    }

    static func save(_ receipt: SessionReceipt) -> URL? {
        guard let rendered = make(receipt) else { return nil }
        let directory = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let safeAgent = receipt.agent
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "/", with: "-")
        let url = directory.appendingPathComponent("Loadhold-\(safeAgent)-\(formatter.string(from: Date())).png")
        do {
            try rendered.data.write(to: url)
        } catch {
            return nil
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([rendered.image])
        return url
    }
}


struct ReceiptQRCode: View {
    var text: String

    private func image() -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)) else { return nil }
        let context = CIContext()
        guard let cg = context.createCGImage(output, from: output.extent) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: 86, height: 86))
    }

    var body: some View {
        if let image = image() {
            Image(nsImage: image)
                .interpolation(.none)
                .resizable()
                .frame(width: 86, height: 86)
                .background(Color.white)
        }
    }
}
