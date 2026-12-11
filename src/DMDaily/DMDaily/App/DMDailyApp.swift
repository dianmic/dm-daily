import SwiftData
import SwiftUI

@main
struct DMDailyApp: App {
    @State private var settings = AppSettings()
    @State private var authManager = BiometricAuthManager()
    @Environment(\.scenePhase) private var scenePhase

    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Transaction.self,
            MemoItem.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView()
                    .environment(settings)
                    .preferredColorScheme(settings.appearance.colorScheme)
                    .onAppear {
                        SampleDataSeeder.seedIfNeeded(context: sharedModelContainer.mainContext)
                        if settings.biometricLockEnabled {
                            authManager.lockIfNeeded(enabled: true)
                            authManager.authenticate()
                        }
                    }

                if settings.biometricLockEnabled && !authManager.isUnlocked {
                    LockScreenOverlay(authManager: authManager)
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background && settings.biometricLockEnabled {
                    authManager.lockIfNeeded(enabled: true)
                } else if newPhase == .active && settings.biometricLockEnabled && !authManager.isUnlocked {
                    authManager.authenticate()
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
}

private struct LockScreenOverlay: View {
    let authManager: BiometricAuthManager

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "faceid")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(AppTheme.accent)

                Text("DM Daily 已锁定")
                    .font(.title3.bold())

                if let error = authManager.authErrorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button("立即解锁") {
                    authManager.authenticate()
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
            }
            .padding(28)
        }
    }
}
