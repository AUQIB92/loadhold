#!/usr/bin/env swift
import Foundation
import CryptoKit

// Loadhold offline license generator.
//
// Run:
//   swift tools/licensegen.swift --tier personal --email you@example.com
//   swift tools/licensegen.swift --tier studio --email studio@example.com --machines AABBCCDDEEFF0011,1122334455667788
//
// The app verifies the same HMAC-SHA256 with the secret embedded in
// LicenseManager.swift. Replace both secrets before selling public keys.

let secret = ProcessInfo.processInfo.environment["LOADHOLD_LICENSE_SECRET"]
    ?? "REPLACE-ME-BEFORE-ISSUING-SIGNED-BUILD-KEYS"

struct Payload: Codable {
    var v: Int
    var tier: String
    var seats: Int
    var email: String?
    var issued: String
    var id: String
    var machines: [String]?
}

func argument(_ name: String) -> String? {
    guard let index = CommandLine.arguments.firstIndex(of: name), index + 1 < CommandLine.arguments.count else { return nil }
    return CommandLine.arguments[index + 1]
}

func base64URL(_ data: Data) -> String {
    data.base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
}

let tierValue = argument("--tier") ?? "personal"
let tier = tierValue == "studio" ? "studio" : "personal"
let seats = Int(argument("--seats") ?? "") ?? (tier == "studio" ? 5 : 3)
let email = argument("--email")
let machineArg = argument("--machines")
let machines = machineArg?
    .split(separator: ",")
    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
    .filter { !$0.isEmpty }
let id = argument("--id") ?? UUID().uuidString.lowercased()
let issued = ISO8601DateFormatter().string(from: Date())

let payload = Payload(
    v: 1,
    tier: tier,
    seats: seats,
    email: email,
    issued: issued,
    id: id,
    machines: machines
)
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]
let payloadData = try encoder.encode(payload)
let key = SymmetricKey(data: Data(secret.utf8))
let signature = Data(HMAC<SHA256>.authenticationCode(for: payloadData, using: key))
print("LHO-\(base64URL(payloadData)).\(base64URL(signature))")
