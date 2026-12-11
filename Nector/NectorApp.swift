import SwiftUI

@main
struct NectorApp: App {
    @StateObject private var auth = Auth()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(auth).tint(.green)
        }
    }
}

struct MainTabs: View {
    @StateObject private var store: Store
    init(uid: String) { _store = StateObject(wrappedValue: Store(uid: uid)) }
    var body: some View {
        TabView(selection: $store.tab) {
            LearnView().tabItem { Label("Learn", systemImage: "book") }.tag(0)
            NavigationStack { QuizView(title: "Full Test", qs: AppData.questions, full: true) }
                .tabItem { Label("Quiz", systemImage: "checkmark.circle") }.tag(1)
            CalcView().tabItem { Label("Calculator", systemImage: "function") }.tag(2)
            TradeView().tabItem { Label("Trade", systemImage: "chart.line.uptrend.xyaxis") }.tag(3)
            ProfileView().tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(4)
        }
        .environmentObject(store)
    }
}
