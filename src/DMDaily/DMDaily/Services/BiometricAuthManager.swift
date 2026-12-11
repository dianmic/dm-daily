import Foundation
import LocalAuthentication
import Observation

@Observable
final class BiometricAuthManager {
    var isUnlocked: Bool = true
    var authErrorMessage: String?

    func lockIfNeeded(enabled: Bool) {
        if enabled {
            isUnlocked = false
        }
    }

    func authenticate() {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            let reason = "验证身份以解锁 DM Daily 账本与备忘"
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, authError in
                DispatchQueue.main.async {
                    if success {
                        self.isUnlocked = true
                        self.authErrorMessage = nil
                    } else {
                        self.authErrorMessage = authError?.localizedDescription ?? "验证未通过，请重试"
                    }
                }
            }
        } else {
            DispatchQueue.main.async {
                self.isUnlocked = true
            }
        }
    }
}
