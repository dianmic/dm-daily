import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Environment(AppSettings.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]

    let onShowToast: (String) -> Void

    @State private var csvURL: URL?

    private struct CategorySlice: Identifiable {
        let id: String
        let name: String
        let color: Color
        let amount: Double
        let ratio: Double
    }

    private struct DailySpend: Identifiable {
        let id: String
        let dayLabel: String
        let amount: Double
        let isToday: Bool
    }

    private var monthExpenses: [Transaction] {
        let cal = Calendar.current
        return transactions.filter {
            $0.type == .expense && cal.isDate($0.date, equalTo: .now, toGranularity: .month)
        }
    }

    private var totalMonthExpense: Double {
        monthExpenses.reduce(0) { $0 + $1.amount }
    }

    private var categorySlices: [CategorySlice] {
        let grouped = Dictionary(grouping: monthExpenses, by: \.categoryId)
        return grouped.map { catId, items in
            let cat = TransactionCategory.find(id: catId, type: .expense)
            let sum = items.reduce(0) { $0 + $1.amount }
            let ratio = totalMonthExpense > 0 ? sum / totalMonthExpense : 0
            return CategorySlice(id: catId, name: cat.name, color: cat.color, amount: sum, ratio: ratio)
        }
        .sorted { $0.amount > $1.amount }
    }

    private var recentDailySpends: [DailySpend] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return (0..<7).reversed().compactMap { offset -> DailySpend? in
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let sum = transactions
                .filter { $0.type == .expense && cal.isDate($0.date, inSameDayAs: date) }
                .reduce(0) { $0 + $1.amount }
            let label = date.formatted(.dateTime.day())
            return DailySpend(id: "\(offset)", dayLabel: label, amount: sum, isToday: offset == 0)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    categoryDonutCard
                    trendBarCard
                    preferencesCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("统计与设置")
        }
    }

    private var categoryDonutCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("本月支出分类占比")
                    .font(.headline)
                Spacer()
                Text(settings.formatMoney(totalMonthExpense))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            if categorySlices.isEmpty {
                Text("本月暂无支出数据")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            } else {
                HStack(spacing: 18) {
                    Chart(categorySlices) { slice in
                        SectorMark(
                            angle: .value("金额", slice.amount),
                            innerRadius: .ratio(0.62),
                            angularInset: 1.5
                        )
                        .foregroundStyle(slice.color)
                        .cornerRadius(4)
                    }
                    .frame(width: 120, height: 120)

                    VStack(spacing: 8) {
                        ForEach(categorySlices.prefix(4)) { slice in
                            HStack {
                                Circle()
                                    .fill(slice.color)
                                    .frame(width: 9, height: 9)
                                Text(slice.name)
                                    .font(.caption.weight(.medium))
                                Spacer()
                                Text("\(settings.currencySymbol)\(Int(slice.amount)) (\(Int(slice.ratio * 100))%)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                            }
                        }
                    }
                }
            }
        }
        .dmCardStyle()
    }

    private var trendBarCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("近 7 日支出趋势")
                    .font(.headline)
                Spacer()
                Text("单位：\(settings.currencySymbol)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart(recentDailySpends) { item in
                BarMark(
                    x: .value("日期", item.dayLabel),
                    y: .value("支出", item.amount)
                )
                .foregroundStyle(item.isToday ? AppTheme.accent : AppTheme.accent.opacity(0.45))
                .cornerRadius(6)
            }
            .frame(height: 150)
        }
        .dmCardStyle()
    }

    private var preferencesCard: some View {
        @Bindable var bindableSettings = settings

        return VStack(alignment: .leading, spacing: 12) {
            Text("预算、提醒与安全")
                .font(.headline)

            VStack(spacing: 14) {
                HStack {
                    Label("月度预算上限", systemImage: "target")
                    Spacer()
                    Text(settings.formatMoney(settings.monthlyBudget))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.accent)
                }

                Slider(
                    value: $bindableSettings.monthlyBudget,
                    in: 1000...50000,
                    step: 500
                )
                .tint(AppTheme.accent)

                Divider()

                Toggle(isOn: $bindableSettings.dailyCheckInEnabled) {
                    Label("每晚 21:00 记账打卡提醒", systemImage: "bell.fill")
                }
                .tint(AppTheme.income)

                Divider()

                HStack {
                    Label("默认货币", systemImage: "yensign.circle.fill")
                    Spacer()
                    Picker("货币", selection: $bindableSettings.currencySymbol) {
                        ForEach(CurrencyOption.allCases) { option in
                            Text(option.displayName).tag(option.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Divider()

                HStack {
                    Label("外观主题", systemImage: "moon.stars.fill")
                    Spacer()
                    Picker("主题", selection: $bindableSettings.appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Divider()

                Toggle(isOn: $bindableSettings.iCloudSyncEnabled) {
                    Label("iCloud 自动同步", systemImage: "icloud.fill")
                }
                .tint(AppTheme.income)

                Divider()

                Toggle(isOn: $bindableSettings.biometricLockEnabled) {
                    Label("Face ID 应用锁", systemImage: "faceid")
                }
                .tint(AppTheme.income)

                Divider()

                Button {
                    if let url = CSVExporter.exportTransactions(transactions) {
                        csvURL = url
                        onShowToast("已生成 CSV 账单文件")
                    } else {
                        onShowToast("导出失败，请重试")
                    }
                } label: {
                    HStack {
                        Label("导出全部账单为 CSV", systemImage: "square.and.arrow.up")
                            .foregroundStyle(AppTheme.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }

                if let csvURL {
                    ShareLink(item: csvURL) {
                        Label("分享 / 保存已导出的 CSV", systemImage: "doc.badge.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            .font(.subheadline)
        }
        .dmCardStyle()
    }
}
