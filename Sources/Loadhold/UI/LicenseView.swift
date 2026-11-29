import SwiftUI
import AppKit

final class LicenseUIState: ObservableObject {
    @Published var key = ""
    @Published var copied = false
}

struct LicenseView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var license = LicenseManager.shared
    @StateObject private var ui = LicenseUIState()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                IconChip(symbol: "checkmark.seal", tint: palette.accent, size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Loadhold 1.0").font(.system(size: 16, weight: .bold, design: .rounded))
                    Text(license.status).font(.system(size: 10)).foregroundStyle(.secondary)
                }
                Spacer()
                if !license.needsActivation {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                }
            }
            .padding(18)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if license.isFoundingCopy {
                        foundingState
                    } else if license.isLicensed {
                        licensedState
                    } else {
                        trialState
                        pricing
                        activation
                    }
                }
                .padding(18)
            }
            Divider()

            HStack(spacing: 8) {
                Text(license.isFoundingCopy
                     ? "Open source · GPLv3 · no key needed"
                     : "Offline activation · no account · no license server")
                    .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                Spacer()
                Button {
                    NSWorkspace.shared.open(LicenseManager.repositoryURL)
                } label: {
                    Text("★ Star on GitHub").font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.accent)
                }
                .buttonStyle(.plain)
                Button {
                    NSWorkspace.shared.open(LicenseManager.newPullRequestURL)
                } label: {
                    Text("Pull requests").font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
        }
        .frame(width: 620, height: 720)
        .background(palette.bg)
        .environment(\.palette, palette)
    }

    private var foundingState: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Free software").font(.system(size: 17, weight: .bold, design: .rounded))
                    Text("Loadhold 1.0 · GPLv3").font(.system(size: 9.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Text("GPLv3")
                    .font(.system(size: 8, weight: .bold)).tracking(0.7)
                    .foregroundStyle(palette.network)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(palette.network.opacity(0.12), in: Capsule())
            }
            Divider().opacity(0.4)
            Text("Loadhold is free software under GNU GPLv3.")
                .font(.system(size: 13, weight: .semibold))
            Text("Read it, build it, change it, share it. The signed DMG is free to download; there is no key, no limit and no account.")
                .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Text("No payment, no key, no account. If you distribute a modified build, it must stay GPLv3.")
                .font(.system(size: 9)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
    }

    private var trialState: some View {
        VStack(alignment: .leading, spacing: 8) {
            if license.isTrialActive {
                HStack {
                    Text("Full-featured trial").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(license.trialDaysRemaining) days left").font(.system(size: 11, weight: .semibold)).foregroundStyle(palette.disk)
                }
                Meter(fraction: 1 - Double(license.trialDaysRemaining) / Double(LicenseManager.trialDays), tint: palette.accent, height: 5)
                Text("Everything is unlocked: cache guard, idle/swap parking, orphan reaper, quota pacer and invoice exports. The trial is local; Loadhold never phones home.")
                    .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("This build is not licensed").font(.system(size: 13, weight: .semibold)).foregroundStyle(palette.red)
                Text("Enter a license below to unlock Loadhold. Your local history, projects and settings are already on this Mac; activation does not upload anything.")
                    .font(.system(size: 9.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
    }

    private var pricing: some View {
        HStack(spacing: 10) {
            priceCard(.personal)
            priceCard(.studio)
        }
    }

    private func priceCard(_ tier: LicenseTier) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(tier.label).font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(tier.price).font(.system(size: 24, weight: .bold, design: .rounded))
            }
            Text("one-time · \(tier.seats) Macs\(tier == .studio ? " / 5 seats" : "")")
                .font(.system(size: 8.5)).foregroundStyle(.secondary)
            Text(tier.blurb).font(.system(size: 9)).foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text("Every 1.x update included").font(.system(size: 8)).foregroundStyle(.tertiary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .background(tier == .personal ? palette.accent.opacity(0.08) : palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(tier == .personal ? palette.accent.opacity(0.35) : palette.line, lineWidth: 0.8))
    }

    private var activation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ACTIVATE A LICENSE").font(.system(size: 8.5, weight: .semibold)).tracking(0.7).foregroundStyle(.tertiary)
            TextEditor(text: $ui.key)
                .font(.system(size: 10, design: .monospaced))
                .frame(height: 92)
                .padding(6)
                .background(palette.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
                .scrollContentBackground(.hidden)
            HStack(spacing: 8) {
                Text("Machine ID").font(.system(size: 9.5)).foregroundStyle(.secondary)
                Text(license.machineID).font(.system(size: 9, design: .monospaced)).textSelection(.enabled)
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(license.machineID, forType: .string)
                    ui.copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { ui.copied = false }
                } label: {
                    Text(ui.copied ? "Copied" : "Copy").font(.system(size: 9, weight: .semibold)).foregroundStyle(palette.accent)
                }
                .buttonStyle(.plain)
                Spacer()
                PillButton(title: "Activate", tint: palette.accent) {
                    if license.activate(ui.key) {
                        ui.key = ""
                        model.lastAction = "License activated · \(license.status)"
                        dismiss()
                    }
                }
            }
            if let error = license.lastError {
                Text(error).font(.system(size: 9)).foregroundStyle(palette.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Keys are signed offline. A machine-bound key must match the Machine ID above; an unbound key is limited by its seat count as a license term.")
                .font(.system(size: 8)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
    }

    private var licensedState: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(license.info?.tier.label ?? "Licensed").font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Up to \(license.info?.seats ?? 0) Macs · \(license.info?.email ?? "no email on the key")")
                        .font(.system(size: 9.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Text("ACTIVE").font(.system(size: 8, weight: .bold)).tracking(0.6).foregroundStyle(palette.network)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(palette.network.opacity(0.12), in: Capsule())
            }
            Divider().opacity(0.4)
            Text("Issued \(license.info?.issued ?? "—") · ID \(license.info?.id ?? "—")")
                .font(.system(size: 8.5, design: .monospaced)).foregroundStyle(.tertiary)
            Text("Loadhold reads only local logs and telemetry. Activation is a local signature check; there is no license server and no account.")
                .font(.system(size: 9)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.line, lineWidth: 0.7))
    }
}
