import SwiftUI

/// The token ledger. Every number here comes from the CLIs' own local logs or
/// the local price table; nothing is guessed and nothing leaves the Mac.
struct TokensDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    private var totals: TokenTotals { model.snapshot.tokenTotals }
    private var sessions: [TokenSession] { model.snapshot.tokenSessions }

    var body: some View {
        DetailScaffold(
            tab: .tokens,
            subtitle: "\(totals.sessions) sessions · \(Fmt.compactCount(totals.tokens.total)) tokens · \(Fmt.money(totals.cost)) today · \(Int(totals.cacheHit * 100))% cache hit"
        ) {
            HStack(spacing: 8) {
                StatTile(label: "Tokens today", value: Fmt.compactCount(totals.tokens.total), tint: palette.agents)
                StatTile(label: "Agent spend", value: Fmt.money(totals.cost), tint: totals.cost > 0 ? palette.disk : nil)
                StatTile(label: "Sessions", value: "\(totals.sessions)")
                StatTile(label: "Turns", value: "\(totals.turns)")
                StatTile(label: "Cache hit", value: "\(Int(totals.cacheHit * 100))%", tint: totals.cacheHit > 0.5 ? palette.network : palette.disk)
                StatTile(label: "Burn", value: burnLabel, tint: burn > 0.01 ? palette.disk : nil)
                PillButton(title: "Pause all", tint: palette.red) { model.pauseAllAgents() }
                Spacer()
                Text("API-equivalent, from local logs. Loadhold never fetches a price or a plan limit.")
                    .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    .frame(maxWidth: 250, alignment: .trailing)
            }

            quotaCard

            sevenDayCard

            if sessions.isEmpty {
                DetailCard(title: "No token ledger yet", symbol: "creditcard", tint: palette.agents) {
                    VStack(spacing: 8) {
                        Image(systemName: "text.word.spacing")
                            .font(.system(size: 28)).foregroundStyle(palette.agents.opacity(0.7))
                        Text("Run Claude Code, Codex, OpenCode or Cursor once. Loadhold reads their local JSONL logs and builds a session ledger here.")
                            .font(.system(size: 10.5)).foregroundStyle(.secondary)
                        Text("No account, no OAuth, no network. If a CLI changes its log format, the row is skipped rather than guessed.")
                            .font(.system(size: 9)).foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 140)
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    DetailCard(title: "Spend by agent", symbol: "person.2", tint: palette.agents, trailing: Fmt.money(totals.cost)) {
                        VStack(spacing: 9) {
                            ForEach(agentRows, id: \.name) { row in
                                agentRow(row)
                            }
                            if agentRows.isEmpty {
                                Text("No agent rows priced yet.").font(.system(size: 9.5)).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    DetailCard(title: "Token classes", symbol: "square.stack.3d.up", tint: palette.memory, trailing: "\(Fmt.compactCount(totals.tokens.total)) total") {
                        VStack(spacing: 9) {
                            classRow("Input", value: totals.tokens.input, tint: palette.cpu)
                            classRow("Output", value: totals.tokens.output, tint: palette.memory)
                            classRow("Cache read", value: totals.tokens.cacheRead, tint: palette.network)
                            classRow("Cache write", value: totals.tokens.cacheWrite, tint: palette.disk)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                DetailCard(title: "Sessions today", symbol: "list.bullet.rectangle", tint: palette.agents, trailing: "\(sessions.count)") {
                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            Text("SESSION").frame(width: 190, alignment: .leading)
                            Text("MODEL").frame(width: 130, alignment: .leading)
                            Text("TOKENS").frame(width: 72, alignment: .trailing)
                            Text("COST").frame(width: 64, alignment: .trailing)
                            Text("BURN").frame(width: 86, alignment: .trailing)
                            Text("CACHE").frame(width: 50, alignment: .trailing)
                            Spacer(minLength: 0)
                        }
                        .font(.system(size: 7.5, weight: .semibold)).tracking(0.4).foregroundStyle(.tertiary)
                        .padding(.bottom, 5)

                        ForEach(Array(sessions.prefix(12))) { session in
                            sessionRow(session)
                            Divider().opacity(0.18)
                        }
                    }
                }

                DetailCard(title: "Signals", symbol: "lightbulb", tint: palette.disk, trailing: signals.isEmpty ? "clean" : "\(signals.count)") {
                    if signals.isEmpty {
                        Text("No waste signal above the threshold. Cache reuse is healthy and no session is close to its budget.")
                            .font(.system(size: 9.5)).foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(signals) { signal in
                                HStack(alignment: .top, spacing: 7) {
                                    Image(systemName: signal.symbol)
                                        .font(.system(size: 9))
                                        .foregroundStyle(signal.severity == .high ? palette.red : palette.disk)
                                        .frame(width: 14)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(signal.title).font(.system(size: 9.5, weight: .semibold))
                                        Text(signal.detail).font(.system(size: 8.5)).foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                }

                DetailCard(title: "Prompt-cache expiry", symbol: "timer", tint: palette.disk, trailing: model.snapshot.cacheSessions.isEmpty ? "no Claude logs" : "\(model.snapshot.cacheSessions.count) sessions") {
                    if model.snapshot.cacheSessions.isEmpty {
                        Text("No Claude usage rows with cache classes found today. The countdown appears as soon as a session writes one.")
                            .font(.system(size: 9.5)).foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(model.snapshot.cacheSessions.prefix(8))) { session in
                                HStack(spacing: 8) {
                                    Image(systemName: session.secondsRemaining <= 0 ? "timer" : "timer.circle")
                                        .font(.system(size: 10))
                                        .foregroundStyle(session.secondsRemaining <= 120 ? palette.red : palette.network)
                                        .frame(width: 16)
                                    VStack(alignment: .leading, spacing: 1) {
                                        HStack(spacing: 5) {
                                            Text(session.title).font(.system(size: 9.5, weight: .medium)).lineLimit(1)
                                            if session.invalidationSuspected {
                                                Text("CACHE MISS").font(.system(size: 6.5, weight: .bold)).foregroundStyle(palette.red)
                                            }
                                        }
                                        Text("\(session.model) · \(session.ttlSource.rawValue) · \(Int(session.cacheReadRatio * 100))% cache read")
                                            .font(.system(size: 8)).foregroundStyle(.tertiary).lineLimit(1)
                                    }
                                    Spacer()
                                    Text(Fmt.compactCount(session.cachedPrefixTokens)).font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary)
                                    Text(Fmt.cacheCountdown(session.secondsRemaining))
                                        .font(.system(size: 9.5, weight: .semibold)).monospacedDigit()
                                        .foregroundStyle(session.secondsRemaining <= 120 ? palette.red : palette.disk)
                                        .frame(width: 58, alignment: .trailing)
                                    PillButton(title: "Copy /compact", tint: palette.accent) { model.copy("/compact") }
                                }
                                .padding(.vertical, 4)
                                Divider().opacity(0.2)
                            }
                        }
                    }
                }

                HStack(alignment: .top, spacing: 12) {
                    DetailCard(title: "Live budgets", symbol: "gauge.with.needle", tint: palette.disk) {
                        VStack(alignment: .leading, spacing: 8) {
                            budgetLine("Per session", value: AppSettings.shared.agentSessionDollarLimit)
                            budgetLine("Per day, all agents", value: AppSettings.shared.agentDailyDollarLimit)
                            if let hours = hoursToDailyBudget {
                                Text("At \(Fmt.money(burn))/hour, the daily budget is \(Fmt.duration(hours * 3600)) away.")
                                    .font(.system(size: 9)).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if let projected = projectedDailyCost {
                                Text("Projected today at current burn: \(Fmt.money(projected))\(dailyBudget > 0 ? " of \(Fmt.money(dailyBudget))" : "").")
                                    .font(.system(size: 9)).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            HStack {
                                Text("On breach").font(.system(size: 9.5)).foregroundStyle(.secondary)
                                Spacer()
                                Text((AppSettings.shared.autoPauseOnBudget || AppSettings.shared.autoPauseRunaway) ? "Pause (reversible)" : "Warn only")
                                    .font(.system(size: 9.5, weight: .semibold))
                            }
                            Text("Pause uses SIGSTOP on the whole session tree. Resume is instant; nothing is killed.")
                                .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    DetailCard(title: "Ledger sources", symbol: "externaldrive", tint: palette.ink2) {
                        VStack(alignment: .leading, spacing: 6) {
                            source("Claude Code", path: "~/.claude/projects/*.jsonl")
                            source("Codex", path: "~/.codex/sessions/**/*.jsonl")
                            source("Prices", path: "~/Library/Application Support/Loadhold/prices.json")
                            Text("Sessions are attributed to a live process by working directory, agent and time. Ambiguous rows stay unattributed rather than guessing.")
                                .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var sevenDayCard: some View {
        let days = model.snapshot.tokenDays
        let peak = max(1, days.map(\.tokens).max() ?? 1)
        let total = days.reduce(0) { $0 + $1.tokens }
        return DetailCard(
            title: "Last 7 days",
            symbol: "chart.bar.xaxis",
            tint: palette.agents,
            trailing: "\(Fmt.compactCount(total)) tokens · \(Fmt.money(days.reduce(0) { $0 + $1.cost }))"
        ) {
            if days.isEmpty || total == 0 {
                Text("Per-turn points build up as agents run. They are stored locally for 35 days; this chart fills in from the CLI timestamps.")
                    .font(.system(size: 9)).foregroundStyle(.secondary)
            } else {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(days) { day in
                        VStack(spacing: 4) {
                            Text(day.tokens == 0 ? "—" : Fmt.compactCount(day.tokens))
                                .font(.system(size: 7.5)).monospacedDigit().foregroundStyle(.tertiary)
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(day.tokens == 0 ? palette.line.opacity(0.5) : palette.agents.opacity(0.75))
                                .frame(width: 30, height: max(3, 54 * CGFloat(day.tokens) / CGFloat(peak)))
                            Text(day.day.formatted(.dateTime.weekday(.narrow)))
                                .font(.system(size: 8, weight: .medium)).foregroundStyle(.secondary)
                            Text("\(day.sessions)")
                                .font(.system(size: 7)).monospacedDigit().foregroundStyle(.tertiary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Points are the CLI's own timestamps.")
                        Text("Days with no points show —, never zero.")
                        Text("Session count under each bar.")
                    }
                    .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 220, alignment: .trailing)
                }
                .frame(maxWidth: .infinity, minHeight: 96, alignment: .bottomLeading)
            }
        }
    }

    private var quotaCard: some View {
        let quota = model.snapshot.quota
        let wallText = quota.timeToWall.map { $0 <= 0 ? "at wall" : Fmt.cacheCountdown($0) }
            ?? (quota.isConfigured ? "stable" : "set caps")
        return DetailCard(
            title: "Quota pacer",
            symbol: "gauge.with.needle",
            tint: quota.anomaly ? palette.red : palette.disk,
            trailing: quota.plan.rawValue
        ) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 16) {
                    quotaWindowRow("5-hour window", window: quota.fiveHour, tint: palette.cpu)
                    quotaWindowRow("Weekly window", window: quota.weekly, tint: palette.memory)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TIME TO WALL").font(.system(size: 7.5, weight: .bold)).tracking(0.6).foregroundStyle(.tertiary)
                        Text(wallText)
                            .font(.system(size: 21, weight: .bold, design: .rounded)).monospacedDigit()
                            .foregroundStyle(quota.timeToWall == nil ? palette.ink2 : (quota.timeToWall! < 1800 ? palette.red : palette.disk))
                        Text("local estimate").font(.system(size: 8)).foregroundStyle(.tertiary)
                    }
                    .frame(width: 110, alignment: .leading)
                }

                if quota.anomaly {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 9)).foregroundStyle(palette.red)
                        Text("Burn rate is \(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average. Check for a retry loop or a runaway subagent.")
                            .font(.system(size: 8.5)).foregroundStyle(palette.red)
                    }
                }

                HStack(spacing: 8) {
                    Text(quota.plan.note).font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    Spacer()
                    Text("samples cover \(Fmt.duration(quota.sampleCoverage))")
                        .font(.system(size: 8)).foregroundStyle(.tertiary).monospacedDigit()
                    PillButton(title: "Set caps", tint: palette.disk) { model.settingsOpen = true }
                }
            }
        }
    }

    private func quotaWindowRow(_ title: String, window: QuotaWindow, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(title).font(.system(size: 9.5, weight: .semibold))
                Spacer()
                if window.isConfigured {
                    Text("\(Fmt.compactCount(window.usedTokens)) / \(Fmt.compactCount(window.capTokens))")
                        .font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.secondary)
                } else {
                    Text("cap not set").font(.system(size: 8.5)).foregroundStyle(.tertiary)
                }
            }
            Meter(fraction: window.fraction, tint: window.isAtWall ? palette.red : tint, height: 5)
            HStack(spacing: 6) {
                Text("\(Fmt.tokensPerMinute(window.burnTokensPerMinute))")
                    .font(.system(size: 8)).monospacedDigit().foregroundStyle(.secondary)
                Spacer()
                if let eta = window.timeToWall {
                    Text(eta == 0 ? "at wall" : "wall in \(Fmt.cacheCountdown(eta))")
                        .font(.system(size: 8, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(eta == 0 || eta < 1800 ? palette.red : palette.disk)
                } else if window.isConfigured {
                    Text("stable").font(.system(size: 8)).foregroundStyle(.tertiary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private struct Signal: Identifiable {
        enum Severity { case notice, high }
        var id: String { title }
        var title: String
        var detail: String
        var symbol: String
        var severity: Severity
    }

    private var signals: [Signal] {
        var out: [Signal] = []
        let total = totals.tokens

        if total.total > 100_000, totals.cacheHit < 0.5 {
            out.append(Signal(
                title: "Low cache reuse",
                detail: "\(Int(totals.cacheHit * 100))% of context is reused from cache. Keep the prompt prefix stable and avoid editing CLAUDE.md mid-session.",
                symbol: "arrow.triangle.2.circlepath",
                severity: .high
            ))
        }

        if let soon = model.snapshot.cacheSessions
            .filter({ $0.secondsRemaining > 0 && $0.secondsRemaining <= 120 })
            .min(by: { $0.secondsRemaining < $1.secondsRemaining }) {
            out.append(Signal(
                title: "Cache expires in \(Fmt.cacheCountdown(soon.secondsRemaining))",
                detail: "\(soon.title) · \(Fmt.compactCount(soon.cachedPrefixTokens)) tokens cached. Run /compact now to avoid a cold rewrite.",
                symbol: "timer",
                severity: .high
            ))
        }

        if let invalidation = model.snapshot.cacheSessions.first(where: { $0.invalidationSuspected }) {
            out.append(Signal(
                title: "Prompt prefix is invalidating",
                detail: "\(invalidation.title) only reused \(Int(invalidation.cacheReadRatio * 100))% of context across \(invalidation.recentTurns) turns while writing \(Fmt.compactCount(invalidation.usage.cacheWrite)) tokens to cache.",
                symbol: "exclamationmark.arrow.triangle.2.circlepath",
                severity: .high
            ))
        }

        let quota = model.snapshot.quota
        if let eta = quota.timeToWall, eta < 1800 {
            out.append(Signal(
                title: "Quota wall in \(Fmt.cacheCountdown(eta))",
                detail: "\(quota.plan.rawValue) · \(quota.nearestWindow.map { "\(Fmt.compactCount($0.usedTokens)) of \(Fmt.compactCount($0.capTokens)) tokens" } ?? "local cap"). Ease off or switch to a cheaper model.",
                symbol: "gauge.with.needle",
                severity: .high
            ))
        }
        if quota.anomaly {
            out.append(Signal(
                title: "Token burn spiked",
                detail: "Current burn is \(String(format: "%.1f", quota.anomalyRatio))x the 15-minute average. Retry loops and subagent storms look like this.",
                symbol: "flame",
                severity: .high
            ))
        }

        if total.cacheWrite > 100_000, total.cacheWrite > total.cacheRead / 2 {
            out.append(Signal(
                title: "Cache churn",
                detail: "\(Fmt.compactCount(total.cacheWrite)) tokens were written to cache against \(Fmt.compactCount(total.cacheRead)) read. Context is being rebuilt often.",
                symbol: "arrow.clockwise.circle",
                severity: .notice
            ))
        }

        let opus = sessions.flatMap(\.models)
            .filter { $0.name.lowercased().contains("opus") }
            .map(\.tokens.total)
            .reduce(0, +)
        if total.total > 100_000, Double(opus) / Double(total.total) > 0.7 {
            out.append(Signal(
                title: "Most tokens on the expensive model",
                detail: "\(Int(Double(opus) / Double(total.total) * 100))% of tokens ran on Opus. Route review and search subagents to a smaller model.",
                symbol: "dollarsign.arrow.circlepath",
                severity: .notice
            ))
        }

        if burn > 5 {
            out.append(Signal(
                title: "High live burn",
                detail: "\(Fmt.money(burn))/hour across live sessions. The daily budget is \(Fmt.money(AppSettings.shared.agentDailyDollarLimit)).",
                symbol: "flame",
                severity: .high
            ))
        }

        let nearBudget = model.snapshot.agentHealth.compactMap(\.token).filter { $0.warn || $0.breach }
        if !nearBudget.isEmpty {
            out.append(Signal(
                title: "\(nearBudget.count) session\(nearBudget.count == 1 ? "" : "s") near budget",
                detail: "Pause at 100% is \(AppSettings.shared.autoPauseOnBudget ? "on" : "off"). Pause is reversible and keeps the session tree intact.",
                symbol: "gauge.with.needle",
                severity: .high
            ))
        }

        return Array(out.prefix(4))
    }

    private var burn: Double {
        sessions.map(\.burnUSDPerHour).reduce(0, +)
    }

    private var dailyBudget: Double {
        max(0, AppSettings.shared.agentDailyDollarLimit)
    }

    private var hoursToDailyBudget: Double? {
        let remaining = dailyBudget - totals.cost
        guard dailyBudget > 0, remaining > 0, burn > 0.01 else { return nil }
        return remaining / burn
    }

    private var projectedDailyCost: Double? {
        guard dailyBudget > 0, burn > 0.01 else { return nil }
        let end = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86_400)
        let hoursLeft = max(0, end.timeIntervalSinceNow / 3600)
        return totals.cost + burn * hoursLeft
    }

    private var burnLabel: String {
        burn > 0.01 ? "\(Fmt.money(burn))/h" : "idle"
    }

    private struct AgentRow {
        var name: String
        var key: String
        var tokens: TokenCounts
        var cost: Double
        var sessions: Int
    }

    private var agentRows: [AgentRow] {
        totals.byAgent.map { key, tokens in
            AgentRow(
                name: display(key),
                key: key,
                tokens: tokens,
                cost: totals.costByAgent[key] ?? 0,
                sessions: sessions.filter { $0.agent == key }.count
            )
        }
        .sorted { $0.cost == $1.cost ? $0.tokens.total > $1.tokens.total : $0.cost > $1.cost }
    }

    private func agentRow(_ row: AgentRow) -> some View {
        let fraction = totals.cost > 0 ? row.cost / totals.cost : 0
        return VStack(spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(color(row.key)).frame(width: 6, height: 6)
                Text(row.name).font(.system(size: 10, weight: .semibold))
                Text("\(row.sessions) session\(row.sessions == 1 ? "" : "s")")
                    .font(.system(size: 8)).foregroundStyle(.tertiary)
                Spacer()
                Text("\(Fmt.compactCount(row.tokens.total)) tok").font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.secondary)
                Text(Fmt.money(row.cost)).font(.system(size: 10, weight: .semibold)).monospacedDigit()
                    .frame(width: 58, alignment: .trailing)
            }
            Meter(fraction: fraction, tint: color(row.key), height: 3)
        }
    }

    private func classRow(_ label: String, value: Int, tint: Color) -> some View {
        let fraction = totals.tokens.total > 0 ? Double(value) / Double(totals.tokens.total) : 0
        return VStack(spacing: 4) {
            HStack {
                Text(label).font(.system(size: 9.5)).foregroundStyle(.secondary)
                Spacer()
                Text(Fmt.compactCount(value)).font(.system(size: 9.5, weight: .semibold)).monospacedDigit()
                Text("\(Int(fraction * 100))%").font(.system(size: 8)).monospacedDigit().foregroundStyle(.tertiary)
                    .frame(width: 30, alignment: .trailing)
            }
            Meter(fraction: fraction, tint: tint, height: 3)
        }
    }

    private func sessionRow(_ session: TokenSession) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Circle().fill(color(session.agent)).frame(width: 5, height: 5)
                VStack(alignment: .leading, spacing: 1) {
                    Text(session.title).font(.system(size: 10, weight: .medium)).lineLimit(1)
                    Text("\(display(session.agent)) · \(session.branch ?? "no branch")")
                        .font(.system(size: 7.5)).foregroundStyle(.tertiary).lineLimit(1)
                }
            }
            .frame(width: 190, alignment: .leading)

            Text(session.modelLabel)
                .font(.system(size: 8.5)).foregroundStyle(.secondary).lineLimit(1)
                .frame(width: 130, alignment: .leading)

            Text(Fmt.compactCount(session.tokens.total))
                .font(.system(size: 9, weight: .medium)).monospacedDigit()
                .frame(width: 72, alignment: .trailing)

            Text(Fmt.money(session.dailyCost))
                .font(.system(size: 10, weight: .semibold)).monospacedDigit()
                .frame(width: 64, alignment: .trailing)

            Text(session.burnUSDPerHour > 0.01 ? "\(Fmt.money(session.burnUSDPerHour))/h" : "idle")
                .font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 86, alignment: .trailing)

            Text("\(Int(session.tokens.cacheHit * 100))%")
                .font(.system(size: 8.5)).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 50, alignment: .trailing)

            if let live = model.snapshot.agentHealth.first(where: { $0.token?.sessionID == session.id }) {
                HStack(spacing: 4) {
                    if live.status == .paused {
                        PillButton(title: "Resume", tint: palette.network) { model.performStop(.agent(live), mode: .resume) }
                    } else {
                        PillButton(title: "Pause", tint: palette.disk) { model.performStop(.agent(live), mode: .pause) }
                    }
                    PillButton(title: "Stop…", tint: palette.red) { model.previewStop(.agent(live)) }
                }
            } else {
                Text("log only")
                    .font(.system(size: 8)).foregroundStyle(.tertiary)
                    .frame(width: 110, alignment: .trailing)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 5)
    }

    private func budgetLine(_ label: String, value: Double) -> some View {
        HStack {
            Text(label).font(.system(size: 9.5)).foregroundStyle(.secondary)
            Spacer()
            Text(value > 0 ? Fmt.money(value) : "Off")
                .font(.system(size: 9.5, weight: .semibold)).monospacedDigit()
        }
    }

    private func source(_ label: String, path: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label).font(.system(size: 9, weight: .medium)).frame(width: 74, alignment: .leading)
            Text(path).font(.system(size: 8, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
        }
    }

    private func display(_ key: String) -> String {
        switch key {
        case "claude": "Claude"
        case "codex": "Codex"
        case "cursor": "Cursor"
        case "gemini": "Gemini"
        case "opencode": "OpenCode"
        default: key.capitalized
        }
    }

    private func color(_ key: String) -> Color {
        switch key {
        case "claude": palette.agents
        case "codex": palette.network
        case "cursor": palette.disk
        case "gemini": palette.battery
        case "opencode": palette.memory
        default: palette.ink2
        }
    }
}
