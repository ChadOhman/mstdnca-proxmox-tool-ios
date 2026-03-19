import SwiftUI

struct HostDetailView: View {
    let hostId: StringOrInt
    @StateObject private var viewModel = HostDetailViewModel()

    var body: some View {
        ScrollView {
            if viewModel.isLoading && viewModel.host == nil {
                ProgressView("Loading…")
                    .frame(maxWidth: .infinity, minHeight: 200)
            } else if let error = viewModel.errorMessage, viewModel.host == nil {
                ErrorView(message: error) {
                    Task { await viewModel.load(id: hostId) }
                }
            } else if let host = viewModel.host {
                VStack(alignment: .leading, spacing: 20) {
                    // Status header
                    HStack {
                        Label("Status", systemImage: "circle.fill")
                            .foregroundStyle(host.status.lowercased() == "online" ? .green : .secondary)
                        Spacer()
                        Text(host.status.capitalized)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    // Guest counts
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "Total Guests", value: "\(host.totalGuests)", color: .primary)
                        StatCard(title: "Running", value: "\(host.runningGuests)", color: .green)
                    }

                    // Live metrics (if available)
                    if let cpu = host.cpuUsage {
                        MetricRow(label: "CPU Usage", value: String(format: "%.1f%%", cpu * 100), color: cpu > 0.8 ? .red : cpu > 0.6 ? .orange : .green)
                    }
                    if let mem = host.memoryUsage {
                        MetricRow(label: "Memory Usage", value: String(format: "%.1f%%", mem * 100), color: mem > 0.9 ? .red : mem > 0.7 ? .orange : .green)
                    }
                    if let uptime = host.uptimeSeconds {
                        MetricRow(label: "Uptime", value: formatUptime(uptime), color: .secondary)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(viewModel.host?.name ?? "Host")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await viewModel.load(id: hostId) }
        .task { await viewModel.load(id: hostId) }
    }

    private func formatUptime(_ seconds: Int) -> String {
        let days    = seconds / 86400
        let hours   = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60
        if days > 0    { return "\(days)d \(hours)h" }
        if hours > 0   { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

private struct MetricRow: View {
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold).foregroundStyle(color)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
