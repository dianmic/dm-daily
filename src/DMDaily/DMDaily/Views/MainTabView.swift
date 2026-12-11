import SwiftData
import SwiftUI

enum MainTab: String, CaseIterable {
    case home
    case ledger
    case memo
    case stats
}

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var settings
    @Query private var memos: [MemoItem]

    @State private var selectedTab: MainTab = .home
    @State private var showQuickAdd: Bool = false
    @State private var quickAddInitialMode: QuickAddMode = .transaction
    @State private var toastMessage: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView(
                        onSwitchTab: { selectedTab = $0 },
                        onShowToast: showToast,
                        onOpenQuickAdd: { mode in
                            quickAddInitialMode = mode
                            showQuickAdd = true
                        }
                    )
                case .ledger:
                    LedgerView(
                        onShowToast: showToast,
                        onOpenQuickAdd: {
                            quickAddInitialMode = .transaction
                            showQuickAdd = true
                        }
                    )
                case .memo:
                    MemoView(
                        onShowToast: showToast,
                        onOpenQuickAdd: {
                            quickAddInitialMode = .memo
                            showQuickAdd = true
                        }
                    )
                case .stats:
                    StatsView(onShowToast: showToast)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))

            customTabBar

            if let toastMessage {
                Text(toastMessage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.84), in: Capsule())
                    .padding(.bottom, 92)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showQuickAdd) {
            QuickAddSheet(initialMode: quickAddInitialMode, onSaved: showToast)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .onReceive(NotificationCenter.default.publisher(for: .dmQuickBookFromNotification)) { output in
            guard let idStr = output.userInfo?["memoId"] as? String,
                  let memo = memos.first(where: { $0.id.uuidString == idStr }) else { return }
            quickBookMemo(memo)
        }
        .onReceive(NotificationCenter.default.publisher(for: .dmMarkDoneFromNotification)) { output in
            guard let idStr = output.userInfo?["memoId"] as? String,
                  let memo = memos.first(where: { $0.id.uuidString == idStr }) else { return }
            memo.isCompleted = true
            NotificationManager.shared.cancelReminder(for: memo)
            showToast("已完成：\(memo.title)")
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton(.home, title: "首页", symbol: "house.fill")
            tabButton(.ledger, title: "账本", symbol: "creditcard.fill")

            Button {
                quickAddInitialMode = selectedTab == .memo ? .memo : .transaction
                showQuickAdd = true
            } label: {
                ZStack {
                    Circle()
                        .fill(AppTheme.heroGradient)
                        .frame(width: 54, height: 54)
                        .shadow(color: AppTheme.accent.opacity(0.42), radius: 10, x: 0, y: 6)

                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .offset(y: -14)
            .frame(maxWidth: .infinity)

            tabButton(.memo, title: "备忘", symbol: "checklist")
            tabButton(.stats, title: "统计", symbol: "chart.pie.fill")
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    private func tabButton(_ tab: MainTab, title: String, symbol: String) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(isSelected ? AppTheme.accent : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
    }

    private func quickBookMemo(_ memo: MemoItem) {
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
        showToast("已一键入账 \(settings.formatMoney(amount))")
    }

    private func showToast(_ message: String) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation(.easeOut(duration: 0.25)) {
                if toastMessage == message {
                    toastMessage = nil
                }
            }
        }
    }
}
