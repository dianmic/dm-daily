import Foundation
import SwiftData

enum DMDailySchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Transaction.self, MemoItem.self]
    }
}

enum DMDailyMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [DMDailySchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}

enum LocalStorageManager {
    private static let storeFileName = "DMDaily.store"

    static var storeURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
        var url = appSupport.appendingPathComponent(storeFileName)
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = false
        try? url.setResourceValues(resourceValues)
        return url
    }

    static func makeModelContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: DMDailySchemaV1.self)
        let configuration = ModelConfiguration(
            "DMDaily",
            schema: schema,
            url: storeURL
        )
        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: DMDailyMigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            fatalError("无法初始化本地数据库: \(error)")
        }
    }

    static func storeFileSizeText() -> String {
        let fm = FileManager.default
        let paths = [
            storeURL.path,
            storeURL.path + "-wal",
            storeURL.path + "-shm"
        ]
        var totalBytes: Int64 = 0
        for path in paths {
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let size = attrs[.size] as? NSNumber {
                totalBytes += size.int64Value
            }
        }
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: max(totalBytes, 0))
    }

    @MainActor
    static func clearAllData(context: ModelContext, settings: AppSettings) throws {
        try context.delete(model: Transaction.self)
        try context.delete(model: MemoItem.self)
        try context.save()

        SampleDataSeeder.markSeeded()
        NotificationManager.shared.cancelAllMemoReminders(
            dailyEnabled: settings.dailyCheckInEnabled,
            hour: settings.dailyCheckInHour,
            minute: settings.dailyCheckInMinute
        )
    }
}
