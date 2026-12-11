import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings

    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \MemoItem.updatedAt, order: .reverse) private var memos: [MemoItem]

    let onSwitchTab: (MainTab) -> Void
    let onShowToast: (String) -> Void
    let onOpenQuickAdd: (QuickAddMode) -> Void

    private var currentMonthTransactions: [Transaction] {
        let cal = Calendar.current
        return transactions.filter { cal.isDate($0.date, equalTo: .now, toGranularity: .month) }
    }

    private var monthIncome: Double {
        currentMonthTransactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    private var monthExpense: Double {
        currentMonthTransactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var monthNet: Double {
        monthIncome - monthExpense
    }

    private var budgetRatio: Double {
        guard settings.monthlyBudget > 0 else { return 0 }
        return min(1.0, monthExpense / settings.monthlyBudget)
    }

    private var dueReminders: [MemoItem] {
        memos
            .filter { $0.kind == .reminder && !$0.isCompleted }
            .sorted { ($0.remindAt ?? .distantFuture) < ($1.remindAt ?? .distantFuture) }
            .prefix(3)
            .map { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerSection
                    heroBalanceCard
                    dueRemindersSection
                    recentTransactionsSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
        }
    }

    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.formatted(.dateTime.year().month().day().weekday(.wide)))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Text("今日总览")
                    .font(.largeTitle.bold())
            }
            Spacer()
            Button {
                onOpenQuickAdd(.memo)
            } label: {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 38, height: 38)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
                    .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 3)
            }
        }
    }

    private var heroBalanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("本月结余")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(budgetRatio >= 0.9 ? "接近上限" : budgetRatio >= 0.7 ? "注意节奏" : "预算健康")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            Text(settings.formatMoney(monthNet))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)

            HStack(spacing: 10) {
                statPill(label: "本月收入", value: settings.formatMoney(monthIncome))
                statPill(label: "本月支出", value: settings.formatMoney(monthExpense))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("月度预算进度")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.88))
                    Spacer()
                    Text("\(settings.formatMoney(monthExpense)) / \(settings.formatMoney(settings.monthlyBudget)) (\(Int(budgetRatio * 100))%)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.22))
                        Capsule()
                            .fill(budgetRatio >= 0.9 ? AppTheme.expense : budgetRatio >= 0.7 ? AppTheme.warning : AppTheme.income)
                            .frame(width: geo.size.width * budgetRatio)
                    }
                }
                .frame(height: 7)
            }
        }
        .padding(20)
        .background(AppTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: AppTheme.accent.opacity(0.3), radius: 16, x: 0, y: 8)
    }

    private func statPill(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.8))
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var dueRemindersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("待办与账单提醒", systemImage: "alarm.fill")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Button("全部提醒 ›") {
                    onSwitchTab(.memo)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 12) {
                if dueReminders.isEmpty {
                    Text("今日提醒已全部完成")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                } else {
                    ForEach(dueReminders) { memo in
                        HStack(spacing: 10) {
                            Button {
                                memo.isCompleted.toggle()
                                try? modelContext.save()
                                if memo.isCompleted {
                                    NotificationManager.shared.cancelReminder(for: memo)
                                    onShowToast("已完成：\(memo.title)")
                                }
                            } label: {
                                Image(systemName: memo.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(memo.isCompleted ? AppTheme.income : AppTheme.warning)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(memo.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                HStack(spacing: 6) {
                                    if let remindAt = memo.remindAt {
                                        Text(remindAt.formatted(.dateTime.month().day().hour().minute()))
                                    }
                                    if memo.repeatRule != .none {
                                        Text("· \(memo.repeatRule.displayName)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if let linked = memo.linkedAmount, linked > 0 {
                                Button {
                                    quickBook(memo)
                                } label: {
                                    Text("一键入账 \(settings.currencySymbol)\(Int(linked))")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(AppTheme.accent)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                        }
                    }
                }
            }
            .dmCardStyle()
        }
    }

    private var recentTransactionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("近期收支", systemImage: "list.bullet.rectangle.portrait.fill")
                    .font(.headline)
                Spacer()
                Button("查看账本 ›") {
                    onSwitchTab(.ledger)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 0) {
                let recent = Array(transactions.prefix(5))
                if recent.isEmpty {
                    Text("点击底部 + 号开始记第一笔账")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                } else {
                    ForEach(Array(recent.enumerated()), id: \.element.id) { index, tx in
                        TransactionRowView(transaction: tx)
                        if index < recent.count - 1 {
                            Divider().padding(.leading, 52)
                        }
                    }
                }
            }
            .dmCardStyle()
        }
    }

    private func quickBook(_ memo: MemoItem) {
        guard let amount = memo.linkedAmount, amount > 0 else { return }
        let tx = Transaction(
            type: .expense,
            amount: amount,
            categoryId: memo.linkedCategoryId ?? "housing",
            account: .bankCard,
            note: "\(memo.title)（提醒一键入账）",
            date: .now,
            linkedMemoId: memo.id
        )
        modelContext.insert(tx)
        memo.isCompleted = true
        NotificationManager.shared.cancelReminder(for: memo)
        try? modelContext.save()
        onShowToast("已入账 \(settings.formatMoney(amount)) 并完成提醒")
    }
}

struct TransactionRowView: View {
    @Environment(AppSettings.self) private var settings
    let transaction: Transaction

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(transaction.category.color.opacity(0.14))
                    .frame(width: 40, height: 40)
                Image(systemName: transaction.category.symbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(transaction.category.color)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.note.isEmpty ? transaction.category.name : "\(transaction.category.name) · \(transaction.note)")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(transaction.date.formatted(.dateTime.month().day().hour().minute()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(settings.formatMoney(transaction.amount, showSignFor: transaction.type))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(transaction.type == .income ? AppTheme.income : .primary)
                Text(transaction.account.rawValue)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 8)
    }
}
