import SwiftUI

@MainActor
final class GuestsViewModel: ObservableObject {
    @Published var guests: [GuestListItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    @Published var selectedPowerState: PowerState? = nil

    private var currentPage = 1
    private let perPage = 50

    var filteredGuests: [GuestListItem] {
        guests  // Server-side filtering via query params; local search already applied
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        currentPage = 1
        await fetchGuests(reset: true)
        isLoading = false
    }

    func refresh() async {
        await load()
    }

    func search() async {
        isLoading = true
        currentPage = 1
        await fetchGuests(reset: true)
        isLoading = false
    }

    func sendPowerAction(guestId: StringOrInt, action: PowerAction) async {
        do {
            try await APIClient.shared.requestVoid(
                .guestPower(id: guestId),
                body: PowerActionRequest(action: action)
            )
            // Refresh list after action
            await load()
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func fetchGuests(reset: Bool) async {
        let tagFilter = SessionManager.shared.tagFilter
        let powerStateFilter = selectedPowerState?.rawValue

        do {
            let resp: APIListResponse<GuestListItem> = try await APIClient.shared.request(
                .guests(
                    page: currentPage,
                    perPage: perPage,
                    tag: tagFilter,
                    status: nil,
                    powerState: powerStateFilter,
                    search: searchText.isEmpty ? nil : searchText
                )
            )
            if reset {
                guests = resp.data
            } else {
                guests.append(contentsOf: resp.data)
            }
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }
}
