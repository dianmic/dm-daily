import SwiftData
import SwiftUI

struct LedgerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    let onShowToast: (String) -> Void
    let onOpenQuickAdd: () -> Void

    @State private var selectedMonth: Date = .now
    @State private var selectedFilter: String = "all"
    @State private var searchText: String = ""

    private var monthTransactions: [Transaction] {
        let cal = Calendar.current
        return transactions.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var filteredTransactions: [Transaction] {
        monthTransactions.filter { tx in
            let matchesFilter: Bool
            switch selectedFilter {
            case "all": matchesFilter = true
            case "expense": matchesFilter = tx.type == .expense
            case "income": matchesFilter = tx.type == .income
            default: matchesFilter = tx.categoryId == selectedFilter
            }
            let matchesSearch = searchText.isEmpty ||
                tx.note.localizedCaseInsensitiveContains(searchText) ||
                tx.category.name.localizedCaseInsensitiveContains(searchText) ||
                tx.account.rawValue.localizedCaseInsensitiveContains(searchText)
            return matchesFilter && matchesSearch
        }
    }

    private var monthExpense: Double {
        monthTransactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var monthIncome: Double {
        monthTransactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        monthSwitcher
                        summaryBar
                        filterChips
                        transactionsCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("账本")
            .searchable(text: $searchText, prompt: "搜索备注、分类或账户")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenQuickAdd()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
        }
    }

    private var monthSwitcher: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.bold))
                    .frame(width: 32, height: 32)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
            }

            Spacer()

            Text(selectedMonth.formatted(.dateTime.year().month(.wide)))
                .font(.headline)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
                    .frame(width: 32, height: 32)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
            }
        }
        .foregroundStyle(.primary)
    }

    private var summaryBar: some View {
        HStack(spacing: 10) {
            summaryPill(title: "本月支出", value: settings.formatMoney(monthExpense), color: AppTheme.expense)
            summaryPill(title: "本月收入", value: settings.formatMoney(monthIncome), color: AppTheme.income)
            summaryPill(title: "月度结余", value: settings.formatMoney(monthIncome - monthExpense), color: .primary)
        }
    }

    private func summaryPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 6)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var filterChips: some View {
        let items: [(String, String)] = [
            ("all", "全部"),
            ("expense", "支出"),
            ("income", "收入")
        ] + TransactionCategory.expenseCategories.prefix(5).map { ($0.id, $0.name) }

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(items, id: \.0) { id, label in
                    let active = selectedFilter == id
                    Button {
                        selectedFilter = id
                    } label: {
                        Text(label)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(active ? .white : .secondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(active ? AppTheme.accent : Color(.secondarySystemGroupedBackground), in: Capsule())
                    }
                }
            }
        }
    }

    private var transactionsCard: some View {
        VStack(spacing: 0) {
            if filteredTransactions.isEmpty {
                ContentUnavailableView("暂无流水记录", systemImage: "tray", description: Text("切换筛选条件或点击 + 记一笔"))
                    .padding(.vertical, 24)
            } else {
                ForEach(Array(filteredTransactions.enumerated()), id: \.element.id) { index, tx in
                    TransactionRowView(transaction: tx)
                        .contextMenu {
                            Button(role: .destructive) {
                                modelContext.delete(tx)
                                try? modelContext.save()
                                onShowToast("已删除该笔记录")
                            } label: {
                                Label("删除记录", systemImage: "trash")
                            }
                        }
                    if index < filteredTransactions.count - 1 {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
        .dmCardStyle()
    }

    private func shiftMonth(by value: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = updated
        }
    }
}
