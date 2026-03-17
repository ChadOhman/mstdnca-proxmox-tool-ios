import SwiftUI

struct PowerActionButton: View {
    let guestName: String
    let currentState: PowerState
    let onAction: (PowerAction) async -> Void

    @State private var showConfirmation = false
    @State private var pendingAction: PowerAction?
    @State private var isLoading = false

    var availableActions: [PowerAction] {
        switch currentState {
        case .running: return [.shutdown, .reboot, .stop]
        case .stopped: return [.start]
        case .unknown: return PowerAction.allCases
        }
    }

    var body: some View {
        Menu {
            ForEach(availableActions, id: \.self) { action in
                Button(role: action.isDestructive ? .destructive : nil) {
                    pendingAction = action
                    showConfirmation = true
                } label: {
                    Label(action.displayName, systemImage: iconFor(action))
                }
            }
        } label: {
            if isLoading {
                ProgressView()
                    .frame(width: 28, height: 28)
            } else {
                Image(systemName: "ellipsis.circle")
                    .font(.title2)
            }
        }
        .confirmationDialog(
            confirmationTitle,
            isPresented: $showConfirmation,
            titleVisibility: .visible
        ) {
            if let action = pendingAction {
                Button(action.displayName, role: action.isDestructive ? .destructive : nil) {
                    Task {
                        isLoading = true
                        await onAction(action)
                        isLoading = false
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        } message: {
            if let action = pendingAction {
                Text("Are you sure you want to \(action.displayName.lowercased()) \(guestName)?")
            }
        }
    }

    private var confirmationTitle: String {
        guard let action = pendingAction else { return "Confirm Action" }
        return "\(action.displayName) \(guestName)"
    }

    private func iconFor(_ action: PowerAction) -> String {
        switch action {
        case .start:    return "play.fill"
        case .shutdown: return "power"
        case .stop:     return "stop.fill"
        case .reboot:   return "arrow.clockwise"
        }
    }
}
