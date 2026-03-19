import SwiftUI

struct GuestDetailView: View {
    let guestId: StringOrInt
    @EnvironmentObject var session: SessionManager
    @StateObject private var viewModel = GuestDetailViewModel()

    var body: some View {
        ScrollView {
            if viewModel.isLoading && viewModel.guest == nil {
                ProgressView("Loading…")
                    .frame(maxWidth: .infinity, minHeight: 200)
            } else if let error = viewModel.errorMessage, viewModel.guest == nil {
                ErrorView(message: error) {
                    Task { await viewModel.load(id: guestId) }
                }
            } else if let guest = viewModel.guest {
                VStack(alignment: .leading, spacing: 24) {
                    headerSection(guest)
                    updatesSection(guest)
                    if !guest.services.isEmpty {
                        servicesSection(guest.services)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(viewModel.guest?.name ?? "Guest")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let guest = viewModel.guest, session.canPerformPowerActions {
                ToolbarItem(placement: .topBarTrailing) {
                    PowerActionButton(
                        guestName: guest.name,
                        currentState: guest.powerState
                    ) { action in
                        await viewModel.performPowerAction(id: guestId, action: action)
                    }
                }
            }
        }
        .refreshable { await viewModel.load(id: guestId) }
        .task { await viewModel.load(id: guestId) }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil && viewModel.guest != nil)) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func headerSection(_ guest: GuestDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        GuestTypeBadge(type: guest.guestType)
                        Text("VMID \(guest.vmid)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if let ip = guest.ipAddress, !ip.isEmpty {
                        Label(ip, systemImage: "network")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                PowerStateBadge(state: guest.powerState)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func updatesSection(_ guest: GuestDetail) -> some View {
        if guest.pendingUpdates > 0 || guest.rebootRequired {
            VStack(alignment: .leading, spacing: 8) {
                Label("Updates", systemImage: "arrow.down.circle")
                    .font(.headline)

                if guest.securityUpdates > 0 {
                    InfoRow(label: "Security updates", value: "\(guest.securityUpdates)", color: .red)
                }
                if guest.pendingUpdates > 0 {
                    InfoRow(label: "Pending updates", value: "\(guest.pendingUpdates)", color: .orange)
                }
                if guest.rebootRequired {
                    InfoRow(label: "Reboot required", value: "Yes", color: .yellow)
                }
            }
        }
    }

    @ViewBuilder
    private func servicesSection(_ services: [GuestService]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Services (\(services.count))", systemImage: "gearshape.2")
                .font(.headline)

            ForEach(services) { service in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(service.name)
                            .font(.subheadline)
                        if let desc = service.description {
                            Text(desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    ServiceStatusBadge(status: service.status)
                }
                .padding(10)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

// MARK: - InfoRow

private struct InfoRow: View {
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(color)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Detail ViewModel

@MainActor
final class GuestDetailViewModel: ObservableObject {
    @Published var guest: GuestDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load(id: StringOrInt) async {
        isLoading = true
        if guest != nil { errorMessage = nil }
        do {
            let resp: APIResponse<GuestDetail> = try await APIClient.shared.request(.guestDetail(id: id))
            guest = resp.data
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }

    func performPowerAction(id: StringOrInt, action: PowerAction) async {
        do {
            try await APIClient.shared.requestVoid(
                .guestPower(id: id),
                body: PowerActionRequest(action: action)
            )
            await load(id: id)
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }
}
