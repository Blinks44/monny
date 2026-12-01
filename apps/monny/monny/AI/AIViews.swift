import SwiftUI

// Pieces shared by the popover AI tab and the window's AI usage page (Sketch DES-003 frames).

extension AITool {
    /// The service's name on cards and in notifications; not translated.
    var name: String {
        switch self {
        case .claude: "Claude"
        case .codex: "Codex"
        case .cursor: "Cursor"
        case .grok: "Grok"
        case .jetBrains: "JetBrains AI"
        case .copilot: "Copilot"
        case .cline: "ClinePass"
        case .codebuff: "Codebuff"
        case .amp: "Amp"
        case .augment: "Augment"
        case .nous: "Nous Portal"
        case .kimi: "Kimi Code"
        case .openCodeGo: "OpenCode Go"
        case .kilo: "Kilo"
        case .kiro: "Kiro"
        case .alibabaToken: "Alibaba Token Plan"
        case .alibabaCoding: "Alibaba Coding Plan"
        case .windsurf: "Windsurf"
        case .codeRabbit: "CodeRabbit"
        case .gemini: "Gemini CLI"
        case .huggingFace: "Hugging Face"
        case .antigravity: "Antigravity"
        }
    }

    /// The tool Monny reads the sign-in of.
    var appName: String {
        switch self {
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .cursor: "Cursor"
        case .grok: "Grok CLI"
        case .jetBrains: "JetBrains AI"
        case .copilot: "GitHub Copilot"
        case .cline: "Cline"
        case .codebuff: "Codebuff"
        case .amp: "Amp"
        case .augment: "Auggie"
        case .nous: "Hermes Agent"
        case .kimi: "Kimi Code CLI"
        case .openCodeGo: "OpenCode"
        case .kilo: "Kilo CLI"
        case .kiro: "Kiro CLI"
        case .alibabaToken: "Bailian CLI"
        case .alibabaCoding: "Bailian CLI"
        case .windsurf: "Windsurf"
        case .codeRabbit: "CodeRabbit CLI"
        case .gemini: "Gemini CLI"
        case .huggingFace: "Hugging Face CLI"
        case .antigravity: "Antigravity CLI"
        }
    }

    var color: Color {
        switch self {
        case .claude: Theme.aiClaude
        case .codex: Theme.aiCodex
        case .cursor: Theme.aiCursor
        case .grok: Theme.aiGrok
        case .jetBrains: Theme.aiJetBrains
        case .amp: Theme.aiAmp
        case .antigravity: Theme.aiAntigravity
        case .copilot: Theme.aiCopilot
        case .cline: Theme.aiCline
        case .codebuff: Theme.aiCodebuff
        case .augment: Theme.aiAugment
        case .nous: Theme.aiNous
        case .kimi: Theme.aiKimi
        case .openCodeGo: Theme.aiOpenCode
        case .kilo: Theme.aiKilo
        case .kiro: Theme.aiKiro
        case .alibabaToken: Theme.aiAlibabaToken
        case .alibabaCoding: Theme.aiAlibabaCoding
        case .windsurf: Theme.aiWindsurf
        case .codeRabbit: Theme.aiCodeRabbit
        case .gemini: Theme.aiGemini
        case .huggingFace: Theme.aiHuggingFace
        }
    }

    /// The tile behind the service's mark, in the brand's own colors (user choice 2026-10-22).
    var iconColor: Color {
        switch self {
        case .claude: Theme.aiClaude
        case .cursor, .jetBrains, .copilot, .codebuff, .kilo: Theme.aiIconBlack
        default: Theme.aiIconWhite
        }
    }

    /// The service's mark in the asset catalog (sources in research/ai-usage-limits.md).
    var logo: ImageResource {
        switch self {
        case .claude: .aiClaude
        case .codex: .aiCodex
        case .cursor: .aiCursor
        case .grok: .aiGrok
        case .jetBrains: .aiJetBrains
        case .copilot: .aiCopilot
        case .cline: .aiCline
        case .codebuff: .aiCodebuff
        case .amp: .aiAmp
        case .augment: .aiAugment
        case .nous: .aiNous
        case .antigravity: .aiAntigravity
        case .kimi: .aiKimi
        case .openCodeGo: .aiOpenCode
        case .kilo: .aiKilo
        case .kiro: .aiKiro
        case .alibabaToken, .alibabaCoding: .aiAlibabaCloud
        case .windsurf: .aiWindsurf
        case .codeRabbit: .aiCodeRabbit
        case .gemini: .aiGemini
        case .huggingFace: .aiHuggingFace
        }
    }

