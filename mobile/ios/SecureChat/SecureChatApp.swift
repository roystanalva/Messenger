import SwiftUI

@main
struct SecureChatApp: App {
    @State private var isAuthenticated = false

    var body: some Scene {
        WindowGroup {
            if isAuthenticated {
                ChatListView()
            } else {
                NavigationView {
                    PhoneLoginView()
                }
            }
        }
    }
}
