import Foundation
import CryptoKit
import SwiftUI

// MARK: - Offline license format

enum LicenseTier: String, Codable, Sendable, CaseIterable {
    case personal
    case studio

    var label: String {
        switch self {
        case .personal: "Personal"
        case .studio: "Studio Pack"
        }
    }

    var price: String {
        switch self {
        case .personal: "Free"
        case .studio: "Free"
        }
    }

    var seats: Int {
        switch self {
        case .personal: 3
        case .studio: 5
        }
    }

    var blurb: String {
        switch self {
        case .personal: "One person · up to 3 Macs · every 1.x update"
        case .studio: "Up to 5 seats · invoice exports · priority support"
        }
    }
}

struct LicenseInfo: Sendable, Equatable {
    var tier: LicenseTier
    var seats: Int
    var email: String?
    var issued: String
    var id: String
    var machines: [String]
    var machineBound: Bool
}

enum LicenseError: LocalizedError, Equatable {
    case malformed
    case badSignature
    case unsupportedVersion
    case unknownTier
    case wrongMachine
    case expiredTrial

    var errorDescription: String? {
        switch self {
        case .malformed: "That key is not a Loadhold license. Check the whole key, including the LHO- prefix and the dot."
        case .badSignature: "The license signature does not match. Paste the key exactly; do not edit it."
        case .unsupportedVersion: "This key was issued by a newer Loadhold. Update the app first."
        case .unknownTier: "The license tier is not recognised."
        case .wrongMachine: "This license is bound to a different Mac. Use a Personal or Studio key with a free seat, or contact support."
        case .expiredTrial: "The trial has ended."
        }
    }
}

enum LicenseKey {
    /// Offline, symmetric signature. It is intentionally simple and local: the
    /// app never contacts a licensing server. Replace this secret and the
    /// generator's secret together before selling keys publicly.
    static let secret = "REPLACE-ME-BEFORE-ISSUING-SIGNED-BUILD-KEYS"

    private struct Payload: Codable {
        var v: Int
        var tier: String
        var seats: Int
        var email: String?
        var issued: String
        var id: String
        var machines: [String]?
    }

    static func verify(_ value: String, machineID: String) -> Result<LicenseInfo, LicenseError> {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("LHO-"), trimmed.contains(".") else { return .failure(.malformed) }
        let body = String(trimmed.dropFirst(4))
        let parts = body.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2,
              let payloadData = base64URLDecode(String(parts[0])),
              let signature = base64URLDecode(String(parts[1]))
        else { return .failure(.malformed) }

        let key = SymmetricKey(data: Data(secret.utf8))
        let expected = HMAC<SHA256>.authenticationCode(for: payloadData, using: key)
        guard Data(expected) == signature else { return .failure(.badSignature) }

        guard let payload = try? JSONDecoder().decode(Payload.self, from: payloadData) else {
            return .failure(.malformed)
        }
        guard payload.v == 1 else { return .failure(.unsupportedVersion) }
        guard let tier = LicenseTier(rawValue: payload.tier) else { return .failure(.unknownTier) }
        let machines = payload.machines ?? []
        if !machines.isEmpty, !machines.contains(machineID) {
            return .failure(.wrongMachine)
        }
        return .success(LicenseInfo(
            tier: tier,
            seats: max(1, payload.seats),
            email: payload.email,
            issued: payload.issued,
            id: payload.id,
            machines: machines,
            machineBound: !machines.isEmpty
        ))
    }

    // The generator lives in tools/licensegen.swift and uses the same format.
    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func base64URLDecode(_ value: String) -> Data? {
        var base = value
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let padding = (4 - base.count % 4) % 4
        if padding > 0 { base += String(repeating: "=", count: padding) }
        return Data(base64Encoded: base)
    }
}

// MARK: - Trial + license state

@MainActor
final class LicenseManager: ObservableObject {
    static let shared = LicenseManager()
    static let trialDays = 14

    /// Open source: the app is unlocked and GPLv3. Set this to false only if a
    /// paid signed-build flow returns; the source license does not change.
    static let freeLaunch = true
    static let requestEmail = "business@arwaalabs.com"
    static let requestURL = URL(string: "mailto:\(requestEmail)?subject=Loadhold%20support")!
    static let repositoryURL = URL(string: "https://github.com/AUQIB92/loadhold")!
    static let pullRequestsURL = URL(string: "https://github.com/AUQIB92/loadhold/pulls")!
    static let newPullRequestURL = URL(string: "https://github.com/AUQIB92/loadhold/compare")!

    @Published private(set) var info: LicenseInfo?
    @Published private(set) var trialStartedAt: Date
    @Published var lastError: String?

    private let defaults = UserDefaults.standard
    private let trialKey = "loadhold.trialStartedAt"
    private let licenseKey = "loadhold.licenseKey"

    private init() {
        if let stamp = defaults.object(forKey: trialKey) as? Date {
            trialStartedAt = stamp
        } else {
            let now = Date()
            trialStartedAt = now
            defaults.set(now, forKey: trialKey)
        }
        if let saved = defaults.string(forKey: licenseKey) {
            switch LicenseKey.verify(saved, machineID: Self.machineID) {
            case .success(let value):
                info = value
            case .failure:
                info = nil
            }
        }
    }

    var trialEndsAt: Date {
        trialStartedAt.addingTimeInterval(Double(Self.trialDays) * 86_400)
    }

    var trialDaysRemaining: Int {
        max(0, Int(ceil(trialEndsAt.timeIntervalSinceNow / 86_400)))
    }

    var isTrialActive: Bool { Date() < trialEndsAt }
    var isLicensed: Bool { info != nil }
    var isFoundingCopy: Bool { Self.freeLaunch && info == nil }
    var needsActivation: Bool { !Self.freeLaunch && !isLicensed && !isTrialActive }
    var canUseApp: Bool { Self.freeLaunch || isLicensed || isTrialActive }

    var status: String {
        if let info {
            return "\(info.tier.label) · up to \(info.seats) seat\(info.seats == 1 ? "" : "s")"
        }
        if Self.freeLaunch {
            return "Open source · GPLv3"
        }
        if isTrialActive {
            return "Trial · \(trialDaysRemaining) day\(trialDaysRemaining == 1 ? "" : "s") left"
        }
        return "Trial ended"
    }

    var machineID: String { Self.machineID }

    @discardableResult
    func activate(_ key: String) -> Bool {
        switch LicenseKey.verify(key, machineID: Self.machineID) {
        case .success(let value):
            info = value
            lastError = nil
            defaults.set(key.trimmingCharacters(in: .whitespacesAndNewlines), forKey: licenseKey)
            return true
        case .failure(let error):
            lastError = error.localizedDescription
            return false
        }
    }

    func deactivate() {
        info = nil
        defaults.removeObject(forKey: licenseKey)
    }

    nonisolated static var machineID: String {
        let uuid = Sysctl.string("kern.uuid") ?? ProcessInfo.processInfo.hostName
        let model = Sysctl.string("hw.model") ?? "Mac"
        let digest = SHA256.hash(data: Data("\(uuid)|\(model)".utf8))
        let hex = digest.map { String(format: "%02X", $0) }.joined()
        return String(hex.prefix(16))
    }
}
