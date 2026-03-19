import SwiftUI

@MainActor
final class HostsViewModel: ObservableObject {
    @Published var hosts: [HostListItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let resp: APIListResponse<HostListItem> = try await APIClient.shared.request(.hosts)
            hosts = resp.data
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }
}

@MainActor
final class HostDetailViewModel: ObservableObject {
    @Published var host: HostDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load(id: StringOrInt) async {
        isLoading = true
        if host != nil { errorMessage = nil }
        do {
            let resp: APIResponse<HostDetail> = try await APIClient.shared.request(
                .hostDetail(id: id, live: true)
            )
            host = resp.data
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }
}
