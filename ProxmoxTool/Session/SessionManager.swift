import SwiftUI

enum AuthState {
    case loggedOut
    case locked
    case active
}

@MainActor
final class SessionManager: ObservableObject {
    static let shared = SessionManager()

    @Published var authState: AuthState = .loggedOut
    @Published var user: UserProfile?
    @Published var pendingDeepLink: DeepLink?

    var serverURL: String {
        get { KeychainManager.shared.read(key: .serverURL) ?? "" }
        set { KeychainManager.shared.save(key: .serverURL, value: newValue) }
    }

    var hasTokens: Bool {
        KeychainManager.shared.read(key: .accessToken) != nil
    }

    private init() {}

    // MARK: - App lifecycle

    func onAppLaunch() {
        // Load SSL bypass setting and apply to APIClient
        let allowInvalidSSL = UserDefaults.standard.bool(for: .allowInvalidSSL)
        APIClient.shared.allowsInvalidSSLCertificates = allowInvalidSSL
        
        if hasTokens {
            authState = .locked
            Task { await unlock() }
        } else {
            authState = .loggedOut
        }
    }

    func onAppForeground() {
        guard authState == .active else { return }
        authState = .locked
        Task { await unlock() }
    }

    // MARK: - Auth actions

    func storeTokens(_ tokens: AuthTokens, serverURL: String) {
        KeychainManager.shared.save(key: .accessToken, value: tokens.accessToken)
        if let refreshToken = tokens.refreshToken {
            KeychainManager.shared.save(key: .refreshToken, value: refreshToken)
        }
        self.serverURL = serverURL
    }

    func unlock() async {
        guard BiometricManager.shared.isAvailable else {
            authState = .active
            return
        }

        do {
            let success = try await BiometricManager.shared.authenticate()
            authState = success ? .active : .locked
        } catch BiometricError.cancelled {
            // Stay locked — let user try again via button
        } catch {
            // Biometrics failed; remain locked
        }
    }

    func logout() {
        KeychainManager.shared.deleteAll()
        user = nil
        authState = .loggedOut
        Task {
            try? await APIClient.shared.requestVoid(.logout)
        }
    }

    // MARK: - Permissions helpers

    var canPerformPowerActions: Bool {
        user?.permissions.canPowerAction ?? false
    }

    var canViewHosts: Bool {
        user?.permissions.canViewHosts ?? false
    }

    var tagFilter: String? {
        guard let tags = user?.allowedTags, !tags.isEmpty else { return nil }
        return tags.first
    }
}

// MARK: - Deep links

enum DeepLink: Equatable {
    case guest(id: String)
    case host(id: String)
    case dashboard
}
