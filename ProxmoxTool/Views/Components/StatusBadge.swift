import SwiftUI

struct PowerStateBadge: View {
    let state: PowerState

    var body: some View {
        Label(state.rawValue.capitalized, systemImage: icon)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }

    private var icon: String {
        switch state {
        case .running: return "circle.fill"
        case .stopped: return "stop.circle"
        case .unknown: return "questionmark.circle"
        }
    }

    private var color: Color {
        switch state {
        case .running: return .green
        case .stopped: return .secondary
        case .unknown: return .orange
        }
    }
}

struct ServiceStatusBadge: View {
    let status: ServiceStatus

    var body: some View {
        Label(label, systemImage: icon)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }

    private var label: String {
        switch status {
        case .running: return "Running"
        case .failed:  return "Failed"
        case .unknown: return "Unknown"
        }
    }

    private var icon: String {
        switch status {
        case .running: return "checkmark.circle.fill"
        case .failed:  return "xmark.circle.fill"
        case .unknown: return "questionmark.circle"
        }
    }

    private var color: Color {
        switch status {
        case .running: return .green
        case .failed:  return .red
        case .unknown: return .orange
        }
    }
}

struct GuestTypeBadge: View {
    let type: GuestType

    var body: some View {
        Text(type.displayName)
            .font(.caption2)
            .fontWeight(.bold)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .foregroundStyle(type == .vm ? .blue : .purple)
            .background((type == .vm ? Color.blue : Color.purple).opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
