import Foundation
import SwiftUI
import AppKit
import UserNotifications

@MainActor
final class AppModel: ObservableObject {
    @Published var snapshot = MetricSnapshot()
    @Published var history: [HistoryPoint] = []
    @Published var selectedTab: AppTab = .overview
    @Published var themeID: String = AppSettings.shared.themeID {
        didSet {
            AppSettings.shared.themeID = themeID
            objectWillChange.send()
        }
    }
    @Published var paletteOpen = false
    @Published var settingsOpen = false
    @Published var inspectorProcess: ProcessSample?
    @Published var isSampling = false
    @Published var lastError: String?
    @Published var brewPackages: [BrewPackage] = []
    @Published var dockerContainers: [DockerContainer] = []
    @Published var bluetoothDevices: [BluetoothDevice] = []
    @Published var loadingDeveloperData = false
    @Published var developerSection: DeveloperSection = .projects
    @Published var openFiles: [OpenFile] = []
    @Published var openFilesVolume: String?
    @Published var scanningFiles = false
    @Published var historyRange: HistoryRange = .hour
    @Published var didLoad = false
    @Published var demoMode = false
    @Published var events: [LoadholdEvent] = []
    @Published var health = HealthReport(score: 100, verdict: "Watching.", findings: [])
    @Published var askOpen = false
    @Published var shortcutsOpen = false
    @Published var holdNotice: HoldNotice?
    @Published var lastReceipt: SessionReceipt?
    @Published var askPrompt: String?
    @Published var stopTarget: StopTarget?
    @Published var lastAction: String?
    @Published var reclaimRecords: [ReclaimRecord] = []
    @Published var cacheAlertsAvoided = 0
    @Published var chargebackRange: ChargebackRange = .week
    @Published var licenseOpen = false
    @Published var junkGroups: [JunkGroup] = []
    @Published var junkScanning = false
    @Published var junkMessage: String?
    @Published var junkConfirm = false

    let settings = AppSettings.shared
    let license = LicenseManager.shared
    private let sampler = SystemSampler()
    private let store = HistoryStore()
    private let rollups = ReplayRollupStore()
    private let eventLog = EventLog()
    private var task: Task<Void, Never>?
    private var saveTick = 0
    private var notified = Set<String>()
    private var autoPaused = Set<Int32>()
    private var pausedPIDs = Set<Int32>()
    private var budgetStates: [Int32: String] = [:]
    private var lastCacheNotice: [String: Date] = [:]
    private var invalidationNotices: [String: Date] = [:]
    private var lastQuotaWallNotice = Date.distantPast
    private var lastQuotaAnomalyNotice = Date.distantPast
    private var quietNotified: [Int32: Date] = [:]
    private var lastSwapPauseAt: Date?
    private var globalHotKey: GlobalHotKey?
    private var holdTask: Task<Void, Never>?

