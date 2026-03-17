import SwiftUI

struct ContentView: View {
    @EnvironmentObject var session: SessionManager
    @Environment(\.scenePhase) var scenePhase

    var body: some View {
        Group {
            switch session.authState {
            case .loggedOut:
                LoginView()
            case .locked:
                BiometricLockView()
            case .active:
                MainAppView()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                session.onAppForeground()
            }
        }
    }
}
