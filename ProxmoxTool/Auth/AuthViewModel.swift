import SwiftUI

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var serverURL = ""
    @Published var username = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    func login() async {
        guard !serverURL.isEmpty, !username.isEmpty, !password.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        // Normalise URL
        var url = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !url.hasPrefix("http://") && !url.hasPrefix("https://") {
            url = "https://" + url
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