    init() {
        history = store.points
        rollups.ingest(store.points)
        snapshot = MetricSnapshot()
        events = eventLog.events
        reclaimRecords = Self.loadReclaims()
        cacheAlertsAvoided = UserDefaults.standard.integer(forKey: "cacheAlertsAvoided")
        health = HealthReport(score: 100, verdict: "Reading this Mac…", findings: [])
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            // Never leave a SIGSTOPped agent behind when Loadhold quits.
            for pid in self.pausedPIDs where pid > 0 { kill(pid, SIGCONT) }
            self.store.save()
            self.eventLog.save()
        }
        installGlobalHold()
        KeyboardScroller.shared.install()
    }

    func start() {
        guard task == nil else { return }
        isSampling = true
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let value = await self.sampler.sample()
                let interval = max(1.0, AppSettings.shared.sampleInterval)
                await MainActor.run {
                    self.apply(value)
                }
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        isSampling = false
    }

    /// Raw readings for short spans; hourly rollups for day/week/month. The
    /// ring buffer holds ~16 hours, so longer spans come from `replay.sqlite`.
    func history(for range: HistoryRange) -> [HistoryPoint] {
        let cutoff = Date().addingTimeInterval(-range.seconds)
        if range.seconds <= 6 * 3600 {
            return store.points.filter { $0.t >= cutoff }
        }
        let rolled = rollups.series(since: cutoff)
        guard !rolled.isEmpty else {
            return store.points.filter { $0.t >= cutoff }
        }
        // Append the live part of the current hour so "now" is on the chart.
        let last = rolled.last?.t ?? cutoff
        let live = store.points.filter { $0.t > last }
        return rolled + live
    }

    // MARK: - Scratch-folder audit

    func scanJunk() {
        guard !junkScanning else { return }
        junkScanning = true
        junkMessage = nil
        Task.detached(priority: .utility) {
            let found = JunkAuditor().scan()
            await MainActor.run { [weak self] in
                self?.junkGroups = found
                self?.junkScanning = false
            }
        }
    }

    func trashJunk() {
        guard junkGroups.contains(where: \.isSafe) else { return }
        junkConfirm = true
    }

    func confirmTrashJunk() {
        junkConfirm = false
        let targets = junkGroups.filter(\.isSafe)
        guard !targets.isEmpty else { return }
        junkScanning = true
        Task.detached(priority: .userInitiated) {
            let result = JunkAuditor().trash(targets)
            let freed = Fmt.memCompact(result.bytes)
            let error = result.errors.first
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.junkGroups.removeAll { result.moved.contains($0.path) }
                self.junkMessage = error.map {
                    "Moved \(result.moved.count) · \(freed) · \($0)"
                } ?? "Moved \(result.moved.count) folder\(result.moved.count == 1 ? "" : "s") to the Trash · \(freed) freed"
                self.junkScanning = false
            }
        }
    }

    private func apply(_ value: MetricSnapshot) {
        // Keep the first real values visible immediately and then animate updates.
        snapshot = value
        didLoad = true
        store.append(value)
        history = store.points
        rollups.ingest(store.points, now: value.timestamp)
        let report = HealthEngine.evaluate(value, history: history)
        health = report
        _ = eventLog.ingest(value, score: report.score)
        trackBudgets(value)
        events = eventLog.events
        saveTick += 1
        if saveTick % 15 == 0 {
            store.save()
            eventLog.save()
        }
        if settings.notificationsEnabled { notifyIfNeeded(value) }
        checkCacheGuard(value)
        checkQuotaGuard(value)
        checkQuietAgents(value)
        applyAutoPause(value)
        if license.needsActivation, !licenseOpen { licenseOpen = true }
    }

    func previewStop(_ target: StopTarget) {
        stopTarget = target
    }

    func performStop(_ target: StopTarget, mode: StopMode) {
        let pids = affectedPIDs(for: target)
        let freed = memoryFreed(for: target)
        let orphanGroup = orphanGroup(for: target)
        Task {
            switch mode {
            case .pause:
                if case .agent(let agent) = target {
                    await sampler.pauseAgent(agent.pid)
                    await sampler.pausePIDs(pids.filter { $0 != agent.pid })
                    await MainActor.run { self.pausedPIDs.formUnion(pids) }
                }
            case .resume:
                if case .agent(let agent) = target {
                    await sampler.resumeAgent(agent.pid)
                    await sampler.resumePIDs(pids.filter { $0 != agent.pid })
                    autoPaused.remove(agent.pid)
                    await MainActor.run { self.pausedPIDs.subtract(pids) }
                }
            case .graceful:
                await sampler.stopPIDs(pids, force: false)
                await MainActor.run { self.pausedPIDs.subtract(pids) }
            case .force:
                await sampler.stopPIDs(pids, force: true)
                await MainActor.run { self.pausedPIDs.subtract(pids) }
            }
            await MainActor.run {
                let verb = mode == .pause ? "Paused" : (mode == .resume ? "Resumed" : (mode == .force ? "Force stopped" : "Stopping"))
                let detail = "\(target.title) · \(pids.count) process\(pids.count == 1 ? "" : "es") · \(Fmt.memCompact(freed))"
                eventLog.record(title: "\(verb) \(target.title)", detail: detail, symbol: mode == .pause ? "pause.circle" : "stop.circle", tint: "red")
                events = eventLog.events
                lastAction = detail
                if mode == .graceful || mode == .force, let orphanGroup {
                    recordReclaim(bytes: orphanGroup.memory, processes: orphanGroup.processes.count)
                }
                stopTarget = nil
                refreshNow()
            }
        }
    }

    func toggleProtect(_ agent: AgentHealth) {
        guard let project = agent.project else { return }
        let value = !agent.protected
        Task { await sampler.protectProject(project, value) }
        eventLog.record(title: value ? "Protected \(project)" : "Unprotected \(project)", detail: "\(agent.agent) session", symbol: value ? "lock.shield" : "lock.open", tint: "agents", severity: "info")
        events = eventLog.events
    }

    /// Hold every running agent session. Reversible: resume from the same card.
    func pauseAllAgents() {
        let running = snapshot.agentHealth.filter { $0.status != .paused }
        guard !running.isEmpty else {
            lastAction = "No running agent sessions"
            return
        }
        for agent in running {
            let tree = affectedPIDs(for: .agent(agent))
            pausedPIDs.formUnion(tree)
            autoPaused.insert(agent.pid)
            Task {
                await sampler.pauseAgent(agent.pid)
                await sampler.pausePIDs(tree.filter { $0 != agent.pid })
            }
        }
        eventLog.record(
            title: "Paused all agents",
            detail: "\(running.count) session\(running.count == 1 ? "" : "s") held with SIGSTOP",
            symbol: "pause.circle.fill",
            tint: "red"
        )
        events = eventLog.events
        lastAction = "Paused \(running.count) agent session\(running.count == 1 ? "" : "s")"
        refreshNow()
    }

    /// Hold the least-recently-active unprotected session. This is the
    /// concurrency guard's action: the user asked to add another agent, but the
    /// machine is already close to swap, so park the one that is not working.
    func holdQuietestAgent() {
        let candidates = snapshot.agentHealth.filter {
            $0.status != .paused && $0.status != .protected
                && $0.quietSeconds(now: snapshot.timestamp) >= 120
        }
        guard let candidate = candidates.max(by: {
            $0.quietSeconds(now: snapshot.timestamp) < $1.quietSeconds(now: snapshot.timestamp)
        }) else {
            lastAction = "No session has been quiet for 2 minutes; use Pause on the card you want to hold."
            return
        }
        showHold(HoldNotice(
            agent: candidate.agent,
            project: candidate.project,
            memory: candidate.memory,
            risk: candidate.score,
            held: true
        ))
        performStop(.agent(candidate), mode: .pause)
    }

    // MARK: - Parked sessions & cache

    var parkedAgents: [AgentHealth] {
        snapshot.agentHealth.filter { $0.status == .paused }
    }

    var parkedMemory: UInt64 {
        parkedAgents.map(\.memory).reduce(0, &+)
    }

    var nearestCache: CacheGuardSession? {
        snapshot.cacheSessions
            .filter { $0.secondsRemaining > 0 }
            .min(by: { $0.secondsRemaining < $1.secondsRemaining })
    }

    var cacheSummary: String {
        guard let cache = nearestCache else { return "—" }
        return "\(cache.title) \(Fmt.cacheCountdown(cache.secondsRemaining))"
    }

    var orphanGroups: [OrphanGroup] { snapshot.orphanGroups }

    var orphanCandidates: [ProcessSample] { snapshot.orphanGroups.map(\.root) }

    var reclaimedThisWeek: UInt64 {
        let cutoff = Date().addingTimeInterval(-7 * 86_400)
        return reclaimRecords.filter { $0.date >= cutoff }.map(\.bytes).reduce(0, &+)
    }

    var reclaimedProcessesThisWeek: Int {
        let cutoff = Date().addingTimeInterval(-7 * 86_400)
        return reclaimRecords.filter { $0.date >= cutoff }.map(\.processes).reduce(0, +)
    }

    func resumeAllAgents() {
        let held = parkedAgents
        guard !held.isEmpty else {
            lastAction = "No parked agent sessions"
            return
        }
        for agent in held {
            let tree = affectedPIDs(for: .agent(agent))
            autoPaused.remove(agent.pid)
            pausedPIDs.subtract(tree)
            Task {
                await sampler.resumeAgent(agent.pid)
                await sampler.resumePIDs(tree.filter { $0 != agent.pid })
            }
        }
        eventLog.record(
            title: "Resumed parked agents",
            detail: "\(held.count) session\(held.count == 1 ? "" : "s") · \(Fmt.memCompact(parkedMemory)) unparked",
            symbol: "play.circle.fill",
            tint: "network",
            severity: "info"
        )
        events = eventLog.events
        lastAction = "Resumed \(held.count) session\(held.count == 1 ? "" : "s")"
        refreshNow()
    }

    private func orphanGroup(for target: StopTarget) -> OrphanGroup? {
        guard case .process(let process) = target else { return nil }
        return snapshot.orphanGroups.first { $0.root.pid == process.pid }
    }

    private func recordReclaim(bytes: UInt64, processes: Int) {
        guard bytes > 0 || processes > 0 else { return }
        let cutoff = Date().addingTimeInterval(-7 * 86_400)
        reclaimRecords = reclaimRecords.filter { $0.date >= cutoff }
        reclaimRecords.append(ReclaimRecord(date: Date(), bytes: bytes, processes: processes))
        Self.saveReclaims(reclaimRecords)
        lastAction = "Reclaimed \(Fmt.memCompact(bytes)) from \(processes) orphan process\(processes == 1 ? "" : "es")"
    }

    private static func loadReclaims() -> [ReclaimRecord] {
        guard let data = UserDefaults.standard.data(forKey: "reclaimRecords"),
              let records = try? JSONDecoder().decode([ReclaimRecord].self, from: data)
        else { return [] }
        return records
    }

    private static func saveReclaims(_ records: [ReclaimRecord]) {
        guard let data = try? JSONEncoder().encode(Array(records.suffix(200))) else { return }
        UserDefaults.standard.set(data, forKey: "reclaimRecords")
    }

    private func affectedPIDs(for target: StopTarget) -> [Int32] {
        let byPID = Dictionary(uniqueKeysWithValues: snapshot.processes.map { ($0.pid, $0) })
        let childrenByParent = Dictionary(grouping: snapshot.processes, by: \.ppid)
        func tree(_ roots: [Int32]) -> Set<Int32> {
            var pids = Set<Int32>()
            var queue = roots
            while let pid = queue.popLast() {
                guard pids.insert(pid).inserted else { continue }
                queue.append(contentsOf: (childrenByParent[pid] ?? []).map(\.pid))
                _ = byPID[pid]
            }
            return pids
        }
        switch target {
        case .agent(let agent):
            return Array(tree([agent.pid]))
        case .project(let project):
            var roots = project.ports.map(\.pid)
            roots.append(contentsOf: snapshot.agents.filter { $0.project == project.name }.map(\.pid))
            return Array(tree(roots))
        case .port(let port):
            return Array(tree([port.pid]))
        case .process(let process):
            return Array(tree([process.pid]))
        }
    }

    func affectedProcesses(for target: StopTarget) -> [ProcessSample] {
        let pids = Set(affectedPIDs(for: target))
        return snapshot.processes.filter { pids.contains($0.pid) }.sorted { $0.memory > $1.memory }
    }

    func affectedPorts(for target: StopTarget) -> [PortInfo] {
        let pids = Set(affectedPIDs(for: target))
        return snapshot.ports.filter { pids.contains($0.pid) }
    }

    func memoryFreed(for target: StopTarget) -> UInt64 {
        let pids = Set(affectedPIDs(for: target))
        return snapshot.processes.filter { pids.contains($0.pid) }.map(\.memory).reduce(0, &+)
    }

    /// Record the moment a session crosses 80% or 100% of its budget once, so
    /// the timeline explains the pause instead of only showing the action.
    private func trackBudgets(_ snapshot: MetricSnapshot) {
        for agent in snapshot.agentHealth {
            guard let token = agent.token else { continue }
            let state = token.breach ? "breach" : (token.warn ? "warn" : "ok")
            guard budgetStates[agent.pid] != state else { continue }
            if state != "ok" {
                let threshold = state == "breach" ? "hit" : "approaching"
                eventLog.record(
                    title: "\(agent.agent) \(threshold) its token budget",
                    detail: "\(Fmt.money(token.dailyCost)) of \(Fmt.money(token.budgetUSD)) · \(agent.project ?? "no project")",
                    symbol: "dollarsign.circle",
                    tint: "agents",
                    severity: state == "breach" ? "warning" : "info"
                )
            }
            budgetStates[agent.pid] = state
        }
        let dailyLimit = settings.agentDailyDollarLimit
        if dailyLimit > 0, snapshot.tokenTotals.cost >= dailyLimit, budgetStates[-1] != "breach" {
            eventLog.record(
                title: "Daily token budget reached",
                detail: "\(Fmt.money(snapshot.tokenTotals.cost)) of \(Fmt.money(dailyLimit)) · \(snapshot.tokenTotals.sessions) sessions",
                symbol: "dollarsign.circle.fill",
                tint: "red",
                severity: "warning"
            )
            budgetStates[-1] = "breach"
        } else if dailyLimit <= 0 || snapshot.tokenTotals.cost < dailyLimit {
            budgetStates[-1] = nil
        }

        let live = Set(snapshot.agentHealth.map(\.pid))
        budgetStates = budgetStates.filter { live.contains($0.key) || $0.key == -1 }
    }

    private func applyAutoPause(_ snapshot: MetricSnapshot) {
        guard !demoMode else { return }
        let wantsRunaway = settings.autoPauseRunaway
        let wantsBudget = settings.autoPauseOnBudget
        let wantsIdle = settings.autoIdlePause
        let wantsSwap = settings.autoSwapGuard
        guard wantsRunaway || wantsBudget || wantsIdle || wantsSwap else { return }

        let now = snapshot.timestamp
        let dailyLimit = settings.agentDailyDollarLimit
        let dailyBreach = wantsBudget && dailyLimit > 0 && snapshot.tokenTotals.cost >= dailyLimit
        let idleThreshold = max(1, settings.autoIdleMinutes) * 60
        autoPaused.formIntersection(Set(snapshot.agentHealth.map(\.pid)))
        var pausedAny = false

        for agent in snapshot.agentHealth {
            guard !agent.protected, agent.status != .paused, !autoPaused.contains(agent.pid) else { continue }
            let runaway = wantsRunaway && agent.status == .runaway
            let budget = wantsBudget && ((agent.token?.breach ?? false) || dailyBreach)
            let idle = wantsIdle && effectiveIdle(agent, now: now) >= idleThreshold
            guard runaway || budget || idle else { continue }

            let reason: String
            if idle {
                reason = "Idle \(Fmt.duration(effectiveIdle(agent, now: now))) · \(Fmt.memCompact(agent.memory)) parked · resume anytime"
            } else if budget {
                reason = agent.reasons.joined(separator: " · ")
            } else {
                reason = agent.reasons.joined(separator: " · ")
            }
            pauseForGuard(agent, reason: reason)
            pausedAny = true
        }

        let swapBytes = settings.autoSwapGB * 1_073_741_824
        if wantsSwap, !pausedAny, Double(snapshot.memory.swapUsed) >= swapBytes {
            let cooldown = lastSwapPauseAt.map { now.timeIntervalSince($0) < 120 } ?? false
            if !cooldown,
               let candidate = snapshot.agentHealth
                    .filter({ !$0.protected && $0.status != .paused && !autoPaused.contains($0.pid) })
                    .filter({ effectiveIdle($0, now: now) >= 120 })
                    .max(by: { effectiveIdle($0, now: now) < effectiveIdle($1, now: now) }) {
                let idle = effectiveIdle(candidate, now: now)
                pauseForGuard(
                    candidate,
                    reason: "Swap \(Fmt.memCompact(snapshot.memory.swapUsed)) over \(Int(settings.autoSwapGB)) GB · least recently used, idle \(Fmt.duration(idle))"
                )
                lastSwapPauseAt = now
                pausedAny = true
            }
        }

        if pausedAny { events = eventLog.events }
    }

    private func effectiveIdle(_ agent: AgentHealth, now: Date) -> TimeInterval {
        if (agent.token?.burnTokensPerMinute ?? 0) > 1 { return 0 }
        return agent.quietSeconds(now: now)
    }

    private func pauseForGuard(_ agent: AgentHealth, reason: String) {
        autoPaused.insert(agent.pid)
        let tree = affectedPIDs(for: .agent(agent))
        pausedPIDs.formUnion(tree)
        eventLog.record(
            title: "Auto-paused \(agent.agent)",
            detail: "\(agent.project ?? "no project") · \(reason)",
            symbol: "pause.circle",
            tint: "red"
        )
        Task {
            await sampler.pauseAgent(agent.pid)
            await sampler.pausePIDs(tree.filter { $0 != agent.pid })
        }
    }

    func refreshNow() {
        Task {
            let value = await sampler.sample()
            apply(value)
        }
    }

    // MARK: - Hold

    private func installGlobalHold() {
        globalHotKey = GlobalHotKey { [weak self] in
            self?.toggleHold()
        }
    }

    /// One system-wide key: hold the riskiest session, or resume the held one.
    func toggleHold() {
        if let paused = snapshot.agentHealth.first(where: { $0.status == .paused }) {
            showHold(HoldNotice(
                agent: paused.agent,
                project: paused.project,
                memory: paused.memory,
                risk: paused.score,
                held: false
            ))
            performStop(.agent(paused), mode: .resume)
            return
        }

        let ranked = snapshot.agentHealth
            .filter { !$0.protected }
            .sorted { $0.score > $1.score }
        guard let agent = ranked.first else {
            showHold(HoldNotice(
                agent: "No active agent",
                project: nil,
                memory: 0,
                risk: 0,
                held: false,
                empty: true
            ))
            return
        }

        showHold(HoldNotice(
            agent: agent.agent,
            project: agent.project,
            memory: agent.memory,
            risk: agent.score,
            held: true
        ))
        performStop(.agent(agent), mode: .pause)
    }

    private func showHold(_ notice: HoldNotice) {
        holdNotice = notice
        HoldHUDController.shared.show(notice)
        holdTask?.cancel()
        holdTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run { self?.holdNotice = nil }
        }
    }

    // MARK: - Receipt

    func shareReceipt(for agent: AgentHealth) {
        let receipt = SessionReceipt(
            agent: agent.agent,
            project: agent.project,
            memory: agent.memory,
            risk: agent.score,
            state: agent.status == .paused ? "HELD" : "CURRENT",
            processes: agent.processCount,
            children: agent.childCount,
            ports: agent.ports.map(\.port),
            wallSeconds: agent.wallSeconds,
            energyKWh: agent.energyWatts * agent.wallSeconds / 3_600_000,
            cpuPercent: agent.cpu,
            action: agent.status == .paused
                ? "Held with SIGSTOP · work preserved"
                : "Current session · \(Fmt.memCompact(agent.memory)) held",
            timestamp: Date(),
            model: agent.token?.model,
            tokens: agent.token?.tokens,
            costUSD: agent.token?.sessionCost
        )
        lastReceipt = receipt
        guard let url = ReceiptExporter.save(receipt) else {
            lastAction = "Could not render the receipt"
            return
        }
        lastAction = "Receipt saved to \(url.lastPathComponent) · copied to clipboard"
        eventLog.record(
            title: "Session receipt shared",
            detail: "\(agent.agent) · \(Fmt.memCompact(agent.memory))",
            symbol: "doc.on.doc",
            tint: "agents",
            severity: "info"
        )
        events = eventLog.events
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func shareTopReceipt() {
        guard let agent = snapshot.agentHealth.sorted(by: { $0.score > $1.score }).first else {
            lastAction = "No agent session to share"
            return
        }
        shareReceipt(for: agent)
    }

    // MARK: - Actions

    func open(_ tab: AppTab) {
        selectedTab = tab
        paletteOpen = false
        shortcutsOpen = false
    }

    func changeTheme(_ id: String) {
        themeID = id
    }

    func loadDeveloperData() {
        guard !loadingDeveloperData else { return }
        loadingDeveloperData = true
        Task {
            async let brew = sampler.homebrew()
            async let docker = sampler.dockerContainers()
            async let bluetooth = sampler.bluetoothDevices()
            let (b, d, bt) = await (brew, docker, bluetooth)
            await MainActor.run {
                self.brewPackages = b
                self.dockerContainers = d
                self.bluetoothDevices = bt
                self.loadingDeveloperData = false
            }
        }
    }

    func scanOpenFiles(on volume: String) {
        guard !scanningFiles else { return }
        scanningFiles = true
        openFilesVolume = volume
        Task {
            let files = await sampler.openFiles(on: volume)
            await MainActor.run {
                self.openFiles = files
                self.scanningFiles = false
            }
        }
    }

    func copySnapshotJSON() {
        let text = SnapshotExporter.json(snapshot)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func chargebackSummary(_ range: ChargebackRange) -> ChargebackSummary {
        ChargebackStore.summary(days: snapshot.chargebackDays, range: range, snapshot: snapshot)
    }

    func exportChargeback(_ range: ChargebackRange, format: ChargebackFormat) {
        guard let url = ChargebackExporter.save(snapshot: snapshot, range: range, format: format) else {
            lastAction = "Could not write the \(format.rawValue) export"
            return
        }
        let summary = chargebackSummary(range)
        lastAction = "\(format.rawValue) export saved · \(summary.lines.count) projects · \(Fmt.money(summary.totalCost))"
        eventLog.record(
            title: "Chargeback \(format.rawValue) exported",
            detail: "\(summary.range.rawValue) · \(summary.lines.count) projects · \(Fmt.money(summary.totalCost))",
            symbol: "doc.text",
            tint: "projects",
            severity: "info"
        )
        events = eventLog.events
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func copy(_ string: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
    }

    func quitApp(_ app: AppUsage) {
        guard let bundle = app.bundlePath else { return }
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier(for: bundle))
        for running in apps { running.terminate() }
    }

    func stopProcess(_ process: ProcessSample) {
        guard process.pid > 0 else { return }
        kill(process.pid, SIGTERM)
    }

    func stopPort(_ port: PortInfo) {
        guard port.pid > 0 else { return }
        kill(port.pid, SIGTERM)
    }

    private func bundleIdentifier(for path: String) -> String {
        Bundle(url: URL(fileURLWithPath: path))?.bundleIdentifier ?? ""
    }

    private func notifyIfNeeded(_ snapshot: MetricSnapshot) {
        guard let first = snapshot.alerts.first else { return }
        let key = first.title
        guard !notified.contains(key) else { return }
        notified.insert(key)
        if notified.count > 40 { notified.removeAll() }
        let content = UNMutableNotificationContent()
        content.title = first.title
        content.body = first.detail
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    /// A live process with no CPU or token output is the "silent suspend" gap.
    /// Warn once, then re-arm every 30 minutes; never pause from this path.
    private func checkQuietAgents(_ snapshot: MetricSnapshot) {
        guard settings.quietAlertEnabled else { return }
        let now = snapshot.timestamp
        let threshold = max(1, settings.quietAlertMinutes) * 60
        var live = Set<Int32>()

        for agent in snapshot.agentHealth {
            live.insert(agent.pid)
            let quiet = agent.quietSeconds(now: now)
            guard quiet >= threshold, agent.isQuiet(now: now, thresholdMinutes: settings.quietAlertMinutes) else { continue }
            if let last = quietNotified[agent.pid], now.timeIntervalSince(last) < 1800 { continue }
            quietNotified[agent.pid] = now

            let detail = "\(agent.project ?? "no project") · live process, no CPU or token output for \(Fmt.duration(quiet))"
            eventLog.record(
                title: "\(agent.agent) session is quiet",
                detail: detail,
                symbol: "moon.zzz",
                tint: "agents",
                severity: "info"
            )
            events = eventLog.events

            if settings.notificationsEnabled {
                let content = UNMutableNotificationContent()
                content.title = "\(agent.agent) has been quiet for \(Fmt.duration(quiet))"
                content.body = "\(agent.project ?? "No project") is still running. Hold it, stop it, or leave it alone."
                content.sound = .default
                let request = UNNotificationRequest(
                    identifier: "quiet-\(agent.pid)-\(Int(now.timeIntervalSince1970))",
                    content: content,
                    trigger: nil
                )
                UNUserNotificationCenter.current().add(request)
            }
        }

        quietNotified = quietNotified.filter { live.contains($0.key) }
    }

    /// Quota events are local estimates. Warn once on a wall approach, and
    /// separately when the short burn rate jumps 3x over the 15-minute average.
    private func checkQuotaGuard(_ snapshot: MetricSnapshot) {
        guard settings.quotaPacingEnabled else { return }
        let now = snapshot.timestamp
        let quota = snapshot.quota

        if let eta = quota.timeToWall, eta < 1800, now.timeIntervalSince(lastQuotaWallNotice) > 900 {
            lastQuotaWallNotice = now
            let window = quota.nearestWindow
            let detail = "\(quota.plan.rawValue) · \(window.map { "\(Fmt.compactCount($0.usedTokens)) of \(Fmt.compactCount($0.capTokens)) tokens" } ?? "local cap") · \(eta <= 0 ? "at wall" : "wall in \(Fmt.cacheCountdown(eta))")"
            eventLog.record(title: "Quota wall approaching", detail: detail, symbol: "gauge.with.needle", tint: "disk", severity: "warning")
            events = eventLog.events
            if settings.notificationsEnabled {
                let content = UNMutableNotificationContent()
                content.title = eta <= 0 ? "Quota wall reached" : "Quota wall in \(Fmt.cacheCountdown(eta))"
                content.body = detail + " · local estimate"
                content.sound = .default
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "quota-wall-\(Int(now.timeIntervalSince1970))", content: content, trigger: nil))
            }
        }

        if quota.anomaly, now.timeIntervalSince(lastQuotaAnomalyNotice) > 900 {
            lastQuotaAnomalyNotice = now
            let detail = "\(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average · \(quota.plan.rawValue)"
            eventLog.record(title: "Token burn spiked", detail: detail, symbol: "flame", tint: "red", severity: "warning")
            events = eventLog.events
            if settings.notificationsEnabled {
                let content = UNMutableNotificationContent()
                content.title = "Token burn spiked"
                content.body = detail + " · check retry loops and subagents"
                content.sound = .default
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "quota-spike-\(Int(now.timeIntervalSince1970))", content: content, trigger: nil))
            }
        }
    }

    /// Cache TTL is the one deadline where two minutes is enough time to act.
    /// Record an event and send one notification per turn; a new assistant
    /// message moves `lastTurn`, re-arming the guard for the next expiry.
    private func checkCacheGuard(_ snapshot: MetricSnapshot) {
        guard settings.cacheGuardEnabled else { return }
        let now = snapshot.timestamp
        let warnWindow = max(1, settings.cacheWarnMinutes) * 60
        var live = Set<String>()

        for cache in snapshot.cacheSessions {
            live.insert(cache.id)
            let remaining = cache.expiresAt.timeIntervalSince(now)
            if remaining > 0, remaining <= warnWindow {
                let marker = lastCacheNotice[cache.id]
                if marker == nil || marker! < cache.lastTurn {
                    lastCacheNotice[cache.id] = cache.lastTurn
                    cacheAlertsAvoided += 1
                    UserDefaults.standard.set(cacheAlertsAvoided, forKey: "cacheAlertsAvoided")
                    let minutes = max(1, Int((remaining / 60).rounded(.up)))
                    let detail = "\(cache.title) · \(Fmt.compactCount(cache.cachedPrefixTokens)) tokens cached · run /compact now"
                    eventLog.record(
                        title: "Cache expires in \(minutes)m",
                        detail: detail,
                        symbol: "timer",
                        tint: "disk",
                        severity: "warning"
                    )
                    events = eventLog.events
                    if settings.notificationsEnabled {
                        let content = UNMutableNotificationContent()
                        content.title = "Prompt cache expires in \(minutes)m"
                        content.body = "Session \(cache.title) · ~\(Fmt.compactCount(cache.cachedPrefixTokens)) tokens. Run /compact now — a cold rewrite is roughly 10x a cache read."
                        content.sound = .default
                        let request = UNNotificationRequest(
                            identifier: "cache-\(cache.id)-\(Int(cache.lastTurn.timeIntervalSince1970))",
                            content: content,
                            trigger: nil
                        )
                        UNUserNotificationCenter.current().add(request)
                    }
                }
            }

            if cache.invalidationSuspected {
                let lastNotice = invalidationNotices[cache.id]
                if lastNotice == nil || now.timeIntervalSince(lastNotice!) > 600 {
                    invalidationNotices[cache.id] = now
                    eventLog.record(
                        title: "Cache prefix is not being reused",
                        detail: "\(cache.title) · \(Int(cache.cacheReadRatio * 100))% cache reads across \(cache.recentTurns) turns",
                        symbol: "arrow.triangle.2.circlepath",
                        tint: "red",
                        severity: "warning"
                    )
                    events = eventLog.events
                }
            }
        }

        lastCacheNotice = lastCacheNotice.filter { live.contains($0.key) }
        invalidationNotices = invalidationNotices.filter { live.contains($0.key) }
    }
}

enum DeveloperSection: String, CaseIterable, Identifiable {
    case projects = "Projects", ports = "Ports", openFiles = "Open Files", homebrew = "Homebrew", docker = "Docker"
    var id: String { rawValue }
}