    /// The window drawn in the quota history: the longest one each tool has.
    var historyMetric: HistoryMetric {
        switch self {
        case .claude: .claudeWeekly
        case .codex: .codexWeekly
        case .cursor: .cursorMonthly
        case .grok: .grokCredits
        case .jetBrains: .jetBrainsMonthly
        case .copilot: .copilotPremium
        case .cline: .clineMonthly
        case .codebuff: .codebuffWeekly
        case .amp: .ampMonthly
        case .augment: .augmentMonthly
        case .nous: .nousMonthly
        case .kimi: .kimiMonthly
        case .openCodeGo: .openCodeMonthly
        case .kilo: .kiloMonthly
        case .kiro: .kiroMonthly
        case .alibabaToken: .alibabaTokenMonthly
        case .alibabaCoding: .alibabaCodingMonthly
        case .windsurf: .windsurfWeekly
        case .codeRabbit: .codeRabbitUsage
        case .gemini: .geminiPro
        case .huggingFace: .huggingFaceGPU
        case .antigravity: .antigravityWeekly
        }
    }

    /// What to do when the sign-in is missing or rejected.
    var signInHint: LocalizedStringKey {
        switch self {
        case .claude: "Sign in to Claude Code with your Claude account to see its limits here."
        case .codex: "Sign in to Codex with your ChatGPT account to see its limits here."
        case .cursor: "Sign in to Cursor to see its included usage here."
        case .grok: "Sign in to the Grok CLI with your SuperGrok account to see its limits here."
        case .jetBrains: "Open a JetBrains IDE and use AI Assistant to make its quota available here."
        case .amp: "Sign in to the Amp CLI to see your allowances and individual balance here."
        case .augment: "Sign in with auggie login to see your monthly credits here."
        case .openCodeGo: "Sign in to OpenCode Go in OpenCode to see your subscription limits here."
        case .kilo: "Sign in with kilo auth login to see your Kilo Pass allowance and balance here."
        case .kiro: "Sign in to the Kiro CLI to see your monthly credits here. Unsupported regions and bonus quotas stay unavailable."
        case .alibabaToken: "Sign in to the Bailian CLI console to see Token Plan limits. Monny uses the CLI’s saved region and profile."
        case .alibabaCoding: "Sign in to the Bailian CLI console to see Coding Plan limits. Monny uses the CLI’s saved region and profile."
        case .windsurf: "Open Windsurf to update its cached quota. The age of this local reading is unknown."
        case .codeRabbit: "Sign in to the CodeRabbit CLI to see your review count. A remaining quota is not reported by this source."
        case .gemini:
            "Sign in to Gemini CLI with a supported work account. Personal Gemini subscriptions are not supported. Open the CLI again if the session expires."
        case .huggingFace: "Sign in with hf auth login to see your ZeroGPU quota. Your saved token needs permission to read billing usage."
        case .antigravity:
            "Sign in to Antigravity CLI with your Google AI account. Open Antigravity CLI again if your sign-in expires."
        case .kimi: "Sign in to the Kimi Code CLI to see your limits here. Open Kimi again if your sign-in expires."
        case .nous: "Sign in to Nous Portal in Hermes Agent to see your monthly allowance and balances here."
        case .cline: "Sign in with cline auth to see your ClinePass subscription limits here."
        case .codebuff: "Sign in with codebuff login to see your weekly limits and credit balance here."
        case .copilot:
            "Sign in to GitHub CLI with gh auth login to see Copilot limits here. Monny needs a CLI version that supports --no-refresh."
        }
    }
}

