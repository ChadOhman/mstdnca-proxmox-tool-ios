import SwiftUI

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var serverURL = ""
    @Published var username = ""
    @Published var password = ""
    @Published var allowInvalidSSL = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    init() {
        // Load SSL bypass setting from UserDefaults
        allowInvalidSSL = UserDefaults.standard.bool(for: .allowInvalidSSL)
    }

    func login() async {
        guard !serverURL.isEmpty, !username.isEmpty, !password.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        // Save SSL bypass setting
        UserDefaults.standard.set(allowInvalidSSL, for: .allowInvalidSSL)
        APIClient.shared.allowsInvalidSSLCertificates = allowInvalidSSL

        // Normalise URL - use HTTP if SSL bypass is enabled
        var url = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !url.hasPrefix("http://") && !url.hasPrefix("https://") {
            if allowInvalidSSL {
                url = "http://" + url
                print("🔓 SSL bypass enabled, using HTTP instead of HTTPS")
            } else {
                url = "https://" + url
                print("🔒 SSL bypass disabled, using HTTPS")
            }
        } else if allowInvalidSSL && url.hasPrefix("https://") {
            // Convert HTTPS to HTTP when SSL bypass is enabled
            url = url.replacingOccurrences(of: "https://", with: "http://")
            print("🔓 SSL bypass enabled, converted HTTPS to HTTP")
        }
        if url.hasSuffix("/") { url = String(url.dropLast()) }

        SessionManager.shared.serverURL = url

        do {
            let loginResp: APIResponse<AuthTokens> = try await APIClient.shared.request(
                .login,
                body: LoginRequest(username: username, password: password)
            )
            SessionManager.shared.storeTokens(loginResp.data, serverURL: url)

            let profileResp: APIResponse<UserProfile> = try await APIClient.shared.request(.me)
            SessionManager.shared.user = profileResp.data
            SessionManager.shared.authState = .active
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }

        isLoading = false
    }
}
