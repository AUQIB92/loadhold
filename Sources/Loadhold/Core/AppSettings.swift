import Foundation
import SwiftUI

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard

    @Published var themeID: String {
        didSet { defaults.set(themeID, forKey: "themeID") }
    }
    @Published var menuBarMetric: String {
        didSet { defaults.set(menuBarMetric, forKey: "menuBarMetric") }
    }
    @Published var showMenuBarText: Bool {
        didSet { defaults.set(showMenuBarText, forKey: "showMenuBarText") }
    }
    @Published var sampleInterval: Double {
        didSet { defaults.set(sampleInterval, forKey: "sampleInterval") }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: "notificationsEnabled") }
    }
    @Published var showAlertsInOverview: Bool {
        didSet { defaults.set(showAlertsInOverview, forKey: "showAlertsInOverview") }
    }
    @Published var menuBarOrder: [String] {
        didSet { defaults.set(menuBarOrder, forKey: "menuBarOrder") }
    }
    @Published var agentMemoryLimitGB: Double {
        didSet { defaults.set(agentMemoryLimitGB, forKey: "agentMemoryLimitGB") }
    }
    @Published var agentCPUMinutesLimit: Double {
        didSet { defaults.set(agentCPUMinutesLimit, forKey: "agentCPUMinutesLimit") }
    }
    @Published var agentWallHoursLimit: Double {
        didSet { defaults.set(agentWallHoursLimit, forKey: "agentWallHoursLimit") }
    }
    @Published var electricityRate: Double {
        didSet { defaults.set(electricityRate, forKey: "electricityRate") }
    }
    @Published var autoPauseRunaway: Bool {
        didSet { defaults.set(autoPauseRunaway, forKey: "autoPauseRunaway") }
    }
    @Published var agentSessionDollarLimit: Double {
        didSet { defaults.set(agentSessionDollarLimit, forKey: "agentSessionDollarLimit") }
    }
    @Published var agentDailyDollarLimit: Double {
        didSet { defaults.set(agentDailyDollarLimit, forKey: "agentDailyDollarLimit") }
    }
    @Published var autoPauseOnBudget: Bool {
        didSet { defaults.set(autoPauseOnBudget, forKey: "autoPauseOnBudget") }
    }
    @Published var cacheGuardEnabled: Bool {
        didSet { defaults.set(cacheGuardEnabled, forKey: "cacheGuardEnabled") }
    }
    @Published var cacheFallbackTTLMinutes: Double {
        didSet { defaults.set(cacheFallbackTTLMinutes, forKey: "cacheFallbackTTLMinutes") }
    }
    @Published var cacheWarnMinutes: Double {
        didSet { defaults.set(cacheWarnMinutes, forKey: "cacheWarnMinutes") }
    }
    @Published var autoIdlePause: Bool {
        didSet { defaults.set(autoIdlePause, forKey: "autoIdlePause") }
    }
    @Published var autoIdleMinutes: Double {
        didSet { defaults.set(autoIdleMinutes, forKey: "autoIdleMinutes") }
    }
    @Published var quietAlertEnabled: Bool {
        didSet { defaults.set(quietAlertEnabled, forKey: "quietAlertEnabled") }
    }
    @Published var quietAlertMinutes: Double {
        didSet { defaults.set(quietAlertMinutes, forKey: "quietAlertMinutes") }
    }
    @Published var autoSwapGuard: Bool {
        didSet { defaults.set(autoSwapGuard, forKey: "autoSwapGuard") }
    }
    @Published var autoSwapGB: Double {
        didSet { defaults.set(autoSwapGB, forKey: "autoSwapGB") }
    }
    @Published var quotaPacingEnabled: Bool {
        didSet { defaults.set(quotaPacingEnabled, forKey: "quotaPacingEnabled") }
    }
    @Published var quotaPlanTier: String {
        didSet { defaults.set(quotaPlanTier, forKey: "quotaPlanTier") }
    }
    @Published var quotaFiveHourCapMillions: Double {
        didSet { defaults.set(quotaFiveHourCapMillions, forKey: "quotaFiveHourCapMillions") }
    }
    @Published var quotaWeeklyCapMillions: Double {
        didSet { defaults.set(quotaWeeklyCapMillions, forKey: "quotaWeeklyCapMillions") }
    }
    @Published var quotaAnomalyEnabled: Bool {
        didSet { defaults.set(quotaAnomalyEnabled, forKey: "quotaAnomalyEnabled") }
    }
    @Published var chargebackBusinessName: String {
        didSet { defaults.set(chargebackBusinessName, forKey: "chargebackBusinessName") }
    }
    @Published var chargebackClientName: String {
        didSet { defaults.set(chargebackClientName, forKey: "chargebackClientName") }
    }
    @Published var chargebackNote: String {
        didSet { defaults.set(chargebackNote, forKey: "chargebackNote") }
    }

    private init() {
        themeID = defaults.string(forKey: "themeID") ?? "vitals"
        menuBarMetric = defaults.string(forKey: "menuBarMetric") ?? "score"
        showMenuBarText = defaults.object(forKey: "showMenuBarText") as? Bool ?? true
        sampleInterval = max(1, defaults.object(forKey: "sampleInterval") as? Double ?? 2)
        notificationsEnabled = defaults.object(forKey: "notificationsEnabled") as? Bool ?? false
        showAlertsInOverview = defaults.object(forKey: "showAlertsInOverview") as? Bool ?? true
        menuBarOrder = defaults.stringArray(forKey: "menuBarOrder") ?? ["cpu", "memory", "network", "battery", "temperature"]
        agentMemoryLimitGB = defaults.object(forKey: "agentMemoryLimitGB") as? Double ?? 8
        agentCPUMinutesLimit = defaults.object(forKey: "agentCPUMinutesLimit") as? Double ?? 120
        agentWallHoursLimit = defaults.object(forKey: "agentWallHoursLimit") as? Double ?? 6
        electricityRate = defaults.object(forKey: "electricityRate") as? Double ?? 0.17
        autoPauseRunaway = defaults.bool(forKey: "autoPauseRunaway")
        agentSessionDollarLimit = defaults.object(forKey: "agentSessionDollarLimit") as? Double ?? 10
        agentDailyDollarLimit = defaults.object(forKey: "agentDailyDollarLimit") as? Double ?? 50
        autoPauseOnBudget = defaults.bool(forKey: "autoPauseOnBudget")
        cacheGuardEnabled = defaults.object(forKey: "cacheGuardEnabled") as? Bool ?? true
        cacheFallbackTTLMinutes = defaults.object(forKey: "cacheFallbackTTLMinutes") as? Double ?? 5
        cacheWarnMinutes = defaults.object(forKey: "cacheWarnMinutes") as? Double ?? 2
        autoIdlePause = defaults.object(forKey: "autoIdlePause") as? Bool ?? true
        autoIdleMinutes = defaults.object(forKey: "autoIdleMinutes") as? Double ?? 20
        quietAlertEnabled = defaults.object(forKey: "quietAlertEnabled") as? Bool ?? true
        quietAlertMinutes = defaults.object(forKey: "quietAlertMinutes") as? Double ?? 10
        autoSwapGuard = defaults.object(forKey: "autoSwapGuard") as? Bool ?? true
        autoSwapGB = defaults.object(forKey: "autoSwapGB") as? Double ?? 8
        quotaPacingEnabled = defaults.object(forKey: "quotaPacingEnabled") as? Bool ?? true
        quotaPlanTier = defaults.string(forKey: "quotaPlanTier") ?? QuotaPlanTier.claudeMax.rawValue
        quotaFiveHourCapMillions = defaults.object(forKey: "quotaFiveHourCapMillions") as? Double ?? 0
        quotaWeeklyCapMillions = defaults.object(forKey: "quotaWeeklyCapMillions") as? Double ?? 0
        quotaAnomalyEnabled = defaults.object(forKey: "quotaAnomalyEnabled") as? Bool ?? true
        chargebackBusinessName = defaults.string(forKey: "chargebackBusinessName") ?? ""
        chargebackClientName = defaults.string(forKey: "chargebackClientName") ?? ""
        chargebackNote = defaults.string(forKey: "chargebackNote") ?? ""
    }

    func palette(dark: Bool) -> Palette {
        Palette.make(id: themeID, dark: dark)
    }
}
