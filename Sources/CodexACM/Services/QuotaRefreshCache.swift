import Foundation

actor QuotaRefreshCache {
    static let shared = QuotaRefreshCache()

    private let cacheLifetime: TimeInterval
    private var lastRefreshAt: Date?
    private var quotaStatesByAccountId: [String: AccountQuotaState] = [:]

    init(cacheLifetime: TimeInterval = 10 * 60) {
        self.cacheLifetime = cacheLifetime
    }

    func cachedStates(for accountIds: [String], now: Date = Date()) -> [String: AccountQuotaState] {
        guard isCacheFresh(at: now) else {
            return [:]
        }

        let validAccountIds = Set(accountIds)
        return quotaStatesByAccountId.filter { validAccountIds.contains($0.key) }
    }

    func shouldAutoRefresh(for accountIds: [String], now: Date = Date()) -> Bool {
        guard !accountIds.isEmpty else {
            return false
        }

        guard isCacheFresh(at: now) else {
            return true
        }

        let validAccountIds = Set(accountIds)
        let cachedAccountIds = Set(quotaStatesByAccountId.keys).intersection(validAccountIds)
        return cachedAccountIds.count != validAccountIds.count
    }

    func store(states: [String: AccountQuotaState], at refreshDate: Date = Date()) {
        quotaStatesByAccountId = states
        lastRefreshAt = refreshDate
    }

    func merge(states: [String: AccountQuotaState], at refreshDate: Date = Date()) {
        for (accountId, state) in states {
            quotaStatesByAccountId[accountId] = state
        }
        lastRefreshAt = refreshDate
    }

    private func isCacheFresh(at now: Date) -> Bool {
        guard let lastRefreshAt else {
            return false
        }

        return now.timeIntervalSince(lastRefreshAt) < cacheLifetime
    }
}
