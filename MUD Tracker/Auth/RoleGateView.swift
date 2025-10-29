import SwiftUI
import FirebaseAuth
import Combine

struct RoleGateView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if let u = authVM.currentUser {
                MainShellView(currentUser: u)   // ← single entry point for both roles
            } else {
                SignUpView()
            }
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .active, let uid = Auth.auth().currentUser?.uid {
                Task { try? await authVM.loadCurrentUser(uid: uid) }
            }
        }
    }
}

