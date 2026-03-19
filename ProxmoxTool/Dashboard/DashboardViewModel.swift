import SwiftUI

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var summary: DashboardSummary?
    @Published var alerts: [DashboardAlert] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil

        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchSummary() }
            group.addTask { await self.fetchAlerts() }
        }

        isLoading = false
    }

    func refresh() async {
        await load()
    }

    private func fetchSummary() async {
        do {
            let resp: APIResponse<DashboardSummary> = try await APIClient.shared.request(.dashboardSummary)
            summary = resp.data
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func fetchAlerts() async {
        do {
            let resp: APIResponse<[DashboardAlert]> = try await APIClient.shared.request(.dashboardAlerts)
            alerts = resp.data
        } catch {
            // Server may return a non-array for data when there are no alerts
            alerts = []
        }
    }
}
