import Foundation
import SwiftData

struct BackupImportResult {
    let addedTransactions: Int
    let addedMemos: Int
    let skippedCount: Int
}

enum BackupManager {
    struct TransactionDTO: Codable {
        let id: UUID
        let typeRaw: String
        let amount: Double
        let categoryId: String
        let accountRaw: String
        let note: String
        let date: Date
        let linkedMemoId: UUID?
        let createdAt: Date
    }

    struct MemoDTO: Codable {
        let id: UUID
        let title: String
        let content: String
        let kindRaw: String
        let isCompleted: Bool
        let isPinned: Bool
        let priorityRaw: Int
        let remindAt: Date?
        let leadMinutes: Int
        let repeatRuleRaw: String
        let linkedAmount: Double?
        let linkedCategoryId: String?
        let notificationId: String?
        let updatedAt: Date
    }

    struct BackupPayload: Codable {
        let schemaVersion: Int
        let appName: String
        let exportedAt: Date
        let monthlyBudget: Double
        let currencySymbol: String
        let transactions: [TransactionDTO]
        let memos: [MemoDTO]
    }

    static func exportFullBackup(
        transactions: [Transaction],
        memos: [MemoItem],
        settings: AppSettings
    ) -> URL? {
        let txDTOs = transactions.map {
            TransactionDTO(
                id: $0.id,
                typeRaw: $0.typeRaw,
                amount: $0.amount,
                categoryId: $0.categoryId,
                accountRaw: $0.accountRaw,
                note: $0.note,
                date: $0.date,
                linkedMemoId: $0.linkedMemoId,
                createdAt: $0.createdAt
            )
        }

        let memoDTOs = memos.map {
            MemoDTO(
                id: $0.id,
                title: $0.title,
                content: $0.content,
                kindRaw: $0.kindRaw,
                isCompleted: $0.isCompleted,
                isPinned: $0.isPinned,
                priorityRaw: $0.priorityRaw,
                remindAt: $0.remindAt,
                leadMinutes: $0.leadMinutes,
                repeatRuleRaw: $0.repeatRuleRaw,
                linkedAmount: $0.linkedAmount,
                linkedCategoryId: $0.linkedCategoryId,
                notificationId: $0.notificationId,
                updatedAt: $0.updatedAt
            )
        }

        let payload = BackupPayload(
            schemaVersion: 1,
            appName: "点微记",
            exportedAt: .now,
            monthlyBudget: settings.monthlyBudget,
            currencySymbol: settings.currencySymbol,
            transactions: txDTOs,
            memos: memoDTOs
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmm"
        let fileName = "点微记_完整备份_\(formatter.string(from: .now)).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            let data = try encoder.encode(payload)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    @MainActor
    static func importFullBackup(
        from url: URL,
        context: ModelContext,
        settings: AppSettings
    ) throws -> BackupImportResult {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(BackupPayload.self, from: data)

        let existingTxs = (try? context.fetch(FetchDescriptor<Transaction>())) ?? []
        let existingTxIds = Set(existingTxs.map(\.id))

        let existingMemos = (try? context.fetch(FetchDescriptor<MemoItem>())) ?? []
        let existingMemoIds = Set(existingMemos.map(\.id))

        var addedTx = 0
        var addedMemo = 0
        var skipped = 0

        for dto in payload.transactions {
            if existingTxIds.contains(dto.id) {
                skipped += 1
                continue
            }
            let tx = Transaction(
                id: dto.id,
                type: TransactionType(rawValue: dto.typeRaw) ?? .expense,
                amount: dto.amount,
                categoryId: dto.categoryId,
                account: PaymentAccount(rawValue: dto.accountRaw) ?? .wechat,
                note: dto.note,
                date: dto.date,
                linkedMemoId: dto.linkedMemoId,
                createdAt: dto.createdAt
            )
            context.insert(tx)
            addedTx += 1
        }

        for dto in payload.memos {
            if existingMemoIds.contains(dto.id) {
                skipped += 1
                continue
            }
            let memo = MemoItem(
                id: dto.id,
                title: dto.title,
                content: dto.content,
                kind: MemoKind(rawValue: dto.kindRaw) ?? .reminder,
                isCompleted: dto.isCompleted,
                isPinned: dto.isPinned,
                priority: MemoPriority(rawValue: dto.priorityRaw) ?? .normal,
                remindAt: dto.remindAt,
                leadMinutes: dto.leadMinutes,
                repeatRule: RepeatRule(rawValue: dto.repeatRuleRaw) ?? .none,
                linkedAmount: dto.linkedAmount,
                linkedCategoryId: dto.linkedCategoryId,
                notificationId: dto.notificationId,
                updatedAt: dto.updatedAt
            )
            context.insert(memo)
            if memo.kind == .reminder && !memo.isCompleted {
                NotificationManager.shared.scheduleReminder(for: memo)
            }
            addedMemo += 1
        }

        if payload.monthlyBudget > 0 {
            settings.monthlyBudget = payload.monthlyBudget
        }
        if !payload.currencySymbol.isEmpty {
            settings.currencySymbol = payload.currencySymbol
        }

        SampleDataSeeder.markSeeded()
        try context.save()

        return BackupImportResult(
            addedTransactions: addedTx,
            addedMemos: addedMemo,
            skippedCount: skipped
        )
    }
}