extension AIQuotaWindow.Kind {
    /// "5-hour window" and "Weekly" in the popover.
    var title: LocalizedStringKey {
        switch self {
        case .session: "5-hour window"
        case .daily: "Daily"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }

    /// "5 hours" and "Weekly" in the window's tiles and reset list.
    var shortTitle: LocalizedStringKey {
        switch self {
        case .session: "5 hours"
        case .daily: "Daily"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }
}

extension AIQuotaWindow {
    /// "Claude", or "Claude Opus" for a model's own limit, in notification titles.
    func serviceName(_ tool: AITool) -> String {
        if let label { return "\(tool.name) · \(String(localized: label.title))" }
        if let ampQuota { return "\(tool.name) · \(String(localized: ampQuota.label))" }
        if let copilotQuota { return "\(tool.name) · \(copilotQuota.name)" }
        return model.map { "\(tool.name) \($0)" } ?? tool.name
    }

    /// "5-hour window", or "Opus only · weekly" for a model's own limit.
    var title: Text {
        quotaLabel ?? ampQuota.map { Text($0.label) } ?? copilotQuota.map { Text("\(Text($0.label)) · monthly") }
            ?? model.map { modelTitle($0) }
            ?? Text(kind.title)
    }

    /// "5 hours" in the window's tiles and reset list.
    var shortTitle: Text {
        quotaLabel ?? ampQuota.map { Text($0.label) } ?? copilotQuota.map { Text($0.label) } ?? model.map {
            modelTitle($0)
        } ?? Text(kind.shortTitle)
    }

    private var quotaLabel: Text? {
        guard let label else { return nil }
        switch label {
        case .antigravityGemini, .antigravityClaudeGPT, .antigravityArgon:
            return Text("\(Text(label.title)) · \(Text(kind.shortTitle))")
        default:
            return Text(label.title)
        }
    }

    private func modelTitle(_ model: String) -> Text {
        switch kind {
        case .session: Text("\(model) only · 5 hours")
        case .daily: Text("\(model) only · daily")
        case .weekly: Text("\(model) only · weekly")
        case .monthly: Text("\(model) only · monthly")
        }
    }
}

extension AIUsage {
    /// "Pro" from the service's "pro"; plan names are not translated.
    var planText: Text? {
        guard let plan, !plan.isEmpty else { return nil }
        // "pro" → "Pro", "free_workspace" → "Free Workspace"; names already cased, such as
        // "SuperGrok", stay as they are.
        let name = plan.split(separator: "_").map { $0.contains(where: \.isUppercase) ? String($0) : $0.capitalized }.joined(separator: " ")
        return Text(verbatim: name)
    }

    /// "1 min ago", or "Just now" within the first minute.
    func ageText(at now: Date = .now) -> Text {
        if sourceDateUnknown == true { return Text("Cached · age unknown") }
        if now.timeIntervalSince(date) < 60 { return Text("Just now") }
        return Text(date.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated)))
    }
}

extension Date {
    /// "13:02" within a day, "Mon 09:00" within a week, "Nov 3" further out.
    var resetClockText: String {
        let seconds = timeIntervalSinceNow
        if seconds < 86_400 { return formatted(.dateTime.hour().minute()) }
        if seconds < 6 * 86_400 { return formatted(.dateTime.weekday(.abbreviated).hour().minute()) }
        return formatted(.dateTime.month(.abbreviated).day())
    }

    /// "in 2 hours", for notifications.
    var resetText: String { formatted(.relative(presentation: .named, unitsStyle: .wide)) }
}

extension AIQuotaWindow {
    /// "Resets in 2 hr 38 min" within a day, "Resets Mon 09:00" further out.
    func resetLine(at now: Date = .now) -> Text? {
        guard let resetsAt else { return nil }
        let seconds = resetsAt.timeIntervalSince(now)
        if isExhausted {
            return seconds < 86_400
                ? Text(
                    "Available again in \(Duration.seconds(max(seconds, 60)).estimateText) · \(resetsAt.formatted(.dateTime.hour().minute()))"
                )
                : Text("Available again \(resetsAt.resetClockText)")
        }
        return seconds < 86_400
            ? Text("Resets in \(Duration.seconds(max(seconds, 60)).estimateText)")
            : Text("Resets \(resetsAt.resetClockText)")
    }
}

/// The service's mark on its tile. A hairline keeps the white tiles apart from a white card.
struct AIToolIcon: View {
    let tool: AITool
    var size: CGFloat = 30

