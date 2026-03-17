import SwiftUI

struct GuestsListView: View {
    @StateObject private var viewModel = GuestsViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.guests.isEmpty {
                ProgressView("Loading guests…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.errorMessage, viewModel.guests.isEmpty {
                ErrorView(message: error) {
                    Task { await viewModel.load() }
                }
            } else {
                List {
                    // Power state filter chips
                    if !viewModel.guests.isEmpty {
                        Section {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    FilterChip(label: "All", isSelected: viewModel.selectedPowerState == nil) {
                                        viewModel.selectedPowerState = nil
                                        Task { await viewModel.search() }
                                    }
                                    FilterChip(label: "Running", isSelected: viewModel.selectedPowerState == .running) {
                                        viewModel.selectedPowerState = .running
                                        Task { await viewModel.search() }
                                    }
                                    FilterChip(label: "Stopped", isSelected: viewModel.selectedPowerState == .stopped) {
                                        viewModel.selectedPowerState = .stopped
                                        Task { await viewModel.search() }
                                    }
                                }
                                .padding(.horizontal, 4)
                            }
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            .listRowSeparator(.hidden)
                        }
                    }

                    ForEach(viewModel.guests) { guest in
                        NavigationLink {
                            GuestDetailView(guestId: guest.id)
                        } label: {
                            GuestRow(guest: guest)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Guests")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $viewModel.searchText, prompt: "Search guests")
        .onSubmit(of: .search) { Task { await viewModel.search() } }
        .onChange(of: viewModel.searchText) { old, new in
            if new.isEmpty && !old.isEmpty {
                Task { await viewModel.search() }
            }
        }
        .refreshable { await viewModel.refresh() }
        .task { await viewModel.load() }
    }
}

// MARK: - Guest row

private struct GuestRow: View {
    let guest: GuestListItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(guest.name)
                    .font(.headline)
                Spacer()
                PowerStateBadge(state: guest.powerState)
            }

            HStack(spacing: 8) {
                GuestTypeBadge(type: guest.guestType)
                Text("VMID \(guest.vmid)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let ip = guest.ipAddress, !ip.isEmpty {
                    Text(ip)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if guest.pendingUpdates > 0 || guest.rebootRequired {
                HStack(spacing: 8) {
                    if guest.securityUpdates > 0 {
                        Label("\(guest.securityUpdates) security", systemImage: "exclamationmark.shield.fill")
                            .font(.caption2)
                            .foregroundStyle(.red)
                    } else if guest.pendingUpdates > 0 {
                        Label("\(guest.pendingUpdates) updates", systemImage: "arrow.down.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    if guest.rebootRequired {
                        Label("Reboot required", systemImage: "arrow.clockwise.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Filter chip

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? .white : .primary)
                .background(isSelected ? Color.accentColor : Color(.systemGray5))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
