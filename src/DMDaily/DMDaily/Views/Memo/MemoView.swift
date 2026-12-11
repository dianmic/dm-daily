import SwiftData
import SwiftUI

enum MemoSmartFilter: String, CaseIterable, Identifiable {
    case today
    case scheduled
    case notes
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "今天提醒"
        case .scheduled: return "待办计划"
        case .notes: return "随手记事"
        case .all: return "全部备忘"
        }
    }

    var symbolName: String {
        switch self {
        case .today: return "sun.max.fill"
        case .scheduled: return "alarm.fill"
        case .notes: return "doc.text.fill"
        case .all: return "tray.full.fill"
        }
    }

    var color: Color {
        switch self {
        case .today: return AppTheme.warning
        case .scheduled: return AppTheme.accent
        case .notes: return AppTheme.purple
        case .all: return AppTheme.income
        }
    }
}

struct MemoView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query(sort: \MemoItem.updatedAt, order: .reverse) private var memos: [MemoItem]

    let onShowToast: (String) -> Void
    let onOpenQuickAdd: () -> Void

    @State private var activeFilter: MemoSmartFilter = .today
    @State private var searchText: String = ""

    private var filteredMemos: [MemoItem] {
        let cal = Calendar.current
        return memos.filter { memo in
            let matchesGroup: Bool
            switch activeFilter {
            case .today:
                matchesGroup = memo.kind == .reminder && (memo.remindAt.map { cal.isDateInToday($0) } ?? false)
            case .scheduled:
                matchesGroup = memo.kind == .reminder && !memo.isCompleted
            case .notes:
                matchesGroup = memo.kind == .note
            case .all:
                matchesGroup = true
            }
            let matchesSearch = searchText.isEmpty ||
                memo.title.localizedCaseInsensitiveContains(searchText) ||
                memo.content.localizedCaseInsensitiveContains(searchText)
            return matchesGroup && matchesSearch
        }
    }

    private func count(for filter: MemoSmartFilter) -> Int {
        let cal = Calendar.current
        switch filter {
        case .today:
            return memos.filter { $0.kind == .reminder && !$0.isCompleted && ($0.remindAt.map { cal.isDateInToday($0) } ?? false) }.count
        case .scheduled:
            return memos.filter { $0.kind == .reminder && !$0.isCompleted }.count
        case .notes:
            return memos.filter { $0.kind == .note }.count
        case .all:
            return memos.count
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    smartFilterGrid
                    memoListSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("备忘")
            .searchable(text: $searchText, prompt: "搜索备忘标题或内容")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenQuickAdd()
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
        }
    }

    private var smartFilterGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(MemoSmartFilter.allCases) { filter in
                let isSelected = activeFilter == filter
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        activeFilter = filter
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(filter.color)
                                    .frame(width: 30, height: 30)
                                Image(systemName: filter.symbolName)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                            Text("\(count(for: filter))")
                                .font(.title2.bold())
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        Text(filter.title)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(isSelected ? AppTheme.accent : .clear, lineWidth: 2)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var memoListSection: some View {
        VStack(spacing: 10) {
            if filteredMemos.isEmpty {
                ContentUnavailableView("当前分组暂无内容", systemImage: "checkmark.circle", description: Text("点击右上角或底部 + 新建备忘提醒"))
                    .padding(.vertical, 28)
                    .dmCardStyle()
            } else {
                ForEach(filteredMemos) { memo in
                    memoCard(memo)
                }
            }
        }
    }

    private func memoCard(_ memo: MemoItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if memo.kind == .reminder {
                Button {
                    memo.isCompleted.toggle()
                    memo.updatedAt = .now
                    try? modelContext.save()
                    if memo.isCompleted {
                        NotificationManager.shared.cancelReminder(for: memo)
                        onShowToast("已完成：\(memo.title)")
                    } else {
                        NotificationManager.shared.scheduleReminder(for: memo)
                    }
                } label: {
                    Image(systemName: memo.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(memo.isCompleted ? AppTheme.income : AppTheme.warning)
                        .padding(.top, 2)
                }
            } else {
                Image(systemName: memo.isPinned ? "pin.fill" : "doc.text.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.purple)
                    .padding(.top, 3)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(memo.title)
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(memo.isCompleted)
                    .foregroundStyle(memo.isCompleted ? .secondary : .primary)

                if !memo.content.isEmpty {
                    Text(memo.content)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }

                FlowTagRow(memo: memo, currencySymbol: settings.currencySymbol) {
                    quickBook(memo)
                }
            }

            Spacer(minLength: 0)
        }
        .dmCardStyle()
        .contextMenu {
            Button(role: .destructive) {
                NotificationManager.shared.cancelReminder(for: memo)
                modelContext.delete(memo)
                try? modelContext.save()
                onShowToast("已删除备忘")
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private func quickBook(_ memo: MemoItem) {
        guard let amount = memo.linkedAmount, amount > 0 else { return }
        let tx = Transaction(
            type: .expense,
            amount: amount,
            categoryId: memo.linkedCategoryId ?? "other",
            account: .bankCard,
            note: "\(memo.title)（提醒一键入账）",
            date: .now,
            linkedMemoId: memo.id
        )
        modelContext.insert(tx)
        memo.isCompleted = true
        NotificationManager.shared.cancelReminder(for: memo)
        try? modelContext.save()
        onShowToast("已一键入账 \(settings.formatMoney(amount))")
    }
}

private struct FlowTagRow: View {
    let memo: MemoItem
    let currencySymbol: String
    let onQuickBook: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            if memo.priority == .high {
                tagPill("高优先级", color: AppTheme.expense)
            }
            if let remindAt = memo.remindAt {
                tagPill(remindAt.formatted(.dateTime.month().day().hour().minute()), color: AppTheme.warning)
            }
            if memo.repeatRule != .none {
                tagPill(memo.repeatRule.displayName, color: AppTheme.purple)
            }
            if let amt = memo.linkedAmount, amt > 0 {
                Button(action: onQuickBook) {
                    tagPill("入账 \(currencySymbol)\(Int(amt))", color: AppTheme.accent)
                }
            }
        }
        .padding(.top, 2)
    }

    private func tagPill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
