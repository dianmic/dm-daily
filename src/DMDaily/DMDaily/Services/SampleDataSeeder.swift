import Foundation
import SwiftData

enum SampleDataSeeder {
    private static let seededKey = "dm_has_seeded_initial_data_v1"

    static func markSeeded() {
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }

        let descriptor = FetchDescriptor<Transaction>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else {
            UserDefaults.standard.set(true, forKey: seededKey)
            return
        }

        let calendar = Calendar.current
        let now = Date()

        let sampleTransactions: [Transaction] = [
            Transaction(type: .expense, amount: 46.50, categoryId: "food", account: .wechat, note: "午餐轻食沙拉 + 美式", date: now),
            Transaction(type: .expense, amount: 18.00, categoryId: "transport", account: .alipay, note: "地铁通勤往返", date: calendar.date(byAdding: .hour, value: -3, to: now) ?? now),
            Transaction(type: .income, amount: 18500.00, categoryId: "salary", account: .bankCard, note: "本月薪资到账", date: calendar.date(byAdding: .day, value: -1, to: now) ?? now),
            Transaction(type: .expense, amount: 329.00, categoryId: "shopping", account: .alipay, note: "冬季保暖外套", date: calendar.date(byAdding: .day, value: -1, to: now) ?? now),
            Transaction(type: .expense, amount: 186.00, categoryId: "food", account: .wechat, note: "朋友聚餐火锅", date: calendar.date(byAdding: .day, value: -2, to: now) ?? now),
            Transaction(type: .expense, amount: 240.00, categoryId: "housing", account: .alipay, note: "电费与宽带费", date: calendar.date(byAdding: .day, value: -3, to: now) ?? now),
            Transaction(type: .expense, amount: 98.00, categoryId: "entertain", account: .wechat, note: "周末电影票 2 张", date: calendar.date(byAdding: .day, value: -4, to: now) ?? now)
        ]

        let sampleMemos: [MemoItem] = [
            MemoItem(
                title: "缴纳本月房租",
                content: "转账给房东并截图留存，备注本月房租",
                kind: .reminder,
                priority: .high,
                remindAt: calendar.date(byAdding: .hour, value: 3, to: now),
                leadMinutes: 15,
                repeatRule: .monthly,
                linkedAmount: 3500,
                linkedCategoryId: "housing"
            ),
            MemoItem(
                title: "还招商银行信用卡",
                content: "本期账单已出，避免逾期",
                kind: .reminder,
                priority: .high,
                remindAt: calendar.date(byAdding: .day, value: 1, to: now),
                leadMinutes: 60,
                repeatRule: .monthly,
                linkedAmount: 1280,
                linkedCategoryId: "other"
            ),
            MemoItem(
                title: "提交差旅报销发票",
                content: "整理高铁票与酒店电子发票上传 OA",
                kind: .reminder,
                priority: .normal,
                remindAt: calendar.date(byAdding: .hour, value: 2, to: now),
                leadMinutes: 15,
                repeatRule: .none
            ),
            MemoItem(
                title: "日常记账使用贴士",
                content: "1. 点击底部 + 号可快速切换记账与备忘\n2. 关联金额的提醒支持「一键入账」\n3. 统计页支持导出 CSV 账单",
                kind: .note,
                isPinned: true,
                priority: .normal
            )
        ]

        sampleTransactions.forEach { context.insert($0) }
        sampleMemos.forEach {
            context.insert($0)
            NotificationManager.shared.scheduleReminder(for: $0)
        }

        try? context.save()
        UserDefaults.standard.set(true, forKey: seededKey)
    }
}
