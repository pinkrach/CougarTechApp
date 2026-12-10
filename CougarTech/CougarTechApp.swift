import SwiftUI

@main
struct CougarTechApp: App {
    @State private var store = WorkOrderStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(BYU.royal)
        }
    }
}

/// Login screen until someone is signed in, then the Board.
struct RootView: View {
    @Environment(WorkOrderStore.self) private var store

    var body: some View {
        Group {
            if store.me != nil {
                BoardView()
            } else if store.restoring {
                ZStack {
                    BYU.navy.ignoresSafeArea()
                    ProgressView().tint(.white)
                }
            } else {
                LoginView()
            }
        }
        .task { await store.restoreSession() }
    }
}
