import Charts
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct StatsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var memos: [MemoItem]

    let onShowToast: (String) -> Void

    @State private var csvURL: URL?
    @State private var backupURL: URL?
    @State private var showRestorePicker: Bool = false
    @State private var showClearConfirm: Bool = false
    @State private var storageSizeText: String = LocalStorageManager.storeFileSizeText()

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
                    localStorageCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("统计与设置")
            .onAppear {
                storageSizeText = LocalStorageManager.storeFileSizeText()
            }
            .alert("确认清空全部本地数据？", isPresented: $showClearConfirm) {
                Button("取消", role: .cancel) {}
                Button("确认清空", role: .destructive) {
                    clearAllLocalData()
                }
            } message: {
                Text("将永久删除本机保存的所有收支记录（\(transactions.count) 条）、备忘与定时提醒（\(memos.count) 条），此操作不可恢复。")
            }
            .fileImporter(
                isPresented: $showRestorePicker,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleRestoreResult(result)
            }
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
            }
            .font(.subheadline)
        }
        .dmCardStyle()
    }

    private var localStorageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("本地存储与数据管理")
                    .font(.headline)
                Spacer()
                Text("本地已持久化")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.income)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.income.opacity(0.14), in: Capsule())
            }

            VStack(spacing: 14) {
                HStack {
                    Label("本地数据库", systemImage: "internaldrive.fill")
                    Spacer()
                    Text("收支 \(transactions.count) 条 · 备忘 \(memos.count) 条 · \(storageSizeText)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Divider()

                Button {
                    if let url = BackupManager.exportFullBackup(transactions: transactions, memos: memos, settings: settings) {
                        backupURL = url
                        onShowToast("已生成完整 JSON 备份，可存入「文件」App")
                    } else {
                        onShowToast("生成备份失败，请重试")
                    }
                } label: {
                    HStack {
                        Label("导出完整备份（卸载重装不丢失）", systemImage: "externaldrive.badge.plus")
                            .foregroundStyle(AppTheme.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }

                if let backupURL {
                    ShareLink(item: backupURL) {
                        Label("保存到「文件」App / iCloud Drive", systemImage: "folder.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(AppTheme.income.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(AppTheme.income)
                    }
                }

                Divider()

                Button {
                    showRestorePicker = true
                } label: {
                    HStack {
                        Label("从备份文件恢复数据", systemImage: "arrow.counterclockwise.circle.fill")
                            .foregroundStyle(AppTheme.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }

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
                        Label("导出账单明细为 CSV", systemImage: "square.and.arrow.up")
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

                Divider()

                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    HStack {
                        Label("一键清空全部数据", systemImage: "trash.fill")
                            .fontWeight(.semibold)
                        Spacer()
                        Text("不可恢复")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(AppTheme.expense)
                }
                .disabled(transactions.isEmpty && memos.isEmpty)
                .opacity(transactions.isEmpty && memos.isEmpty ? 0.45 : 1)

                Text("说明：直接覆盖升级安装会自动保留本机数据；如需卸载后重装，请先导出备份至「文件」App，重装后点击恢复即可。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
        }
        .dmCardStyle()
    }

    private func handleRestoreResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let summary = try BackupManager.importFullBackup(from: url, context: modelContext, settings: settings)
                storageSizeText = LocalStorageManager.storeFileSizeText()
                onShowToast("已恢复 \(summary.addedTransactions) 条收支、\(summary.addedMemos) 条备忘")
            } catch {
                onShowToast("恢复失败：备份文件格式无效")
            }
        case .failure:
            onShowToast("已取消选择备份文件")
        }
    }

    private func clearAllLocalData() {
        do {
            try LocalStorageManager.clearAllData(context: modelContext, settings: settings)
            csvURL = nil
            backupURL = nil
            storageSizeText = LocalStorageManager.storeFileSizeText()
            onShowToast("已清空全部本地数据")
        } catch {
            onShowToast("清空失败：\(error.localizedDescription)")
        }
    }
}
