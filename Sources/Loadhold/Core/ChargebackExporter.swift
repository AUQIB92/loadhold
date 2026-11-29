import Foundation
import SwiftUI
import AppKit

/// Builds a local, invoice-ready CSV or PDF from the daily project ledger.
/// The token cost is API-equivalent from the local price table; the energy cost
/// is an estimate. Neither is presented as a vendor bill.
enum ChargebackExporter {
    static func summary(snapshot: MetricSnapshot, range: ChargebackRange, now: Date = Date()) -> ChargebackSummary {
        ChargebackStore().summary(range: range, snapshot: snapshot, now: now)
    }

    static func csv(summary: ChargebackSummary, business: String, client: String, note: String) -> String {
        var rows: [String] = []
        if !business.isEmpty { rows.append("Business,\(escape(business))") }
        if !client.isEmpty { rows.append("Client,\(escape(client))") }
        rows.append("Period,\(escape(summary.periodLabel))")
        rows.append("Generated,\(escape(summary.end.formatted(date: .abbreviated, time: .shortened)))")
        if !note.isEmpty { rows.append("Note,\(escape(note))") }
        rows.append("")
        rows.append("Project,Days,Agent tokens,Agent cost USD,Agent hours,Energy Wh,Energy cost USD,Total USD,Processes,Ports")
        for line in summary.lines {
            rows.append([
                escape(line.name),
                "\(line.days)",
                "\(line.agentTokens)",
                money(line.agentCost),
                String(format: "%.2f", line.agentHours),
                String(format: "%.1f", line.energyWh),
                money(line.energyCost),
                money(line.totalCost),
                "\(line.processes)",
                escape(line.ports.map(String.init).joined(separator: " "))
            ].joined(separator: ","))
        }
        rows.append([
            "TOTAL",
            "\(summary.dayCount)",
            "\(summary.totalTokens)",
            money(summary.totalAgentCost),
            String(format: "%.2f", summary.totalAgentHours),
            String(format: "%.1f", summary.totalEnergyWh),
            money(summary.totalEnergyCost),
            money(summary.totalCost),
            "\(summary.totalProcesses)",
            ""
        ].joined(separator: ","))
        rows.append("")
        rows.append("\"Token cost is API-equivalent from local logs; energy is estimated. Generated offline by Loadhold.\"")
        return rows.joined(separator: "\n") + "\n"
    }

    @MainActor
    static func save(snapshot: MetricSnapshot, range: ChargebackRange, format: ChargebackFormat) -> URL? {
        let summary = summary(snapshot: snapshot, range: range)
        let defaults = UserDefaults.standard
        let business = defaults.string(forKey: "chargebackBusinessName") ?? ""
        let client = defaults.string(forKey: "chargebackClientName") ?? ""
        let note = defaults.string(forKey: "chargebackNote") ?? ""

        let directory = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        let base = "Loadhold-Chargeback-\(range.shortLabel)-\(formatter.string(from: Date()))"

        switch format {
        case .csv:
            let url = directory.appendingPathComponent("\(base).csv")
            guard let data = csv(summary: summary, business: business, client: client, note: note).data(using: .utf8) else { return nil }
            do { try data.write(to: url, options: .atomic); return url } catch { return nil }

        case .pdf:
            guard let data = pdfData(summary: summary, business: business, client: client, note: note) else { return nil }
            let url = directory.appendingPathComponent("\(base).pdf")
            do { try data.write(to: url, options: .atomic); return url } catch { return nil }
        }
    }

    @MainActor
    static func pdfData(summary: ChargebackSummary, business: String, client: String, note: String) -> Data? {
        let view = ChargebackInvoiceView(
            summary: summary,
            business: business,
            client: client,
            note: note
        )
        .frame(width: 612, height: 792)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        renderer.isOpaque = true
        guard let image = renderer.nsImage else { return nil }

        let data = NSMutableData()
        var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil)
        else { return nil }

        context.beginPDFPage(nil)
        NSGraphicsContext.saveGraphicsState()
        let graphics = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.current = graphics
        image.draw(in: NSRect(x: 0, y: 0, width: 612, height: 792), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()
        return data as Data
    }

    private static func money(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    private static func escape(_ value: String) -> String {
        let clean = value.replacingOccurrences(of: "\"", with: "\"\"")
        if clean.contains(",") || clean.contains("\"") || clean.contains("\n") {
            return "\"\(clean)\""
        }
        return clean
    }
}

struct ChargebackInvoiceView: View {
    var summary: ChargebackSummary
    var business: String
    var client: String
    var note: String

