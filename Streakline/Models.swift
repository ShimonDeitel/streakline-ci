import SwiftData
import Foundation

@Model
final class Habit {
    var name: String
    var createdAt: Date
    var completions: [Date]

    init(name: String) {
        self.name = name
        self.createdAt = Date()
        self.completions = []
    }

    var currentStreak: Int {
        let cal = Calendar.current
        let days = Set(completions.map { cal.startOfDay(for: $0) })
        var streak = 0
        var cursor = cal.startOfDay(for: Date())
        while days.contains(cursor) {
            streak += 1
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        return streak
    }

    var completedToday: Bool {
        Calendar.current.isDateInToday(completions.last ?? .distantPast)
    }

    func toggleToday() {
        let cal = Calendar.current
        if completedToday {
            completions.removeAll { cal.isDateInToday($0) }
        } else {
            completions.append(Date())
        }
    }

    func last7DaysSummary() -> String {
        let cal = Calendar.current
        var line = ""
        for offset in stride(from: 6, through: 0, by: -1) {
            let day = cal.date(byAdding: .day, value: -offset, to: Date())!
            let done = completions.contains { cal.isDate($0, inSameDayAs: day) }
            line += done ? "1" : "0"
        }
        return line
    }
}
