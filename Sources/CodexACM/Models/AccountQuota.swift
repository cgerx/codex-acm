import Foundation

struct AccountQuota: Sendable, Equatable {
    let allowed: Bool
    let limitReached: Bool
    let primaryWindow: QuotaWindow
    let secondaryWindow: QuotaWindow?

    var isUnavailable: Bool {
        !allowed || limitReached
    }
}

struct QuotaWindow: Sendable, Equatable {
    let usedPercent: Double
    let resetAt: Date

    var remainingPercent: Double {
        max(0, 100 - usedPercent)
    }

    var remainingText: String {
        QuotaFormatter.percentString(from: remainingPercent)
    }

    func remainingColor() -> String {
        switch remainingPercent {
        case ...0:
            return "red"
        case ..<30:
            return "orange"
        case ..<50:
            return "yellow"
        case ..<70:
            return "blue"
        default:
            return "green"
        }
    }

    func resetInText(from now: Date) -> String {
        QuotaFormatter.relativeTimeString(from: now, to: resetAt)
    }
}

enum AccountQuotaState: Sendable, Equatable {
    case idle
    case loading
    case loaded(AccountQuota)
    case failed(String)

    var quota: AccountQuota? {
        guard case .loaded(let quota) = self else { return nil }
        return quota
    }
}

private enum QuotaFormatter {
    static func percentString(from value: Double) -> String {
        let clampedValue = min(max(value, 0), 100)
        let roundedValue = clampedValue.rounded()

        if abs(clampedValue - roundedValue) < 0.001 {
            return "\(Int(roundedValue))%"
        }

        return String(format: "%.1f%%", clampedValue)
    }

    static func relativeTimeString(from now: Date, to targetDate: Date) -> String {
        let interval = max(0, Int(targetDate.timeIntervalSince(now)))
        let days = interval / 86_400
        let hours = (interval % 86_400) / 3_600
        let minutes = (interval % 3_600) / 60

        var parts: [String] = []

        if days > 0 {
            parts.append("\(days)天")
        }

        if hours > 0 || !parts.isEmpty {
            parts.append("\(hours)小时")
        }

        parts.append("\(minutes)分")

        return parts.joined()
    }
}
