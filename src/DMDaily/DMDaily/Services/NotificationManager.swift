import Foundation
import UserNotifications

enum NotificationActionID {
    static let billCategory = "DM_BILL_REMINDER"
    static let quickBook = "DM_ACTION_QUICK_BOOK"
    static let markDone = "DM_ACTION_MARK_DONE"
    static let snooze15 = "DM_ACTION_SNOOZE_15"
    static let dailyCheckInID = "DM_DAILY_BOOKKEEPING_REMINDER"
}

extension Notification.Name {
    static let dmQuickBookFromNotification = Notification.Name("dmQuickBookFromNotification")
    static let dmMarkDoneFromNotification = Notification.Name("dmMarkDoneFromNotification")
}

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
    }

    func configure() {
        center.delegate = self
        registerCategories()
        requestAuthorization()
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    private func registerCategories() {
        let quickBookAction = UNNotificationAction(
            identifier: NotificationActionID.quickBook,
            title: "一键入账",
            options: [.foreground]
        )
        let markDoneAction = UNNotificationAction(
            identifier: NotificationActionID.markDone,
            title: "标记完成",
            options: []
        )
        let snoozeAction = UNNotificationAction(
            identifier: NotificationActionID.snooze15,
            title: "15分钟后提醒",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: NotificationActionID.billCategory,
            actions: [quickBookAction, markDoneAction, snoozeAction],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func scheduleReminder(for memo: MemoItem) {
        guard memo.kind == .reminder, !memo.isCompleted, let remindAt = memo.remindAt else {
            cancelReminder(for: memo)
            return
        }

        let identifier = memo.notificationId ?? memo.id.uuidString
        memo.notificationId = identifier
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let triggerDate = Calendar.current.date(byAdding: .minute, value: -memo.leadMinutes, to: remindAt) ?? remindAt
        let content = UNMutableNotificationContent()
        content.title = memo.title
        if let amount = memo.linkedAmount, amount > 0 {
            content.body = "关联账单金额 ¥\(String(format: "%.2f", amount))，下拉可一键入账。\(memo.content)"
            content.categoryIdentifier = NotificationActionID.billCategory
        } else {
            content.body = memo.content.isEmpty ? "你有一条待办提醒到期了" : memo.content
            content.categoryIdentifier = NotificationActionID.billCategory
        }
        content.sound = .default
        content.userInfo = [
            "memoId": memo.id.uuidString,
            "linkedAmount": memo.linkedAmount ?? 0
        ]

        let calendar = Calendar.current
        let components: DateComponents
        let repeats: Bool

        switch memo.repeatRule {
        case .none:
            components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
            repeats = false
        case .daily:
            components = calendar.dateComponents([.hour, .minute], from: triggerDate)
            repeats = true
        case .weekly:
            components = calendar.dateComponents([.weekday, .hour, .minute], from: triggerDate)
            repeats = true
        case .monthly:
            components = calendar.dateComponents([.day, .hour, .minute], from: triggerDate)
            repeats = true
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelReminder(for memo: MemoItem) {
        let identifier = memo.notificationId ?? memo.id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    func cancelAllMemoReminders(dailyEnabled: Bool, hour: Int, minute: Int) {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        if dailyEnabled {
            updateDailyBookkeepingReminder(enabled: true, hour: hour, minute: minute)
        }
    }

    func updateDailyBookkeepingReminder(enabled: Bool, hour: Int, minute: Int) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationActionID.dailyCheckInID])
        guard enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "每日记账打卡"
        content.body = "花 10 秒记录今天的收支与备忘，保持好习惯。"
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(
            identifier: NotificationActionID.dailyCheckInID,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let memoIdString = userInfo["memoId"] as? String

        switch response.actionIdentifier {
        case NotificationActionID.quickBook:
            if let memoIdString {
                await MainActor.run {
                    NotificationCenter.default.post(
                        name: .dmQuickBookFromNotification,
                        object: nil,
                        userInfo: ["memoId": memoIdString]
                    )
                }
            }
        case NotificationActionID.markDone:
            if let memoIdString {
                await MainActor.run {
                    NotificationCenter.default.post(
                        name: .dmMarkDoneFromNotification,
                        object: nil,
                        userInfo: ["memoId": memoIdString]
                    )
                }
            }
        case NotificationActionID.snooze15:
            let content = response.notification.request.content
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 15 * 60, repeats: false)
            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        default:
            break
        }
    }
}
