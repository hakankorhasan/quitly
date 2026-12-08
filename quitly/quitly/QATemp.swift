// TEMPORARY — QA seeding for simulator screenshots. Delete before commit.
import SwiftUI
import SwiftData

enum QATemp {
    static func arg(_ name: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    @MainActor
    static func seed(context: ModelContext, habits: [Habit]) {
        guard ProcessInfo.processInfo.arguments.contains("-qa_seed"), habits.isEmpty else { return }
        let h = Habit(name: NSLocalizedString("default_habit_name", comment: ""), emoji: "drop.fill",
                      streakStart: Calendar.current.date(byAdding: .hour, value: -(Int(arg("-qa_days") ?? "9") ?? 9)*24-(Int(arg("-qa_h") ?? "5") ?? 5), to: Date())!,
                      dailyCostAmount: 0, currencySymbol: arg("-qa_cur") ?? "₺", goalMode: arg("-qa_mode") ?? "less",
                      drinksPerWeek: Double(arg("-qa_dpw") ?? "12") ?? 12, pricePerDrink: Double(arg("-qa_ppd") ?? "150") ?? 150, weeklyLimit: 5)
        h.recomputeDailyCostFromBaseline()
        context.insert(h); try? context.save()
        DrinkLogStore.shared.add(habitId: h.id)
        UserDefaults.standard.set(true, forKey: "setupComplete")
    }
}