    private let ink = Color(hex: 0x151515)
    private let muted = Color(hex: 0x686868)
    private let line = Color.black.opacity(0.14)
    private let paper = Color.white
    private let accent = Color(hex: 0x1D4ED8)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LOADHOLD").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundStyle(ink)
                    Text("PROJECT CHARGEBACK").font(.system(size: 8, weight: .bold)).tracking(1.8).foregroundStyle(accent)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("INVOICE-READY").font(.system(size: 8, weight: .bold)).tracking(1.2).foregroundStyle(muted)
                    Text(summary.periodLabel).font(.system(size: 9)).foregroundStyle(muted)
                }
            }

            Rectangle().fill(line).frame(height: 1).padding(.vertical, 14)

            HStack(alignment: .top, spacing: 30) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("FROM").font(.system(size: 7, weight: .bold)).tracking(1).foregroundStyle(muted)
                    Text(business.isEmpty ? "Loadhold user" : business).font(.system(size: 11, weight: .semibold)).foregroundStyle(ink)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("PREPARED FOR").font(.system(size: 7, weight: .bold)).tracking(1).foregroundStyle(muted)
                    Text(client.isEmpty ? "Client project" : client).font(.system(size: 11, weight: .semibold)).foregroundStyle(ink)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("TOTAL").font(.system(size: 7, weight: .bold)).tracking(1).foregroundStyle(muted)
                    Text(Fmt.money(summary.totalCost)).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(ink)
                    Text("API-equivalent + estimated energy").font(.system(size: 7)).foregroundStyle(muted)
                }
            }

            HStack(spacing: 8) {
                summaryTile("AGENT TOKENS", Fmt.compactCount(summary.totalTokens))
                summaryTile("AGENT COST", Fmt.money(summary.totalAgentCost))
                summaryTile("AGENT HOURS", String(format: "%.1f h", summary.totalAgentHours))
                summaryTile("ENERGY", String(format: "%.1f Wh", summary.totalEnergyWh))
                summaryTile("ENERGY COST", Fmt.money(summary.totalEnergyCost))
            }
            .padding(.top, 16)

            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Text("PROJECT").frame(maxWidth: .infinity, alignment: .leading)
                    Text("DAYS").frame(width: 32, alignment: .trailing)
                    Text("TOKENS").frame(width: 58, alignment: .trailing)
                    Text("AGENT $").frame(width: 58, alignment: .trailing)
                    Text("HOURS").frame(width: 44, alignment: .trailing)
                    Text("ENERGY").frame(width: 55, alignment: .trailing)
                    Text("TOTAL").frame(width: 58, alignment: .trailing)
                }
                .font(.system(size: 7, weight: .bold)).tracking(0.4).foregroundStyle(muted)
                .padding(.vertical, 7)
                Divider().overlay(line)

                ForEach(summary.lines.prefix(18), id: \.id) { row in
                    HStack(spacing: 6) {
                        Text(row.name).font(.system(size: 8.5, weight: .medium)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(row.days)").font(.system(size: 8)).monospacedDigit().foregroundStyle(muted).frame(width: 32, alignment: .trailing)
                        Text(Fmt.compactCount(row.agentTokens)).font(.system(size: 8)).monospacedDigit().frame(width: 58, alignment: .trailing)
                        Text(Fmt.money(row.agentCost)).font(.system(size: 8)).monospacedDigit().frame(width: 58, alignment: .trailing)
                        Text(String(format: "%.1f", row.agentHours)).font(.system(size: 8)).monospacedDigit().frame(width: 44, alignment: .trailing)
                        Text(String(format: "%.0f Wh", row.energyWh)).font(.system(size: 8)).monospacedDigit().frame(width: 55, alignment: .trailing)
                        Text(Fmt.money(row.totalCost)).font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 58, alignment: .trailing)
                    }
                    .padding(.vertical, 5)
                    Divider().overlay(line.opacity(0.6))
                }

                if summary.lines.count > 18 {
                    Text("+ \(summary.lines.count - 18) more projects in the CSV export")
                        .font(.system(size: 7.5)).foregroundStyle(muted)
                        .padding(.top, 6)
                }

                HStack(spacing: 6) {
                    Text("TOTAL").font(.system(size: 8.5, weight: .bold)).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(summary.dayCount)").font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 32, alignment: .trailing)
                    Text(Fmt.compactCount(summary.totalTokens)).font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 58, alignment: .trailing)
                    Text(Fmt.money(summary.totalAgentCost)).font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 58, alignment: .trailing)
                    Text(String(format: "%.1f", summary.totalAgentHours)).font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 44, alignment: .trailing)
                    Text(String(format: "%.0f Wh", summary.totalEnergyWh)).font(.system(size: 8, weight: .semibold)).monospacedDigit().frame(width: 55, alignment: .trailing)
                    Text(Fmt.money(summary.totalCost)).font(.system(size: 8, weight: .bold)).monospacedDigit().frame(width: 58, alignment: .trailing)
                }
                .padding(.top, 8)
            }
            .padding(.top, 14)

            Spacer(minLength: 8)

            VStack(alignment: .leading, spacing: 4) {
                if !note.isEmpty {
                    Text(note).font(.system(size: 8)).foregroundStyle(ink).lineLimit(2)
                }
                Text("Token cost is API-equivalent from the local price table, not a vendor invoice. Energy is a kernel estimate. Active agent hours are session runtime, not billable labor. Generated offline; no data left this Mac.")
                    .font(.system(size: 7)).foregroundStyle(muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 10)
            Rectangle().fill(line).frame(height: 1).padding(.top, 8)
            HStack {
                Text("Loadhold · local-first agent guard").font(.system(size: 7, weight: .medium)).foregroundStyle(muted)
                Spacer()
                Text(summary.end.formatted(date: .abbreviated, time: .shortened)).font(.system(size: 7)).foregroundStyle(muted)
            }
            .padding(.top, 6)
        }
        .padding(36)
        .frame(width: 612, height: 792, alignment: .top)
        .background(paper)
        .foregroundStyle(ink)
    }

    private func summaryTile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 6.5, weight: .bold)).tracking(0.5).foregroundStyle(muted)
            Text(value).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(Color.black.opacity(0.035), in: RoundedRectangle(cornerRadius: 5))
    }
}
