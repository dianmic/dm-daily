import Foundation
import SwiftData
import SwiftUI

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .expense: return "支出"
        case .income: return "收入"
        }
    }
}

enum PaymentAccount: String, Codable, CaseIterable, Identifiable {
    case wechat = "微信支付"
    case alipay = "支付宝"
    case bankCard = "招商银行卡"
    case cash = "现金"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .wechat: return "message.fill"
        case .alipay: return "qrcode"
        case .bankCard: return "creditcard.fill"
        case .cash: return "banknote.fill"
        }
    }
}

struct TransactionCategory: Identifiable, Hashable {
    let id: String
    let name: String
    let symbolName: String
    let colorHex: String
    let type: TransactionType

    var color: Color { Color(hex: colorHex) }

    static let expenseCategories: [TransactionCategory] = [
        .init(id: "food", name: "餐饮", symbolName: "fork.knife", colorHex: "#F97316", type: .expense),
        .init(id: "transport", name: "交通", symbolName: "tram.fill", colorHex: "#3B82F6", type: .expense),
        .init(id: "housing", name: "居住", symbolName: "house.fill", colorHex: "#8B5CF6", type: .expense),
        .init(id: "shopping", name: "购物", symbolName: "bag.fill", colorHex: "#EC4899", type: .expense),
        .init(id: "entertain", name: "娱乐", symbolName: "film.fill", colorHex: "#14B8A6", type: .expense),
        .init(id: "health", name: "医疗", symbolName: "cross.case.fill", colorHex: "#EF4444", type: .expense),
        .init(id: "study", name: "学习", symbolName: "book.fill", colorHex: "#6366F1", type: .expense),
        .init(id: "other", name: "其他", symbolName: "shippingbox.fill", colorHex: "#64748B", type: .expense)
    ]

    static let incomeCategories: [TransactionCategory] = [
        .init(id: "salary", name: "工资", symbolName: "briefcase.fill", colorHex: "#10B981", type: .income),
        .init(id: "bonus", name: "奖金", symbolName: "gift.fill", colorHex: "#F59E0B", type: .income),
        .init(id: "invest", name: "理财", symbolName: "chart.line.uptrend.xyaxis", colorHex: "#06B6D4", type: .income),
        .init(id: "refund", name: "报销", symbolName: "doc.text.fill", colorHex: "#8B5CF6", type: .income)
    ]

    static func categories(for type: TransactionType) -> [TransactionCategory] {
        type == .expense ? expenseCategories : incomeCategories
    }

    static func find(id: String, type: TransactionType) -> TransactionCategory {
        categories(for: type).first(where: { $0.id == id }) ?? categories(for: type)[0]
    }
}

@Model
final class Transaction {
    var id: UUID
    var typeRaw: String
    var amount: Double
    var categoryId: String
    var accountRaw: String
    var note: String
    var date: Date
    var linkedMemoId: UUID?
    var createdAt: Date

    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }

    var account: PaymentAccount {
        get { PaymentAccount(rawValue: accountRaw) ?? .wechat }
        set { accountRaw = newValue.rawValue }
    }

    var category: TransactionCategory {
        TransactionCategory.find(id: categoryId, type: type)
    }

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Double,
        categoryId: String,
        account: PaymentAccount = .wechat,
        note: String = "",
        date: Date = .now,
        linkedMemoId: UUID? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.typeRaw = type.rawValue
        self.amount = amount
        self.categoryId = categoryId
        self.accountRaw = account.rawValue
        self.note = note
        self.date = date
        self.linkedMemoId = linkedMemoId
        self.createdAt = createdAt
    }
}
