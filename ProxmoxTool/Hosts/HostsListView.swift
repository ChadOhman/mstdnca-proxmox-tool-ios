import SwiftUI

struct HostsListView: View {
    @StateObject private var viewModel = HostsViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.hosts.isEmpty {
                ProgressView("Loading hosts…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.errorMessage, viewModel.hosts.isEmpty {
                ErrorView(message: error) {
                    Task { await viewModel.load() }
                }
            } else {
                List(viewModel.hosts) { host in
                    NavigationLink {
                        HostDetailView(hostId: host.id)
                    } label: {
                        HostRow(host: host)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Hosts")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await viewModel.load() }
        .task { await viewModel.load() }
    }
}

private struct HostRow: View {
    let host: HostListItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(host.name)
                    .font(.headline)
                Spacer()
                Circle()
                    .fill(host.status.lowercased() == "online" ? Color.green : Color.secondary)
                    .frame(width: 10, height: 10)
            }
            HStack(spacing: 12) {
                Label("\(host.totalGuests) total", systemImage: "server.rack")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Label("\(host.runningGuests) running", systemImage: "play.circle")
                    .font(.caption)
                    .foregroundStyle(host.runningGuests > 0 ? .green : .secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
