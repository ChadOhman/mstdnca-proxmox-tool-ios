import SwiftUI

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if viewModel.isLoading && viewModel.summary == nil {
                    ProgressView("Loading dashboard…")
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else if let error = viewModel.errorMessage, viewModel.summary == nil {
                    ErrorView(message: error) {
                        Task { await viewModel.load() }
                    }
                } else if let summary = viewModel.summary {
                    summaryGrid(summary)

                    if !viewModel.alerts.isEmpty {
                        alertsSection
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await viewModel.refresh() }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private func summaryGrid(_ s: DashboardSummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Guests overview
            SectionHeader(title: "Guests", systemImage: "server.rack")
            LazyVGrid(columns: gridColumns, spacing: 12) {
                StatCard(title: "Total", value: "\(s.totalGuests)", color: .primary, systemImage: "square.stack.3d.up")
                StatCard(title: "Running", value: "\(s.guestsRunning)", color: .green, systemImage: "play.fill")
                StatCard(title: "Stopped", value: "\(s.guestsStopped)", color: .secondary, systemImage: "stop.fill")
                StatCard(title: "VMs", value: "\(s.vms)", color: .blue, systemImage: "desktopcomputer")
                StatCard(title: "Containers", value: "\(s.containers)", color: .purple, systemImage: "shippingbox")
                StatCard(title: "Hosts", value: "\(s.totalHosts)", color: .orange, systemImage: "cpu")
            }

            // Updates
            SectionHeader(title: "Updates", systemImage: "arrow.down.circle")
            LazyVGrid(columns: gridColumns, spacing: 12) {
                StatCard(title: "Pending", value: "\(s.totalUpdates)", color: s.totalUpdates > 0 ? .orange : .secondary)
                StatCard(title: "Security", value: "\(s.securityUpdates)", color: s.securityUpdates > 0 ? .red : .secondary, systemImage: s.securityUpdates > 0 ? "exclamationmark.shield.fill" : nil)
                StatCard(title: "Reboot Req.", value: "\(s.rebootRequired)", color: s.rebootRequired > 0 ? .yellow : .secondary)
            }

            // Services
            SectionHeader(title: "Services", systemImage: "gearshape.2")
            LazyVGrid(columns: gridColumns, spacing: 12) {
                StatCard(title: "Total", value: "\(s.totalServices)", color: .primary)
                StatCard(title: "Running", value: "\(s.servicesRunning)", color: .green)
                StatCard(title: "Failed", value: "\(s.servicesFailed)", color: s.servicesFailed > 0 ? .red : .secondary, systemImage: s.servicesFailed > 0 ? "xmark.circle.fill" : nil)
            }
        }
    }

    @ViewBuilder
    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Alerts", systemImage: "bell.badge.fill")

            ForEach(viewModel.alerts) { alert in
                AlertRow(alert: alert)
            }
        }
    }

    private var gridColumns: [GridItem] {
        [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
    }
}

// MARK: - Supporting views

private struct SectionHeader: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundStyle(.primary)
    }
}

private struct AlertRow: View {
    let alert: DashboardAlert

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconFor(severity: alert.severity))
                .foregroundStyle(colorFor(severity: alert.severity))
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text(alert.message)
                    .font(.subheadline)
                Text(alert.type.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func iconFor(severity: String) -> String {
        switch severity.lowercased() {
        case "critical", "error": return "exclamationmark.triangle.fill"
        case "warning":           return "exclamationmark.circle.fill"
        default:                  return "info.circle.fill"
        }
    }

    private func colorFor(severity: String) -> Color {
        switch severity.lowercased() {
        case "critical", "error": return .red
        case "warning":           return .orange
        default:                  return .blue
        }
    }
}

struct ErrorView: View {
    let message: String
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry", action: retryAction)
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .padding()
    }
}
