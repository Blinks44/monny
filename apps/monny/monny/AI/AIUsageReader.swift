import CryptoKit
import Foundation
import OSLog
import SQLite3

nonisolated private let logger = Logger(subsystem: "blinks44.monny", category: "AIUsage")

/// Reads each tool's own sign-in on this Mac and asks its service for the plan limits
/// ([research](docs/research/ai-usage-limits.md)). Monny never stores, renews or sends the
/// tokens anywhere else; expired tokens wait for the tool itself (Antigravity CLI runs `agy models`
/// on expiry so `agy` renews its own Keychain session).
actor AIUsageReader {
    private let session: URLSession
    struct GeminiProjectCacheEntry {
        let project: String?
        let expiresAt: Date
    }

    /// Limits on-demand `agy models` refreshes so offline or revoked sessions never respawn on every poll.
    private var lastAntigravityRefreshAttempt: Date?
    static let antigravityRefreshCooldown: TimeInterval = 15 * 60
    /// Caches Gemini's `loadCodeAssist` project lookup by token hash so routine polls make one request.
    var geminiProjects: [String: GeminiProjectCacheEntry] = [:]
    static let geminiProjectCacheTTL: TimeInterval = 2 * 3_600

    init(session: URLSession? = nil) {
        self.session = session ?? Self.makeSession()
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        return URLSession(configuration: configuration, delegate: AIUsageRedirectPolicy(), delegateQueue: nil)
    }

    private static var home: URL { FileManager.default.homeDirectoryForCurrentUser }

    /// Cursor.app's VS Code-style state database, which holds its sign-in.
    private static var cursorDatabase: URL {
        URL.applicationSupportDirectory.appending(path: "Cursor/User/globalStorage/state.vscdb")
    }

    /// Tools that are set up on this Mac, judged by their configuration folders.
    func installedTools() -> [AITool] {
        let fileManager = FileManager.default
        return AITool.allCases.filter { tool in
            if let found = AdditionalAISources.isInstalled(tool) { return found }
            if tool == .copilot {
                return Self.githubCLI != nil
                    && fileManager.fileExists(atPath: Self.home.appending(path: ".config/gh/hosts.yml").path)
            }
            if tool == .amp { return AIUsageCommand.executable("amp") != nil }
            if tool == .augment { return AIUsageCommand.executable("auggie") != nil }
            if tool == .antigravity {
                return AIUsageCommand.executable("agy") != nil
                    || fileManager.fileExists(atPath: Self.home.appending(path: ".gemini/antigravity-cli").path)
            }
            if tool == .nous { return Self.hermesCredentialFiles.contains { fileManager.fileExists(atPath: $0.path) } }
            if tool == .jetBrains { return !JetBrainsUsageReader.sources().isEmpty }
            let url =
                switch tool {
                case .claude: Self.home.appending(path: ".claude")
                case .codex: Self.home.appending(path: ".codex")
                case .cursor: Self.cursorDatabase
                case .grok: Self.home.appending(path: ".grok")
                case .cline: Self.clineCredentials
                case .codebuff: Self.codebuffCredentials
                case .kimi: Self.kimiHomes.first(where: { fileManager.fileExists(atPath: $0.path) }) ?? Self.kimiHomes[0]
                case .jetBrains, .copilot, .amp, .augment, .nous, .antigravity: Self.home
                case .openCodeGo, .kilo, .kiro, .alibabaToken, .alibabaCoding, .windsurf, .codeRabbit, .gemini, .huggingFace: Self.home
                }
            return fileManager.fileExists(atPath: url.path(percentEncoded: false))
        }
    }

    func read(_ tool: AITool, now: Date = .now) async -> Result<AIUsage, AIUsageProblem> {
        let result: Result<AIUsage, AIUsageProblem> =
            switch tool {
            case .claude: await readClaude(now: now)
            case .codex: await readCodex(now: now)
            case .cursor: await readCursor(now: now)
            case .grok: await readGrok(now: now)
            case .jetBrains: JetBrainsUsageReader.read(now: now)
            case .copilot: await readCopilot(now: now)
            case .cline: await readCline(now: now)
            case .codebuff: await readCodebuff(now: now)
            case .amp, .augment: await readCommand(tool, now: now)
            case .antigravity: await readAntigravity(now: now)
            case .nous: await readNous(now: now)
            case .kimi: await readKimi(now: now)
            case .openCodeGo, .kilo, .kiro, .alibabaToken, .alibabaCoding, .windsurf, .codeRabbit, .gemini, .huggingFace:
                await readAdditional(tool, now: now)
            }
        return result.map { $0.normalized() }
    }

    func readAntigravity(
        readCredential: (@Sendable () async -> Data?)? = nil,
        refreshCredential: (@Sendable () async -> Void)? = nil,
        readUsage: @Sendable () async -> Data? = AIUsageReader.antigravityCLIUsage,
        now: Date
    ) async -> Result<AIUsage, AIUsageProblem> {
        let load: @Sendable () async -> Data? = readCredential ?? { await Self.antigravityCredentialData() }
        let refresh: @Sendable () async -> Void = refreshCredential ?? { await Self.refreshAntigravityCredential() }

        guard let data = await load() else { return .failure(.signedOut) }
        let token: String
        do {
            token = try AntigravityUsage.token(data, now: now)
        } catch .expired {
            guard canAttemptAntigravityRefresh(now: now) else { return .failure(.expired) }
            lastAntigravityRefreshAttempt = now
            await refresh()
            guard !Task.isCancelled else { return .failure(.unavailable(retryAfter: nil)) }
            guard let refreshedData = await load() else { return .failure(.signedOut) }
            do { token = try AntigravityUsage.token(refreshedData, now: now) } catch { return .failure(error) }
        } catch {
            return .failure(error)
        }
        return await fetch(AntigravityUsage.request(token: token), now: now) {
            if let usage = try? AntigravityUsage.usage($0, now: now) { return usage }
            // A successful summary can list individual models without any quota windows.
            guard !Task.isCancelled, let report = await readUsage() else {
                throw AIUsageProblem.unavailable(retryAfter: nil)
            }
            return try AntigravityUsage.cliUsage(report, now: now)
        }
    }

    private func canAttemptAntigravityRefresh(now: Date) -> Bool {
        guard let last = lastAntigravityRefreshAttempt else { return true }
        return now.timeIntervalSince(last) >= Self.antigravityRefreshCooldown || now < last
    }

    /// Antigravity CLI writes its login Keychain item with `/usr/bin/security`, so reading it the
    /// same way asks the user nothing; `antigravity-acp` uses a different ACL and is not read.
    private static func antigravityCredentialData() async -> Data? {
        await AntigravityUsage.credential { account in
            await Self.run("/usr/bin/security", ["find-generic-password", "-s", "gemini", "-a", account, "-w"])
        }
    }

    private static func antigravityCLIUsage() async -> Data? {
        guard let executable = AIUsageCommand.executable("agy"),
            let version = await AIUsageCommand.run(executable, arguments: ["--version"], timeout: .seconds(5)),
            version.status == 0, AntigravityUsage.supportsUsage(version.stdout), !Task.isCancelled,
            let output = await AIUsageCommand.run(executable, arguments: ["usage", "--json"]),
            output.status == 0
        else { return nil }
        return Data(output.stdout.utf8)
    }

    /// Lets Antigravity CLI renew its own Keychain session when the ~1-hour OAuth access token
    /// expires, without Monny reading the refresh token or writing Keychain. `agy models` uses the
    /// same keyring refresh path as interactive sessions without hitting `agy -p`'s eligibility gate.
    private static func refreshAntigravityCredential() async {
        guard let executable = AIUsageCommand.executable("agy") else { return }
        _ = await AIUsageCommand.run(executable, arguments: ["models"], timeout: .seconds(10))
    }

    // MARK: Claude Code

    private func readClaude(now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let data = await claudeCredentialData(),
            let oauth = try? JSONDecoder().decode(ClaudeCredentials.self, from: data).claudeAiOauth,
            let token = oauth.accessToken, !token.isEmpty
        else {
            return .failure(await Self.claudeUsesAPIKey() ? .apiKey : .signedOut)
        }
        if let expiresAt = oauth.expiresAt, Date(timeIntervalSince1970: expiresAt / 1_000) <= now { return .failure(.expired) }

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        // The usage endpoint answers only OAuth clients that name this beta.
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        return await fetch(request, now: now) { data in
            let response = try JSONDecoder().decode(ClaudeUsageResponse.self, from: data)
            return AIUsage(plan: oauth.subscriptionType, windows: response.windows(), date: now)
        }
    }

    /// Claude Code 2 keeps its sign-in in the login Keychain and writes it with `security`, which
    /// is therefore on the item's access list; reading it the same way asks the user nothing, while
    /// a direct Keychain read would ask again after every token renewal. Older versions use a file.
    private func claudeCredentialData() async -> Data? {
        let file = Self.home.appending(path: ".claude/.credentials.json")
        if let data = try? Data(contentsOf: file) { return data }
        return await Self.run("/usr/bin/security", ["find-generic-password", "-s", "Claude Code-credentials", "-w"])
    }

    /// Claude Code keeps an API key login in the Keychain item `Claude Code` (without
    /// `-credentials`), or as `primaryApiKey` in `~/.claude.json` in older versions. Only the
    /// item's existence is checked; the key is not read.
    private static func claudeUsesAPIKey() async -> Bool {
        if let data = try? Data(contentsOf: home.appending(path: ".claude.json")),
            let config = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            (config["primaryApiKey"] as? String)?.isEmpty == false
        {
            return true
        }
        return await run("/usr/bin/security", ["find-generic-password", "-s", "Claude Code"]) != nil
    }

    // MARK: Codex

    private func readCodex(now: Date) async -> Result<AIUsage, AIUsageProblem> {
        let file = Self.home.appending(path: ".codex/auth.json")
        guard let data = try? Data(contentsOf: file),
            let credentials = try? JSONDecoder().decode(CodexCredentials.self, from: data)
        else { return .failure(.signedOut) }
        if credentials.usesAPIKey { return .failure(.apiKey) }
        guard let tokens = credentials.tokens, let token = tokens.accessToken, !token.isEmpty else { return .failure(.signedOut) }
        if let expiry = CodexCredentials.expiry(ofJWT: token), expiry <= now { return .failure(.expired) }

        var request = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let account = tokens.accountID { request.setValue(account, forHTTPHeaderField: "ChatGPT-Account-Id") }
        return await fetch(request, now: now) { data in
            let response = try JSONDecoder().decode(CodexUsageResponse.self, from: data)
            return AIUsage(plan: response.planType, windows: response.windows(), date: now, credits: response.creditsLeft)
        }
    }

    // MARK: Cursor

    /// The token Cursor.app keeps in its state database, sent as the dashboard's session cookie,
    /// `WorkosCursorSessionToken=<user ID>::<token>`.
    private func readCursor(now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let token = Self.cursorToken(), let claims = JWT.claims(of: token),
            let subject = claims["sub"] as? String,
            let userID = subject.split(separator: "|").last.map(String.init),
            userID.allSatisfy({ $0.isLetter || $0.isNumber || "._-".contains($0) })
        else { return .failure(.signedOut) }
        if let exp = claims["exp"] as? Double, Date(timeIntervalSince1970: exp) <= now { return .failure(.expired) }

        var request = URLRequest(url: URL(string: "https://cursor.com/api/usage-summary")!)
        request.setValue("WorkosCursorSessionToken=\(userID)%3A%3A\(token)", forHTTPHeaderField: "Cookie")
        return await fetch(request, now: now) { data in
            let response = try JSONDecoder().decode(CursorUsageResponse.self, from: data)
            return AIUsage(plan: response.membershipType, windows: response.windows(), date: now)
        }
    }

    /// Reads `cursorAuth/accessToken` read-only. Without write-ahead log files the database is
    /// opened immutable, so SQLite creates nothing in Cursor's folder.
    static func cursorToken(at database: URL = cursorDatabase) -> String? {
        let path = database.path(percentEncoded: false)
        let hasLog = FileManager.default.fileExists(atPath: path + "-wal")
        let name = hasLog ? path : database.absoluteString + "?immutable=1"
        var db: OpaquePointer?
        guard sqlite3_open_v2(name, &db, SQLITE_OPEN_READONLY | (hasLog ? 0 : SQLITE_OPEN_URI), nil) == SQLITE_OK else {
            sqlite3_close(db)
            return nil
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 250)
        var statement: OpaquePointer?
        guard
            sqlite3_prepare_v2(
                db, "SELECT value FROM ItemTable WHERE key = 'cursorAuth/accessToken' LIMIT 1", -1,
                &statement, nil) == SQLITE_OK
        else { return nil }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else { return nil }
        let value: String? =
            switch sqlite3_column_type(statement, 0) {
            case SQLITE_TEXT: sqlite3_column_text(statement, 0).map { String(cString: $0) }
            case SQLITE_BLOB:
                // Some versions store the token as a BLOB, sometimes UTF-16LE.
                sqlite3_column_blob(statement, 0).map { bytes in
                    let data = Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, 0)))
                    let text = data.contains(0) ? String(data: data, encoding: .utf16LittleEndian) : String(data: data, encoding: .utf8)
                    return text ?? ""
                }
            default: nil
            }
        let token = value?.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespacesAndNewlines))
        return token?.isEmpty == false ? token : nil
    }

    // MARK: Grok

    private func readGrok(now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let data = try? Data(contentsOf: Self.home.appending(path: ".grok/auth.json")),
            let credentials = GrokCredentials.token(from: data)
        else { return .failure(.signedOut) }
        if let expiresAt = credentials.expiresAt, expiresAt <= now { return .failure(.expired) }

        var request = URLRequest(url: URL(string: "https://cli-chat-proxy.grok.com/v1/billing?format=credits")!)
        request.setValue("Bearer \(credentials.token)", forHTTPHeaderField: "Authorization")
        // The Grok CLI's proxy accepts its own token type only with this marker.
        request.setValue("xai-grok-cli", forHTTPHeaderField: "x-xai-token-auth")
        return await fetch(request, now: now) { data in
            let response = try JSONDecoder().decode(GrokBillingResponse.self, from: data)
            return AIUsage(plan: response.plan, windows: response.windows(), date: now)
        }
    }

    // MARK: GitHub Copilot

    /// Homebrew, the official installer, MacPorts and Nix (profile, nix-darwin, home-manager).
    /// A login-shell PATH lookup is avoided: it would run the user's shell startup files.
    static var githubCLI: String? {
        let user = NSUserName()
        return [
            "/opt/homebrew/bin/gh", "/usr/local/bin/gh", "/opt/local/bin/gh",
            home.appending(path: ".nix-profile/bin/gh").path(percentEncoded: false),
            "/run/current-system/sw/bin/gh", "/etc/profiles/per-user/\(user)/bin/gh",
        ].first {
            FileManager.default.isExecutableFile(atPath: $0)
        }
    }

    private func readCopilot(now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let path = Self.githubCLI,
            let data = await Self.run(
                path, ["auth", "token", "--hostname", "github.com", "--no-refresh"],
                environment: Self.githubEnvironment),
            let token = String(data: data, encoding: .utf8), !token.isEmpty,
            !token.contains(where: { $0.isWhitespace || $0.isNewline })
        else { return .failure(.signedOut) }
        var request = URLRequest(url: URL(string: "https://api.github.com/copilot_internal/user")!)
        request.setValue("token \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("vscode/1.96.2", forHTTPHeaderField: "Editor-Version")
        request.setValue("copilot-chat/0.26.7", forHTTPHeaderField: "Editor-Plugin-Version")
        request.setValue("GitHubCopilotChat/0.26.7", forHTTPHeaderField: "User-Agent")
        request.setValue("2025-04-01", forHTTPHeaderField: "X-Github-Api-Version")
        return await fetch(request, now: now, allowsUnmetered: true) { data in
            try JSONDecoder().decode(CopilotUsageResponse.self, from: data).usage(now: now)
        }
    }

    /// Ignore injected API keys and custom hosts/config; use only gh's ordinary saved account.
    static var githubEnvironment: [String: String] {
        var environment = ProcessInfo.processInfo.environment
        for key in [
            "GH_TOKEN", "GITHUB_TOKEN", "GH_ENTERPRISE_TOKEN", "GITHUB_ENTERPRISE_TOKEN",
            "GH_HOST", "GH_CONFIG_DIR", "XDG_CONFIG_HOME",
        ] { environment.removeValue(forKey: key) }
        environment["GH_PROMPT_DISABLED"] = "1"
        return environment
    }

    // MARK: Additional subscription tools

    static var clineCredentials: URL { home.appending(path: ".cline/data/settings/providers.json") }
    static var codebuffCredentials: URL { home.appending(path: ".config/manicode/credentials.json") }

    func readCline(at file: URL = clineCredentials, now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let data = SavedAISession.data(at: file), let token = SavedAISession.cline(data) else {
            return .failure(.signedOut)
        }
        if SavedAISession.isExpired(token, now: now) { return .failure(.expired) }
        var request = URLRequest(url: URL(string: "https://api.cline.bot/api/v1/users/me/plan/usage-limits")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return await fetch(request, now: now) { try ClineUsage.usage($0, now: now) }
    }

    func readCodebuff(at file: URL = codebuffCredentials, now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let data = SavedAISession.data(at: file), let token = SavedAISession.codebuff(data) else {
            return .failure(.signedOut)
        }
        if SavedAISession.isExpired(token, now: now) { return .failure(.expired) }
        var request = URLRequest(url: URL(string: "https://www.codebuff.com/api/v1/usage")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(#"{"fingerprintId":"monny-usage"}"#.utf8)
        let usage: Data
        switch await fetchData(request, now: now) {
        case .success(let data): usage = data
        case .failure(let error): return .failure(error)
        }
        guard !Task.isCancelled else { return .failure(.unavailable(retryAfter: nil)) }
        request.url = URL(string: "https://www.codebuff.com/api/user/subscription")!
        request.httpMethod = "GET"
        request.httpBody = nil
        request.setValue(nil, forHTTPHeaderField: "Content-Type")
        return await fetch(request, now: now, allowsUnmetered: true) {
            try CodebuffUsage.usage(usage, subscription: $0, now: now)
        }
    }

    /// Prefer the new CLI; never fall through to another account after rejection/expiry.
    static var kimiHomes: [URL] { [".kimi-code", ".kimi"].map { home.appending(path: $0) } }

    func readKimi(homes: [URL] = kimiHomes, now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let directory = homes.first(where: { FileManager.default.fileExists(atPath: $0.path) }),
            let source = KimiSession.locate(in: directory),
            let data = SavedAISession.data(at: source.file)
        else {
            return .failure(.signedOut)
        }
        let token: String
        do { token = try KimiUsage.credential(data, now: now, region: source.region) } catch let problem as AIUsageProblem {
            return .failure(problem)
        } catch { return .failure(.signedOut) }
        // The official CLI quota fetch sends only bearer/Accept; no device identity or cookies.
        guard let url = URL(string: source.region.apiBase + "/usages") else { return .failure(.unavailable(retryAfter: nil)) }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return await fetch(request, now: now) { try KimiUsage.usage($0, now: now) }
    }

    static var hermesCredentialFiles: [URL] {
        [".hermes/auth.json", ".hermes/shared/nous_auth.json"].map { home.appending(path: $0) }
    }

    func readNous(files: [URL] = hermesCredentialFiles, now: Date) async -> Result<AIUsage, AIUsageProblem> {
        guard let file = files.first(where: { FileManager.default.fileExists(atPath: $0.path) }),
            let data = SavedAISession.data(at: file)
        else { return .failure(.signedOut) }
        let token: String
        do { token = try NousUsage.credential(data, now: now) } catch let problem as AIUsageProblem { return .failure(problem) } catch {
            return .failure(.signedOut)
        }
        var request = URLRequest(url: URL(string: "https://portal.nousresearch.com/api/oauth/account")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return await fetch(request, now: now, allowsUnmetered: true) { try NousUsage.usage($0, now: now) }
    }

    private func readCommand(_ tool: AITool, now: Date) async -> Result<AIUsage, AIUsageProblem> {
        let name = tool == .amp ? "amp" : "auggie"
        guard let executable = AIUsageCommand.executable(name) else { return .failure(.signedOut) }
        guard let output = await AIUsageCommand.run(executable, arguments: tool == .amp ? ["usage"] : ["account", "status"]) else {
            return .failure(.unavailable(retryAfter: nil))
        }
        if output.status != 0 {
            return .failure(AICommandText.problem(in: output.stdout + "\n" + output.stderr, now: now) ?? .unavailable(retryAfter: nil))
        }
        do {
            return .success(try tool == .amp ? AmpUsage.usage(output.stdout, now: now) : AugmentUsage.usage(output.stdout, now: now))
        } catch let problem as AIUsageProblem { return .failure(problem) } catch { return .failure(.unavailable(retryAfter: nil)) }
    }

    // MARK: Shared

    func fetch(
        _ request: URLRequest, now: Date, allowsUnmetered: Bool = false,
        decode: (Data) async throws -> AIUsage
    ) async -> Result<AIUsage, AIUsageProblem> {
        switch await fetchData(request, now: now) {
        case .failure(let error): return .failure(error)
        case .success(let data):
            do {
                var usage = try await decode(data)
                let auth = request.value(forHTTPHeaderField: "Authorization") ?? request.value(forHTTPHeaderField: "Cookie")
                if let auth {
                    let context =
                        (request.url?.host() ?? "") + auth
                        + (request.value(forHTTPHeaderField: "ChatGPT-Account-Id") ?? "")
                        + (request.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? "")
                    usage.recoveryContext = SHA256.hash(data: Data(context.utf8)).map { String($0, radix: 16) }.joined(separator: ":")
                }
                return usage.windows.isEmpty && !allowsUnmetered ? .failure(.unavailable(retryAfter: nil)) : .success(usage)
            } catch { return .failure(.unavailable(retryAfter: nil)) }
        }
    }

    func fetchData(_ request: URLRequest, now: Date) async -> Result<Data, AIUsageProblem> {
        var request = request
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if request.value(forHTTPHeaderField: "User-Agent") == nil { request.setValue("Monny", forHTTPHeaderField: "User-Agent") }
        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            switch status {
            case 200: return .success(data)
            case 401, 403: return .failure(.signedOut)
            case 429:
                let raw = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 0
                let seconds = raw.isFinite ? max(raw, 5 * 60) : 5 * 60
                return .failure(.unavailable(retryAfter: now.addingTimeInterval(seconds)))
            default:
                logger.error("Usage request to \(request.url?.host() ?? "", privacy: .public) returned \(status)")
                return .failure(.unavailable(retryAfter: nil))
            }
        } catch {
            logger.error("Usage request failed: \(error.localizedDescription, privacy: .public)")
            return .failure(.unavailable(retryAfter: nil))
        }
    }

    /// Runs a tool and returns its trimmed output, or `nil` on failure or after `timeout`, so a
    /// Keychain dialog that the item's access list did not expect cannot block refreshes.
    private static func run(
        _ path: String, _ arguments: [String], timeout: Duration = .seconds(3),
        environment: [String: String]? = nil
    ) async -> Data? {
        let process = Process()
        process.executableURL = URL(filePath: path)
        process.arguments = arguments
        if let environment { process.environment = environment }
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let status: Int32? = await withCheckedContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(returning: nil)
                return
            }
            Task.detached {
                try? await Task.sleep(for: timeout)
                if process.isRunning { process.terminate() }
            }
        }
        guard status == 0 else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8)
    }
}
