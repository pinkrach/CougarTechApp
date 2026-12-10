import SwiftUI

@main
struct CougarTechApp: App {
    @State private var store = WorkOrderStore()

    var body: some Scene {
        WindowGroup {
            BoardView()
                .environment(store)
                .tint(BYU.royal)
        }
    }
}
