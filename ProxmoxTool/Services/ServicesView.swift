import SwiftUI

struct ServicesView: View {
    @StateObject private var viewModel = ServicesViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.serviceGroups.isEmpty {
                ProgressView("Loading services…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.errorMessage, viewModel.serviceGroups.isEmpty {
                ErrorView(message: error) {
                    Task { await viewModel.load() }
                }
            } else if viewModel.serviceGroups.isEmpty {
                ContentUnavailableView(
                    "No Services",
                    systemImage: "gearshape.2",
                    description: Text("No monitored services found.")
                )
            } else {
                List {
                    if viewModel.failedCount > 0 {
                        Section {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                Text("\(viewModel.failedCount) service(s) are failing")
                                    .foregroundStyle(.red)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    ForEach(viewModel.serviceGroups) { group in
                        Section(header: Text(group.guestName).font(.subheadline)) {
                            ForEach(group.services) { service in
                                ServiceRow(service: service)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Services")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await viewModel.load() }
        .task { await viewModel.load() }
    }
}

private struct ServiceRow: View {
    let service: ServiceItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(service.name)
                    .font(.subheadline)
                    .foregroundStyle(service.status == .failed ? .red : .primary)
                if let desc = service.description, !desc.isEmpty {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            ServiceStatusBadge(status: service.status)
        }
        .padding(.vertical, 2)
    }
}
