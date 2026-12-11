import Foundation
import SwiftData
import SwiftUI

enum MemoKind: String, Codable, CaseIterable, Identifiable {
    case reminder
    case note

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .reminder: return "待办提醒"
        case .note: return "随手记事"
        }
    }
}

enum MemoPriority: Int, Codable, CaseIterable, Identifiable {
    case low = 1
    case normal = 2
    case high = 3

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .low: return "低优先级"
        case .normal: return "普通"
        case .high: return "高优先级"
        }
    }

    var color: Color {
        switch self {
        case .low: return .secondary
        case .normal: return Color(hex: "#2563EB")
        case .high: return Color(hex: "#EF4444")
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none: return "不重复"
        case .daily: return "每天"
        case .weekly: return "每周"
        case .monthly: return "每月"
        }
    }
}

@Model
final class MemoItem {
    var id: UUID
    var title: String
    var content: String
    var kindRaw: String
    var isCompleted: Bool
    var isPinned: Bool
    var priorityRaw: Int
    var remindAt: Date?
    var leadMinutes: Int
    var repeatRuleRaw: String
    var linkedAmount: Double?
    var linkedCategoryId: String?
    var notificationId: String?
    var updatedAt: Date

    var kind: MemoKind {
        get { MemoKind(rawValue: kindRaw) ?? .reminder }
        set { kindRaw = newValue.rawValue }
    }

    var priority: MemoPriority {
        get { MemoPriority(rawValue: priorityRaw) ?? .normal }
        set { priorityRaw = newValue.rawValue }
    }

    var repeatRule: RepeatRule {
        get { RepeatRule(rawValue: repeatRuleRaw) ?? .none }
        set { repeatRuleRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        content: String = "",
        kind: MemoKind = .reminder,
        isCompleted: Bool = false,
        isPinned: Bool = false,
        priority: MemoPriority = .normal,
        remindAt: Date? = nil,
        leadMinutes: Int = 15,
        repeatRule: RepeatRule = .none,
        linkedAmount: Double? = nil,
        linkedCategoryId: String? = "other",
        notificationId: String? = nil,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.kindRaw = kind.rawValue
        self.isCompleted = isCompleted
        self.isPinned = isPinned
        self.priorityRaw = priority.rawValue
        self.remindAt = remindAt
        self.leadMinutes = leadMinutes
        self.repeatRuleRaw = repeatRule.rawValue
        self.linkedAmount = linkedAmount
        self.linkedCategoryId = linkedCategoryId
        self.notificationId = notificationId ?? id.uuidString
        self.updatedAt = updatedAt
    }
}
