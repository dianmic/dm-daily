import Foundation
import Observation
import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum CurrencyOption: String, CaseIterable, Identifiable {
    case cny = "¥"
    case sgd = "S$"
    case usd = "$"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cny: return "人民币 (¥)"
        case .sgd: return "新加坡元 (S$)"
        case .usd: return "美元 ($)"
        }
    }
}

@Observable
final class AppSettings {
    var monthlyBudget: Double {
        didSet { UserDefaults.standard.set(monthlyBudget, forKey: Keys.monthlyBudget) }
    }

    var currencySymbol: String {
        didSet { UserDefaults.standard.set(currencySymbol, forKey: Keys.currencySymbol) }
    }

    var appearanceRaw: String {
        didSet { UserDefaults.standard.set(appearanceRaw, forKey: Keys.appearanceRaw) }
    }

    var dailyCheckInEnabled: Bool {
        didSet {
            UserDefaults.standard.set(dailyCheckInEnabled, forKey: Keys.dailyCheckInEnabled)
            NotificationManager.shared.updateDailyBookkeepingReminder(
                enabled: dailyCheckInEnabled,
                hour: dailyCheckInHour,
                minute: dailyCheckInMinute
            )
        }
    }

    var dailyCheckInHour: Int {
        didSet { UserDefaults.standard.set(dailyCheckInHour, forKey: Keys.dailyCheckInHour) }
    }

    var dailyCheckInMinute: Int {
        didSet { UserDefaults.standard.set(dailyCheckInMinute, forKey: Keys.dailyCheckInMinute) }
    }

    var defaultLeadMinutes: Int {
        didSet { UserDefaults.standard.set(defaultLeadMinutes, forKey: Keys.defaultLeadMinutes) }
    }

    var iCloudSyncEnabled: Bool {
        didSet { UserDefaults.standard.set(iCloudSyncEnabled, forKey: Keys.iCloudSyncEnabled) }
    }

    var biometricLockEnabled: Bool {
        didSet { UserDefaults.standard.set(biometricLockEnabled, forKey: Keys.biometricLockEnabled) }
    }

    var appearance: AppearanceMode {
        get { AppearanceMode(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    private enum Keys {
        static let monthlyBudget = "dm_monthly_budget"
        static let currencySymbol = "dm_currency_symbol"
        static let appearanceRaw = "dm_appearance_raw"
        static let dailyCheckInEnabled = "dm_daily_checkin_enabled"
        static let dailyCheckInHour = "dm_daily_checkin_hour"
        static let dailyCheckInMinute = "dm_daily_checkin_minute"
        static let defaultLeadMinutes = "dm_default_lead_minutes"
        static let iCloudSyncEnabled = "dm_icloud_sync_enabled"
        static let biometricLockEnabled = "dm_biometric_lock_enabled"
    }

    init() {
        let ud = UserDefaults.standard
        let savedBudget = ud.double(forKey: Keys.monthlyBudget)
        self.monthlyBudget = savedBudget > 0 ? savedBudget : 8000
        self.currencySymbol = ud.string(forKey: Keys.currencySymbol) ?? "¥"
        self.appearanceRaw = ud.string(forKey: Keys.appearanceRaw) ?? AppearanceMode.system.rawValue
        self.dailyCheckInEnabled = ud.object(forKey: Keys.dailyCheckInEnabled) as? Bool ?? true
        self.dailyCheckInHour = ud.object(forKey: Keys.dailyCheckInHour) as? Int ?? 21
        self.dailyCheckInMinute = ud.object(forKey: Keys.dailyCheckInMinute) as? Int ?? 0
        self.defaultLeadMinutes = ud.object(forKey: Keys.defaultLeadMinutes) as? Int ?? 15
        self.iCloudSyncEnabled = ud.object(forKey: Keys.iCloudSyncEnabled) as? Bool ?? true
        self.biometricLockEnabled = ud.object(forKey: Keys.biometricLockEnabled) as? Bool ?? false
    }

    func formatMoney(_ amount: Double, showSignFor type: TransactionType? = nil) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let numberString = formatter.string(from: NSNumber(value: abs(amount))) ?? String(format: "%.2f", abs(amount))
        let sign: String
        if let type {
            sign = type == .income ? "+" : "-"
        } else {
            sign = amount < 0 ? "-" : ""
        }
        return "\(sign)\(currencySymbol)\(numberString)"
    }
}
