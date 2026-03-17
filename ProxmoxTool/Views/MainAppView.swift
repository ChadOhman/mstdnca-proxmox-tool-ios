import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard  = "Dashboard"
    case guests     = "Guests"
    case hosts      = "Hosts"
    case services   = "Services"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .dashboard: return "chart.bar.fill"
        case .guests:    return "server.rack"
        case .hosts:     return "desktopcomputer"
        case .services:  return "gearshape.2.fill"
        }
    }
}

struct MainAppView: View {
    @EnvironmentObject var session: SessionManager
    @State private var selectedItem: SidebarItem? = .dashboard

    var visibleItems: [SidebarItem] {
        SidebarItem.allCases.filter { item in
            if item == .hosts { return session.canViewHosts }
            return true
        }
    }

    var body: some View {
        NavigationSplitView {
            List(visibleItems, selection: $selectedItem) { item in
                Label(item.rawValue, systemImage: item.systemImage)
                    .tag(item)
            }
            .navigationTitle("Proxmox Tool")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    userMenu
                }
            }
        } detail: {
            switch selectedItem ?? .dashboard {
            case .dashboard: DashboardView()
            case .guests:    GuestsListView()
            case .hosts:     HostsListView()
            case .services:  ServicesView()
            }
        }
    }

    @ViewBuilder
    private var userMenu: some View {
        Menu {
            VStack {
                if let user = session.user {
                    Text(user.displayName)
                        .font(.headline)
                    Text(user.role.rawValue.capitalized)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            Button(role: .destructive) {
                session.logout()
            } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
        } label: {
            Image(systemName: "person.circle")
        }
    }
}
