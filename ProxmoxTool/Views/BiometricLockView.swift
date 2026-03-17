import SwiftUI

struct BiometricLockView: View {
    @EnvironmentObject var session: SessionManager
    @State private var isUnlocking = false
    @State private var errorMessage: String?

    private var biometryLabel: String {
        switch BiometricManager.shared.biometryType {
        case .faceID:   return "Face ID"
        case .touchID:  return "Touch ID"
        default:        return "Biometrics"
        }
    }

    private var biometryIcon: String {
        switch BiometricManager.shared.biometryType {
        case .faceID:  return "faceid"
        case .touchID: return "touchid"
        default:       return "lock.fill"
        }
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: biometryIcon)
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            VStack(spacing: 8) {
                Text("Proxmox Tool is Locked")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Authenticate with \(biometryLabel) to continue.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let error = errorMessage {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                unlock()
            } label: {
                Label("Unlock with \(biometryLabel)", systemImage: biometryIcon)
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isUnlocking)

            Button("Sign Out") {
                session.logout()
            }
            .foregroundStyle(.secondary)
            .font(.callout)

            Spacer()
        }
        .padding()
        .onAppear { unlock() }
    }

    private func unlock() {
        isUnlocking = true
        errorMessage = nil
        Task {
            await session.unlock()
            isUnlocking = false
            if session.authState != .active {
                errorMessage = "Authentication failed. Please try again."
            }
        }
    }
}
