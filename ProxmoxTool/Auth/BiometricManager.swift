import LocalAuthentication

enum BiometricError: LocalizedError {
    case notAvailable
    case notEnrolled
    case failed(Error)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .notAvailable:       return "Biometric authentication is not available on this device."
        case .notEnrolled:        return "No biometrics enrolled. Please set up Face ID or Touch ID in Settings."
        case .failed(let error):  return error.localizedDescription
        case .cancelled:          return "Authentication cancelled."
        }
    }
}

final class BiometricManager {
    static let shared = BiometricManager()
    private init() {}

    var biometryType: LABiometryType {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return context.biometryType
    }

    var isAvailable: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func authenticate(reason: String = "Unlock Proxmox Tool") async throws -> Bool {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            if let error = error {
                if error.code == LAError.biometryNotAvailable.rawValue {
                    throw BiometricError.notAvailable
                } else if error.code == LAError.biometryNotEnrolled.rawValue {
                    throw BiometricError.notEnrolled
                }
            }
            throw BiometricError.notAvailable
        }

        do {
            let result = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            return result
        } catch let laError as LAError where laError.code == .userCancel || laError.code == .appCancel {
            throw BiometricError.cancelled
        } catch {
            throw BiometricError.failed(error)
        }
    }
}
