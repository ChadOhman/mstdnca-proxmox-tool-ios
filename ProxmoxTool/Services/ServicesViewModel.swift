import SwiftUI

@MainActor
final class ServicesViewModel: ObservableObject {
    @Published var serviceGroups: [ServiceGroup] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    var failedCount: Int {
        serviceGroups.flatMap(\.services).filter { $0.status == .failed }.count
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let resp: APIListResponse<ServiceGroup> = try await APIClient.shared.request(.services)
            serviceGroups = resp.data
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }
}
