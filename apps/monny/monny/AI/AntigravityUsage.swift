import Foundation

/// Reads Antigravity CLI's saved OAuth session and decodes the direct `retrieveUserQuotaSummary`
/// response without running `agy -p` (whose print-mode eligibility gate aborts in unsupported
/// locations even when interactive `/usage` still reports quotas).
nonisolated enum AntigravityUsage {
    static let endpoint = URL(string: "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary")!
    static let userAgent = "antigravity/hub/2.24.0 darwin/arm64"

    private static let keyringBase64Prefix = "go-keyring-base64:"

    static func credential(read: (String) async -> Data?) async -> Data? {
        for account in ["antigravity-unified", "antigravity"] {
            if let data = await read(account), !data.isEmpty { return data }
        }
        return nil
    }

    // Older versions can interpret "usage" as a prompt.
    static func supportsUsage(_ output: String) -> Bool {
        let version = output.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = version.hasPrefix("v") ? String(version.dropFirst()) : version
        return number.wholeMatch(of: /[0-9]+[.][0-9]+[.][0-9]+/) != nil
            && number.compare("1.5.22", options: .numeric) != .orderedAscending
    }

    static func token(_ data: Data, now: Date) throws(AIUsageProblem) -> String {
        guard !data.isEmpty, data.count <= 256 * 1_024 else { throw .signedOut }
        let jsonData: Data
        if let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
            text.hasPrefix(keyringBase64Prefix)
        {
            let encoded = String(text.dropFirst(keyringBase64Prefix.count))
            guard let decoded = Data(base64Encoded: encoded), !decoded.isEmpty, decoded.count <= 256 * 1_024 else {
                throw .signedOut
            }
            jsonData = decoded
        } else {
            jsonData = data
        }

        guard let credential = try? JSONDecoder().decode(StoredCredential.self, from: jsonData),
            let accessToken = SavedAISession.token(credential.token?.accessToken)
        else { throw .signedOut }

        let threshold = now.addingTimeInterval(60)
        if let rawExpiry = credential.token?.expiry?.trimmingCharacters(in: .whitespacesAndNewlines), !rawExpiry.isEmpty {
            guard let expiry = ClaudeUsageResponse.date(from: rawExpiry), expiry > threshold else { throw .expired }
        }
        if SavedAISession.isExpired(accessToken, now: threshold) { throw .expired }
        return accessToken
    }

    static func request(token: String) -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = Data("{}".utf8)
        return request
    }

    static func usage(_ data: Data, now: Date) throws(AIUsageProblem) -> AIUsage {
        guard let summary = try? JSONDecoder().decode(Summary.self, from: data) else {
            throw .unavailable(retryAfter: nil)
        }
        return try usage(summary, now: now, fromCLI: false)
    }

    private struct Report: Decodable {
        struct Command: Decodable {
            let name: String
            let data: Summary
        }
        let status: String
        let command: Command
    }

    static func cliUsage(_ data: Data, now: Date) throws(AIUsageProblem) -> AIUsage {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let report = try? decoder.decode(Report.self, from: data),
            report.status == "SUCCESS", report.command.name == "usage"
        else { throw .unavailable(retryAfter: nil) }
        return try usage(report.command.data, now: now, fromCLI: true)
    }

    private static func usage(_ summary: Summary, now: Date, fromCLI: Bool) throws(AIUsageProblem) -> AIUsage {
        var windows: [AIQuotaWindow] = []
        func append(_ bucket: Bucket, groupDisplayName: String?) {
            guard let window = bucket.quotaWindow(groupDisplayName: groupDisplayName, fromCLI: fromCLI),
                !windows.contains(where: { $0.id == window.id })
            else { return }
            windows.append(window)
        }
        for group in (summary.groups ?? []).compactMap(\.value) {
            for bucket in (group.buckets ?? []).compactMap(\.value) {
                append(bucket, groupDisplayName: group.displayName)
            }
        }
        for bucket in (summary.buckets ?? []).compactMap(\.value) {
            append(bucket, groupDisplayName: nil)
        }
        guard !windows.isEmpty else { throw .unavailable(retryAfter: nil) }
        return AIUsage(windows: AIQuotaWindow.normalized(windows), date: now)
    }

    private struct StoredCredential: Decodable {
        struct OAuthToken: Decodable {
            let accessToken: String?
            let expiry: String?

            enum CodingKeys: String, CodingKey {
                case accessToken = "access_token"
                case expiry
            }
        }

        let token: OAuthToken?
    }

    private struct Summary: Decodable {
        struct Group: Decodable, Sendable {
            let displayName: String?
            let buckets: [Lossy<Bucket>]?
        }

        let groups: [Lossy<Group>]?
        let buckets: [Lossy<Bucket>]?
    }

    private struct Bucket: Decodable, Sendable {
        let id: String?
        let bucketId: String?
        let displayName: String?
        let window: Lossy<String>?
        let remainingFraction: Double?
        let resetTime: String?
        let disabled: Bool?

        func quotaWindow(groupDisplayName: String?, fromCLI: Bool) -> AIQuotaWindow? {
            guard disabled != true else { return nil }
            let bucketId = fromCLI ? id : bucketId
            let trimmedReset = resetTime?.trimmingCharacters(in: .whitespacesAndNewlines)
            let reset = trimmedReset.flatMap { $0.isEmpty ? nil : ClaudeUsageResponse.date(from: $0) }

            let resetsAt = fromCLI && reset?.timeIntervalSince1970 == 0 ? nil : reset
            let remaining: Double
            if let remainingFraction {
                guard remainingFraction.isFinite, (0...1).contains(remainingFraction) else { return nil }
                remaining = remainingFraction
            } else if !fromCLI, resetsAt != nil {
                // Proto3 JSON omits 0.0 float/double fields; a populated resetTime indicates an exhausted bucket.
                remaining = 0
            } else {
                return nil
            }

            guard let label = Self.resolveGroup(bucketId: bucketId, displayName: displayName, groupDisplayName: groupDisplayName),
                let kind = Self.resolveKind(
                    window: window?.value, bucketId: bucketId, displayName: displayName, groupDisplayName: groupDisplayName)
            else { return nil }

            let duration: TimeInterval =
                switch kind {
                case .session: 5 * 3_600
                case .daily: 86_400
                case .weekly: 7 * 86_400
                case .monthly: 30 * 86_400
                }
            return AIQuotaWindow(kind: kind, used: 1 - remaining, resetsAt: resetsAt, duration: duration, label: label)
        }

        private static func resolveGroup(bucketId: String?, displayName: String?, groupDisplayName: String?) -> AIQuotaLabel? {
            if let label = classifyGroup(in: [bucketId, displayName]) {
                return label
            }
            return classifyGroup(in: [groupDisplayName])
        }

        private static func classifyGroup(in sources: [String?]) -> AIQuotaLabel? {
            let allTokens = sources.compactMap { $0 }.flatMap(tokens(of:))
            guard !allTokens.isEmpty else { return nil }
            if allTokens.contains("argon") { return .antigravityArgon }
            if allTokens.contains(where: {
                ["claude", "gpt", "3p", "anthropic", "openai", "thirdparty"].contains($0)
            }) || hasAdjacent(allTokens, "third", "party") {
                return .antigravityClaudeGPT
            }
            if allTokens.contains("gemini") { return .antigravityGemini }
            return nil
        }

        private static func resolveKind(
            window: String?, bucketId: String?, displayName: String?, groupDisplayName: String?
        ) -> AIQuotaWindow.Kind? {
            for source in [window, bucketId, displayName, groupDisplayName] {
                guard let source else { continue }
                if let kind = classifyKind(in: tokens(of: source)) {
                    return kind
                }
            }
            return nil
        }

        private static func classifyKind(in tokens: [String]) -> AIQuotaWindow.Kind? {
            guard !tokens.isEmpty else { return nil }
            // Check multi-word durations first so "7 day" does not match bare "day".
            if hasAdjacent(tokens, "5", "hour") || hasAdjacent(tokens, "5", "hours")
                || hasAdjacent(tokens, "5", "hr") || hasAdjacent(tokens, "5", "hrs")
                || hasAdjacent(tokens, "five", "hour") || hasAdjacent(tokens, "five", "hours")
            {
                return .session
            }
            if hasAdjacent(tokens, "7", "day") || hasAdjacent(tokens, "7", "days")
                || hasAdjacent(tokens, "seven", "day") || hasAdjacent(tokens, "seven", "days")
                || hasAdjacent(tokens, "1", "week")
            {
                return .weekly
            }
            if hasAdjacent(tokens, "24", "hour") || hasAdjacent(tokens, "24", "hours")
                || hasAdjacent(tokens, "24", "hr") || hasAdjacent(tokens, "24", "hrs")
                || hasAdjacent(tokens, "1", "day")
            {
                return .daily
            }
            if tokens.contains(where: {
                ["5h", "5hr", "5hrs", "5hour", "5hours", "fivehour", "fivehours", "session", "18000s"].contains($0)
            }) {
                return .session
            }
            if tokens.contains(where: {
                ["weekly", "week", "7d", "7day", "7days", "1w", "1wk", "1week", "sevenday", "sevendays", "604800s"].contains($0)
            }) {
                return .weekly
            }
            if tokens.contains(where: {
                ["daily", "day", "1d", "1day", "24h", "24hr", "24hrs", "24hour", "24hours", "86400s"].contains($0)
            }) {
                return .daily
            }
            return nil
        }

        private static func tokens(of text: String) -> [String] {
            var result: [String] = []
            var current = ""
            var previousWasLowercase = false
            for scalar in text.unicodeScalars {
                if CharacterSet.alphanumerics.contains(scalar) {
                    let isUppercase = CharacterSet.uppercaseLetters.contains(scalar)
                    if previousWasLowercase && isUppercase && !current.isEmpty {
                        result.append(current.lowercased())
                        current = ""
                    }
                    current.unicodeScalars.append(scalar)
                    previousWasLowercase = CharacterSet.lowercaseLetters.contains(scalar)
                } else {
                    if !current.isEmpty {
                        result.append(current.lowercased())
                        current = ""
                    }
                    previousWasLowercase = false
                }
            }
            if !current.isEmpty { result.append(current.lowercased()) }
            return result
        }

        private static func hasAdjacent(_ tokens: [String], _ first: String, _ second: String) -> Bool {
            guard tokens.count >= 2 else { return false }
            for index in 0..<(tokens.count - 1) where tokens[index] == first && tokens[index + 1] == second {
                return true
            }
            return false
        }
    }
}
