import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = MatchViewModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ScheduleView()
                .environmentObject(viewModel)
                .tabItem { Label("日程", systemImage: "calendar") }
                .tag(0)

            StandingsView()
                .tabItem { Label("积分榜", systemImage: "list.number") }
                .tag(1)

            PlayerView()
                .tabItem { Label("球员", systemImage: "person.2") }
                .tag(2)
        }
        .accentColor(Color(red: 0.86, green: 0.11, blue: 0.18))
        .task { await viewModel.fetchMatches() }
    }
}
