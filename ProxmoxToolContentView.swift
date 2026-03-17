import SwiftUI

struct ContentView: View {
    @State private var serverURL = ""
    @State private var username = ""
    @State private var password = ""
    @State private var isConnected = false
    @State private var nodes: [ProxmoxNode] = []
    @State private var vms: [ProxmoxVM] = []
    @State private var containers: [ProxmoxContainer] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationSplitView {
            // Sidebar for iPhone, main content for iPad
            VStack(alignment: .leading, spacing: 16) {
                if !isConnected {
                    connectionView
                } else {
                    connectedView
                }
            }
            .padding()
            .navigationTitle("Proxmox Tool")
        } detail: {
            if isConnected {
                detailView
            } else {
                Text("Connect to Proxmox server to get started")
                    .foregroundColor(.secondary)
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }
    
    @ViewBuilder
    private var connectionView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Connect to Proxmox Server")
                .font(.title2)
                .fontWeight(.semibold)
            
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Server URL")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("https://your-proxmox-server.com", text: $serverURL)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Username")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("username@pam", text: $username)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Password")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                }
            }
            
            Button(action: connect) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                    Text(isLoading ? "Connecting..." : "Connect")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(serverURL.isEmpty || username.isEmpty || password.isEmpty || isLoading)
        }
    }
    
    @ViewBuilder
    private var connectedView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Connected to")
                    .foregroundColor(.secondary)
                Text(serverURL)
                    .fontWeight(.medium)
                Spacer()
                Button("Disconnect") {
                    disconnect()
                }
                .buttonStyle(.bordered)
            }
            
            // Quick stats
            if !nodes.isEmpty || !vms.isEmpty || !containers.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    StatCard(title: "Nodes", value: "\(nodes.count)", color: .blue)
                    StatCard(title: "VMs", value: "\(vms.count)", color: .green)
                    StatCard(title: "Containers", value: "\(containers.count)", color: .orange)
                }
            }
            
            // Navigation items
            NavigationLink("Nodes", destination: NodesListView(nodes: nodes))
            NavigationLink("Virtual Machines", destination: VMsListView(vms: vms))
            NavigationLink("Containers", destination: ContainersListView(containers: containers))
            
            Spacer()
        }
    }
    
    @ViewBuilder
    private var detailView: some View {
        VStack {
            Text("Proxmox Dashboard")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Select an item from the sidebar to view details")
                .foregroundColor(.secondary)
        }
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.large)
    }
    
    private func connect() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                let success = try await ProxmoxAPI.shared.connect(
                    serverURL: serverURL,
                    username: username,
                    password: password
                )
                
                if success {
                    await MainActor.run {
                        isConnected = true
                        loadData()
                    }
                } else {
                    await MainActor.run {
                        errorMessage = "Failed to connect to Proxmox server"
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
            
            await MainActor.run {
                isLoading = false
            }
        }
    }
    
    private func disconnect() {
        isConnected = false
        nodes.removeAll()
        vms.removeAll()
        containers.removeAll()
        ProxmoxAPI.shared.disconnect()
    }
    
    private func loadData() {
        Task {
            do {
                let fetchedNodes = try await ProxmoxAPI.shared.getNodes()
                let fetchedVMs = try await ProxmoxAPI.shared.getVMs()
                let fetchedContainers = try await ProxmoxAPI.shared.getContainers()
                
                await MainActor.run {
                    nodes = fetchedNodes
                    vms = fetchedVMs
                    containers = fetchedContainers
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to load data: \(error.localizedDescription)"
                }
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    ContentView()
}