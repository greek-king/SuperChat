import SwiftUI

struct RootView: View {
    var body: some View {
        ZStack {
            TabView {
                ChatListView()
                    .tabItem { Label("Chats", systemImage: "terminal") }
                MyQRView()
                    .tabItem { Label("My Code", systemImage: "qrcode") }
                ScanView()
                    .tabItem { Label("Add Peer", systemImage: "qrcode.viewfinder") }
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "lock.shield") }
            }
            .tint(Theme.accent)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(Theme.surface)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}
