import SwiftUI
import SwiftData

@main
struct StreaklineApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Habit.self])
    }
}
