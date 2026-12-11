import SwiftData
import SwiftUI

enum QuickAddMode: String, CaseIterable, Identifiable {
    case transaction
    case memo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .transaction: return "记一笔"
        case .memo: return "记备忘 / 提醒"
        }
    }
}

struct QuickAddSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings

    let initialMode: QuickAddMode
    let onSaved: (String) -> Void

    @State private var mode: QuickAddMode = .transaction

    // Transaction state
    @State private var txType: TransactionType = .expense
    @State private var selectedCategoryId: String = "food"
    @State private var selectedAccount: PaymentAccount = .wechat
    @State private var amountText: String = "0"
    @State private var txNote: String = ""
    @State private var txDate: Date = .now

    // Memo state
    @State private var memoTitle: String = ""
    @State private var memoContent: String = ""
    @State private var memoKind: MemoKind = .reminder
    @State private var memoPriority: MemoPriority = .normal
    @State private var enableReminder: Bool = true
    @State private var remindDate: Date = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
    @State private var leadMinutes: Int = 15
    @State private var repeatRule: RepeatRule = .none
    @State private var linkedAmountText: String = ""

    init(initialMode: QuickAddMode, onSaved: @escaping (String) -> Void) {
        self.initialMode = initialMode
        self.onSaved = onSaved
        self._mode = State(initialValue: initialMode)
    }

    private var currentCategory: TransactionCategory {
        TransactionCategory.find(id: selectedCategoryId, type: txType)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Picker("录入模式", selection: $mode) {
                    ForEach(QuickAddMode.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 18)

                if mode == .transaction {
                    transactionForm
                } else {
                    memoForm
                }
            }
            .padding(.top, 12)
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        if mode == .transaction {
                            saveTransaction()
                        } else {
                            saveMemo()
                        }
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    // MARK: - Transaction Form + Custom Keypad

    private var transactionForm: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(TransactionType.allCases) { type in
                    Button {
                        txType = type
                        selectedCategoryId = TransactionCategory.categories(for: type)[0].id
                    } label: {
                        Text(type.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(txType == type ? .white : .secondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .background(txType == type ? AppTheme.accent : Color(.secondarySystemGroupedBackground), in: Capsule())
                    }
                }

                Spacer()

                Picker("账户", selection: $selectedAccount) {
                    ForEach(PaymentAccount.allCases) { acc in
                        Text(acc.rawValue).tag(acc)
                    }
                }
                .pickerStyle(.menu)
            }
            .padding(.horizontal, 18)

            HStack {
                HStack(spacing: 8) {
                    Image(systemName: currentCategory.symbolName)
                        .foregroundStyle(currentCategory.color)
                    Text(currentCategory.name)
                        .font(.headline)
                }
                Spacer()
                Text("\(settings.currencySymbol)\(amountText)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 18)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(TransactionCategory.categories(for: txType)) { cat in
                    let active = selectedCategoryId == cat.id
                    Button {
                        selectedCategoryId = cat.id
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: cat.symbolName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(active ? AppTheme.accent : cat.color)
                            Text(cat.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(active ? AppTheme.accent : .primary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            active ? AppTheme.accent.opacity(0.14) : Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(active ? AppTheme.accent : .clear, lineWidth: 1.5)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)

            HStack(spacing: 10) {
                TextField("添加备注（如：午餐、打车）...", text: $txNote)
                    .padding(11)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                DatePicker("", selection: $txDate, displayedComponents: [.date])
                    .labelsHidden()
            }
            .padding(.horizontal, 18)

            Spacer(minLength: 0)

            numericKeypad
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
        }
    }

    private var numericKeypad: some View {
        let rows: [[String]] = [
            ["7", "8", "9", "⌫"],
            ["4", "5", "6", "C"],
            ["1", "2", "3", "."],
            ["00", "0", "保存"]
        ]
        return VStack(spacing: 8) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            handleKeyPress(key)
                        } label: {
                            Text(key)
                                .font(key == "保存" ? .headline : .title3.weight(.semibold))
                                .foregroundStyle(key == "保存" ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(
                                    key == "保存" ? AppTheme.accent : Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                                )
                        }
                        .frame(maxWidth: key == "保存" ? .infinity : nil)
                    }
                }
            }
        }
    }

    private func handleKeyPress(_ key: String) {
        switch key {
        case "C":
            amountText = "0"
        case "⌫":
            amountText = amountText.count > 1 ? String(amountText.dropLast()) : "0"
        case ".":
            if !amountText.contains(".") { amountText.append(".") }
        case "保存":
            saveTransaction()
        default:
            if amountText == "0" {
                amountText = key == "00" ? "0" : key
            } else if amountText.count < 10 {
                amountText.append(key)
            }
        }
    }

    // MARK: - Memo / Reminder Form

    private var memoForm: some View {
        Form {
            Section("备忘内容") {
                TextField("标题（如：缴纳房租 / 整理周报）", text: $memoTitle)
                TextField("详细说明、清单或备注...", text: $memoContent, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section("类型与优先级") {
                Picker("类型", selection: $memoKind) {
                    ForEach(MemoKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                Picker("优先级", selection: $memoPriority) {
                    ForEach(MemoPriority.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }
            }

            if memoKind == .reminder {
                Section("本地定时提醒") {
                    Toggle("开启推送提醒", isOn: $enableReminder)
                        .tint(AppTheme.income)

                    if enableReminder {
                        DatePicker("提醒时间", selection: $remindDate, displayedComponents: [.date, .hourAndMinute])

                        Picker("提前提醒", selection: $leadMinutes) {
                            Text("准时").tag(0)
                            Text("提前 15 分钟").tag(15)
                            Text("提前 1 小时").tag(60)
                        }

                        Picker("重复周期", selection: $repeatRule) {
                            ForEach(RepeatRule.allCases) { rule in
                                Text(rule.displayName).tag(rule)
                            }
                        }
                    }
                }

                Section("账单联动（可选）") {
                    TextField("关联金额（到期支持一键入账）", text: $linkedAmountText)
                        .keyboardType(.decimalPad)
                }
            }
        }
    }

    // MARK: - Save Actions

    private func saveTransaction() {
        guard let amount = Double(amountText), amount > 0 else { return }
        let tx = Transaction(
            type: txType,
            amount: amount,
            categoryId: selectedCategoryId,
            account: selectedAccount,
            note: txNote.trimmingCharacters(in: .whitespacesAndNewlines),
            date: txDate
        )
        modelContext.insert(tx)
        try? modelContext.save()
        onSaved("已记一笔 \(settings.formatMoney(amount))")
        dismiss()
    }

    private func saveMemo() {
        let trimmedTitle = memoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        let linkedAmount = Double(linkedAmountText)
        let memo = MemoItem(
            title: trimmedTitle,
            content: memoContent.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: memoKind,
            priority: memoPriority,
            remindAt: (memoKind == .reminder && enableReminder) ? remindDate : nil,
            leadMinutes: leadMinutes,
            repeatRule: repeatRule,
            linkedAmount: (linkedAmount ?? 0) > 0 ? linkedAmount : nil,
            linkedCategoryId: "other"
        )
        modelContext.insert(memo)
        try? modelContext.save()
        NotificationManager.shared.scheduleReminder(for: memo)
        onSaved(memoKind == .reminder ? "已保存并设定本地提醒" : "已保存随手记事")
        dismiss()
    }
}