    private var markScale: CGFloat {
        switch tool {
        case .jetBrains: 0.9
        case .kimi, .kiro, .windsurf: 0.8
        default: 0.6
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
        Image(tool.logo)
            .resizable()
            .scaledToFit()
            .frame(width: size * markScale, height: size * markScale)
            .frame(width: size, height: size)
            .background(tool.iconColor, in: shape)
            .overlay { shape.strokeBorder(Theme.aiIconStroke) }
            .accessibilityHidden(true)
    }
}

/// A 6 pt bar of the quota left with a pace mark at the share of time left in the period.
/// Used up, the track turns red; a stale reading is drawn in gray.
struct QuotaBar: View {
    let window: AIQuotaWindow
    let color: Color
    var isStale = false

    var body: some View {
        let timeLeft = window.timeLeft()
        GeometryReader { proxy in
            Capsule().fill(window.isExhausted ? Theme.statusDangerBg : Theme.fillTrack)
                .overlay(alignment: .leading) {
                    Capsule().fill(isStale ? Theme.textTertiary : color).frame(width: proxy.size.width * window.left)
                }
                .overlay(alignment: .leading) {
                    if let timeLeft, !window.isExhausted, !isStale {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.aiPaceMark)
                            .stroke(Theme.aiPaceMarkStroke, lineWidth: 1)
                            .frame(width: 2, height: 14)
                            .offset(x: min(max(proxy.size.width * timeLeft - 1, 0), proxy.size.width - 2))
                    }
                }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

/// One limit: name and chip, quota left, bar and reset line (popover cards and window tiles).
struct QuotaRow: View {
    let window: AIQuotaWindow
    let tool: AITool
    var isStale = false
    /// The window tiles put the reset time into the label line and drop the line below.
    var isCompact = false

    private var chipBelowBar: Bool { tool == .copilot || tool == .amp || tool == .antigravity }
    private var resetBelowBar: Bool { !isCompact || tool == .antigravity }

    var body: some View {
        let hasReset = window.hasReset()
        VStack(alignment: .leading, spacing: isCompact ? 5 : 6) {
            HStack(spacing: Theme.spaceM) {
                label
                // The window tiles show the state by the value's color alone, as drawn.
                if !chipBelowBar, !isStale, !isCompact, !hasReset { stateChip }
                Spacer(minLength: Theme.spaceM)
                value(hasReset: hasReset)
            }
            // One height with or without the 18 pt chip, so rows keep their rhythm; the window tiles
            // have no chip and use the 14 pt line drawn there.
            .frame(height: isCompact && tool == .antigravity ? nil : isCompact ? 14 : 18)
            if hasReset {
                Capsule().fill(Theme.fillTrack).frame(height: 6)
            } else {
                QuotaBar(window: window, color: tool.color, isStale: isStale)
            }
            if chipBelowBar, !isStale, !isCompact, !hasReset { stateChip }
            if !isCompact, tool == .amp, !hasReset, let dollars = dollarsText {
                dollars.font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary).lineLimit(1)
            }
            if resetBelowBar, let line = footer(hasReset: hasReset) {
                line.font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary).lineLimit(1)
            } else if isCompact, !hasReset, let dollars = dollarsText {
                // Cursor's tile adds the amounts under its one bar (`KPI · Cursor`).
                dollars.font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary).lineLimit(1)
                    .padding(.top, 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(accessibilityValue(hasReset: hasReset))
    }

    @ViewBuilder private var stateChip: some View {
        if window.isExhausted {
            Chip(title: "Limit reached", kind: .danger, isSmall: true).fixedSize()
        } else if window.isRunningLow {
            Chip(title: "Running low", kind: .warning, isSmall: true).fixedSize()
        }
    }

    @ViewBuilder private var label: some View {
        if tool == .copilot, !isCompact, let quota = window.copilotQuota {
            ViewThatFits(in: .horizontal) {
                window.title.fixedSize()
                Text(quota.label).fixedSize()
            }
            .font(Theme.footnote.weight(.medium)).foregroundStyle(Theme.textPrimary)
        } else if !resetBelowBar, let resetsAt = window.resetsAt, !window.hasReset() {
            Text("\(window.shortTitle) · resets \(resetsAt.resetClockText)")
                .font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary).lineLimit(1)
        } else if !isCompact, tool != .amp, let dollars = dollarsText {
            Text("\(window.title) · \(dollars)")
                .font(Theme.footnote.weight(.medium)).foregroundStyle(Theme.textPrimary).lineLimit(1)
        } else {
            (isCompact ? window.shortTitle : title)
                .font(Theme.footnote.weight(isCompact ? .regular : .medium))
                .foregroundStyle(isCompact ? Theme.textSecondary : Theme.textPrimary)
                .lineLimit(isCompact && tool == .antigravity ? 2 : 1)
        }
    }

    private var title: Text {
        guard tool == .jetBrains, window.model == nil else { return window.title }
        if !isStale, !window.hasReset(), window.isRunningLow || window.isExhausted { return Text(window.kind.title) }
        return Text("AI credits · monthly")
    }

    @ViewBuilder private func value(hasReset: Bool) -> some View {
        if hasReset {
            UnavailableValue(font: Theme.bodyEmphasized)
        } else {
            Text("\(window.left.percentText) left")
                .font(isCompact ? Theme.bodyEmphasized.weight(.semibold) : Theme.bodyEmphasized.weight(.bold))
                .foregroundStyle(valueColor)
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
        }
    }

    /// "$12.40 of $20 left" for Cursor's included usage.
    private var dollarsText: Text? {
        guard let used = window.dollarsUsed, let limit = window.dollarsLimit else { return nil }
        let currency = FloatingPointFormatStyle<Double>.Currency(code: "USD")
        return Text("\(max(limit - used, 0).formatted(currency)) of \(limit.formatted(currency.precision(.fractionLength(0...2)))) left")
    }

    private var valueColor: Color {
        if isStale { return Theme.textTertiary }
        if window.isExhausted { return Theme.statusDangerText }
        return window.isRunningLow ? Theme.statusWarningText : Theme.textPrimary
    }

    private func footer(hasReset: Bool) -> Text? {
        hasReset ? Text("Window has reset since the last reading") : window.resetLine()
    }

    private func accessibilityValue(hasReset: Bool) -> Text {
        guard !hasReset else { return Text("Window has reset since the last reading") }
        // The chip is part of the value, as VoiceOver does not see its color.
        let left =
            window.isRunningLow && !isStale
            ? Text("\(Text("Running low")), \(Text("\(window.left.percentText) left"))")
            : Text("\(window.left.percentText) left")
        guard let reset = window.resetLine() else { return left }
        return Text("\(left), \(reset)")
    }
}

/// "No AI tools found" with Hide AI Limits (Sketch `13 · Popover · AI limits · No tools`).
struct NoAIToolsView: View {
    @AppStorage(PreferenceKey.showsAILimits) private var showsAILimits = false

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "asterisk")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 48, height: 48)
                .background(Theme.fillTrack, in: .rect(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            Text("No AI tools found")
                .font(Theme.bodyEmphasized)
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, Theme.spaceL)
            Text("Monny shows usage limits for supported AI tools set up on this Mac.")
                .font(Theme.footnote.weight(.regular))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
                .padding(.top, 6)
            Button("Hide AI Limits") { showsAILimits = false }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.top, Theme.spaceXL)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// "Credits · 1,250 left" at the end of the Codex card, when the account has credits.
struct CreditsRow: View {
    let credits: Double
    var title: LocalizedStringKey = "Credits"
    var isStale = false

