import Foundation

enum UsageServiceError: LocalizedError {
    case missingAccessToken
    case invalidResponse
    case unauthorized
    case httpError(Int)
    case decodeFailed
    case network(String)

    var errorDescription: String? {
        switch self {
        case .missingAccessToken:
            return "账号缺少 access token"
        case .invalidResponse:
            return "额度接口返回了无效响应"
        case .unauthorized:
            return "access token 已失效或无权限"
        case .httpError(let statusCode):
            return "额度接口请求失败（HTTP \(statusCode)）"
        case .decodeFailed:
            return "额度接口返回格式无法解析"
        case .network(let message):
            return "网络请求失败：\(message)"
        }
    }
}

final class UsageService: Sendable {
    private let fileService: FileService
    private let session: URLSession
    private let endpoint = URL(string: "https://chatgpt.com/backend-api/wham/usage")!

    init(fileService: FileService = .shared, session: URLSession = .shared) {
        self.fileService = fileService
        self.session = session
    }

    func fetchQuota(for account: Account) async throws -> AccountQuota {
        let authData = try await fileService.readAuth(at: account.authFilePath)
        let accessToken = authData.tokens.accessToken.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !accessToken.isEmpty else {
            throw UsageServiceError.missingAccessToken
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw UsageServiceError.network(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw UsageServiceError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200 ..< 300:
            break
        case 401, 403:
            throw UsageServiceError.unauthorized
        default:
            throw UsageServiceError.httpError(httpResponse.statusCode)
        }

        let decoder = JSONDecoder()

        do {
            let usageResponse = try decoder.decode(UsageResponse.self, from: data)
            return AccountQuota(
                allowed: usageResponse.rateLimit.allowed,
                limitReached: usageResponse.rateLimit.limitReached,
                primaryWindow: usageResponse.rateLimit.primaryWindow.asQuotaWindow,
                secondaryWindow: usageResponse.rateLimit.secondaryWindow?.asQuotaWindow
            )
        } catch {
            throw UsageServiceError.decodeFailed
        }
    }

    func fetchQuotaStates(for accounts: [Account]) async -> [String: AccountQuotaState] {
        await withTaskGroup(of: (String, AccountQuotaState).self) { group in
            for account in accounts {
                group.addTask { [self] in
                    do {
                        let quota = try await fetchQuota(for: account)
                        return (account.id, .loaded(quota))
                    } catch {
                        return (account.id, .failed(error.localizedDescription))
                    }
                }
            }

            var states: [String: AccountQuotaState] = [:]
            for await (accountId, state) in group {
                states[accountId] = state
            }
            return states
        }
    }
}

private struct UsageResponse: Decodable {
    let rateLimit: UsageRateLimit

    enum CodingKeys: String, CodingKey {
        case rateLimit = "rate_limit"
    }
}

private struct UsageRateLimit: Decodable {
    let allowed: Bool
    let limitReached: Bool
    let primaryWindow: UsageWindow
    let secondaryWindow: UsageWindow?

    enum CodingKeys: String, CodingKey {
        case allowed
        case limitReached = "limit_reached"
        case primaryWindow = "primary_window"
        case secondaryWindow = "secondary_window"
    }
}

private struct UsageWindow: Decodable {
    let usedPercent: Double
    let resetAt: TimeInterval

    enum CodingKeys: String, CodingKey {
        case usedPercent = "used_percent"
        case resetAt = "reset_at"
    }

    var asQuotaWindow: QuotaWindow {
        QuotaWindow(
            usedPercent: usedPercent,
            resetAt: Date(timeIntervalSince1970: resetAt)
        )
    }
}
