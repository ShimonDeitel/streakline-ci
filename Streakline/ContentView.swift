import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.createdAt) private var habits: [Habit]
    @StateObject private var store = StoreManager.shared
    @State private var showAdd = false
    @State private var showPaywall = false
    @State private var showInsight = false
    @State private var insightText = ""
    @State private var loadingInsight = false

    let freeLimit = 3

    var body: some View {
        NavigationStack {
            List {
                ForEach(habits) { habit in
                    HStack {
                        Button {
                            habit.toggleToday()
                            try? context.save()
                        } label: {
                            Image(systemName: habit.completedToday ? "checkmark.circle.fill" : "circle")
                                .font(.title2)
                                .foregroundStyle(habit.completedToday ? .blue : .secondary)
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading) {
                            Text(habit.name).font(.headline)
                            Text("\(habit.currentStreak)-day streak").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        WeekDots(pattern: habit.last7DaysSummary())
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { idx in
                    for i in idx { context.delete(habits[i]) }
                    try? context.save()
                }
            }
            .navigationTitle("Streakline")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        if !store.isPro { showPaywall = true } else { Task { await fetchInsight() } }
                    } label: {
                        Image(systemName: "sparkles")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        if !store.isPro && habits.count >= freeLimit { showPaywall = true } else { showAdd = true }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) { AddHabitView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showInsight) {
                VStack(spacing: 16) {
                    Image(systemName: "sparkles").font(.system(size: 40)).foregroundStyle(.blue)
                    Text("Weekly Insight").font(.title2.bold())
                    if loadingInsight {
                        ProgressView()
                    } else {
                        Text(insightText).multilineTextAlignment(.center).padding()
                    }
                    Spacer()
                }
                .padding()
                .presentationDetents([.medium])
            }
        }
        .tint(.blue)
    }

    func fetchInsight() async {
        showInsight = true
        loadingInsight = true
        let data = habits.map { (name: $0.name, pattern: $0.last7DaysSummary(), streak: $0.currentStreak) }
        insightText = (try? await AIService.weeklyInsight(habits: data)) ?? "Keep going — consistency beats perfection."
        loadingInsight = false
    }
}

struct WeekDots: View {
    let pattern: String
    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(pattern.enumerated()), id: \.offset) { _, c in
                Circle()
                    .fill(c == "1" ? Color.blue : Color.secondary.opacity(0.2))
                    .frame(width: 8, height: 8)
            }
        }
    }
}

struct AddHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Habit name", text: $name)
            }
            .navigationTitle("New Habit")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard !name.isEmpty else { return }
                        context.insert(Habit(name: name))
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = StoreManager.shared

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "sparkles").font(.system(size: 56)).foregroundStyle(.blue)
            Text("Streakline Pro").font(.largeTitle.bold())
            Text("Unlimited habits + AI weekly insights that show you exactly why you're slipping.\n$4.99/month")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Subscribe") {
                Task { await store.purchase(); if store.isPro { dismiss() } }
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            Button("Restore Purchases") { Task { await store.restore() } }
                .font(.footnote)
            Button("Not now") { dismiss() }
                .font(.footnote)
        }
        .padding()
    }
}