    var body: some View {
        HStack {
            Text(title).font(Theme.footnote.weight(.medium)).foregroundStyle(Theme.textPrimary)
            Spacer(minLength: Theme.spaceM)
            Group {
                if credits.isInfinite {
                    Text("Unlimited")
                } else {
                    Text("\(credits.formatted(.number.precision(.fractionLength(0...2)))) left")
                }
            }
            .font(Theme.bodyEmphasized.weight(.bold))
            .foregroundStyle(isStale ? Theme.textTertiary : Theme.textPrimary)
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

extension CopilotQuota {
    var label: LocalizedStringResource {
        switch self {
        case .premium: "Premium requests"
        case .chat: "Chat"
        case .completions: "Code completions"
        }
    }

    var name: String { String(localized: label) }
}

/// Unmetered Copilot data never implies a remaining balance or a percentage ceiling.
struct CopilotDetails: View {
    let usage: AIUsage
    var isStale = false

    var body: some View {
        let stale = isStale || usage.isStale()
        ForEach(usage.unlimitedCopilotQuotas ?? [], id: \.self) { quota in
            HStack {
                Text(quota.label)
                Spacer(minLength: Theme.spaceM)
                Text("Unlimited")
            }
            .font(Theme.footnote.weight(.medium))
            .foregroundStyle(stale ? Theme.textTertiary : Theme.textPrimary)
            .accessibilityElement(children: .combine)
        }
        if let credits = usage.creditsUsed {
            HStack {
                Text("Credits used")
                Spacer(minLength: Theme.spaceM)
                Text(credits, format: .number.precision(.fractionLength(0...2))).monospacedDigit()
            }
            .font(Theme.footnote.weight(.medium))
            .foregroundStyle(stale ? Theme.textTertiary : Theme.textPrimary)
            .accessibilityElement(children: .combine)
        }
        if usage.windows.isEmpty && usage.unlimitedCopilotQuotas?.isEmpty != false {
            Text("GitHub does not report a quota limit for this plan.")
                .font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension AmpQuota {
    var label: LocalizedStringResource {
        switch self {
        case .free: "Free allowance"
        case .agent: "Agent usage"
        case .other: "Other usage"
        case .orb: "Orb usage"
        }
    }
}

/// Balances reported in USD, separate from generic tool credits and subscription windows.
struct AIDollarBalances: View {
    let usage: AIUsage
    var isStale = false
    @Environment(\.locale) private var locale

    var body: some View {
        if let value = usage.balanceUSD { row("Balance", value: value) }
        if let value = usage.topUpUSD { row("Top-up balance", value: value) }
    }

    private func row(_ title: LocalizedStringKey, value: Decimal) -> some View {
        HStack {
            Text(title)
            Spacer(minLength: Theme.spaceM)
            Text(value, format: .currency(code: "USD").locale(locale)).monospacedDigit()
        }
        .font(Theme.footnote.weight(.medium))
        .foregroundStyle(isStale || usage.isStale() ? Theme.textTertiary : Theme.textPrimary)
        .accessibilityElement(children: .combine)
    }
}

extension AIQuotaLabel {
    var title: LocalizedStringResource {
        switch self {
        case .daily: "Daily"
        case .messages: "Messages"
        case .flowActions: "Flow actions"
        case .overage: "Overage credits"
        case .pro: "Pro models"
        case .flash: "Flash models"
        case .flashLite: "Flash Lite models"
        case .zeroGPU: "ZeroGPU time"
        case .antigravityGemini: "Gemini"
        case .antigravityClaudeGPT: "Claude / GPT"
        case .antigravityArgon: "Gemini 4 Argon"
        }
    }
}

/// Count-only sources never acquire an inferred subscription quota bar.
struct AIReviewDetails: View {
    let usage: AIUsage
    var isStale = false
    var body: some View {
        if let count = usage.reviewCount {
            HStack {
                Text("Reviews this period")
                Spacer(minLength: Theme.spaceM)
                Text(count, format: .number.precision(.fractionLength(0))).monospacedDigit()
            }
            .font(Theme.footnote.weight(.medium))
            .foregroundStyle(isStale || usage.isStale() ? Theme.textTertiary : Theme.textPrimary)
            .accessibilityElement(children: .combine)
            Text("This source reports review counts, not a remaining quota.")
                .font(Theme.footnote.weight(.regular)).foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension AIUsageMonitor.ToolState {
    /// Tooltip explaining why a reading is marked stale in the popover and dashboard.
    func staleTooltip(tool: AITool, usage: AIUsage) -> Text {
        if usage.sourceDateUnknown == true {
            return Text("Open Windsurf to update its cached quota. The age of this local reading is unknown.")
        }
        if tool == .jetBrains {
            return Text("Open your JetBrains IDE to refresh its quota.")
        }
        if problem == .expired {
            return Text("The sign-in has expired. Use \(tool.appName) once to renew it.")
        }
        let date = usage.date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        return Text("Last reading \(date) · Monny keeps trying")
    }
}
