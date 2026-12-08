//
//  DrinkLog.swift
//  quitly
//
//  Drinks logged within the plan ("Drink less" / "Only weekends" modes).
//  Stored in UserDefaults like RelapseStore, so no SwiftData schema change.
//

import Foundation

extension Notification.Name {
    static let drinkLogChanged = Notification.Name("quitly.drinkLogChanged")
}

struct DrinkLogEntry: Codable, Identifiable {
    var id: UUID = UUID()
    var habitId: UUID
    var date: Date
}

final class DrinkLogStore {
    static let shared = DrinkLogStore()
    private let key = "quitly_drink_logs"

    func add(habitId: UUID, date: Date = Date()) {
        var all = allEntries()
        all.append(DrinkLogEntry(habitId: habitId, date: date))
        persist(all)
    }

    /// Removes the most recent entry for the habit (undo).
    @discardableResult
    func removeLast(habitId: UUID) -> Bool {
        var all = allEntries()
        guard let idx = all.indices
            .filter({ all[$0].habitId == habitId })
            .max(by: { all[$0].date < all[$1].date }) else { return false }
        all.remove(at: idx)
        persist(all)
        return true
    }

    func entries(for habitId: UUID) -> [DrinkLogEntry] {
        allEntries().filter { $0.habitId == habitId }
    }

    func count(for habitId: UUID, from start: Date, to end: Date) -> Int {
        entries(for: habitId).filter { $0.date >= start && $0.date < end }.count
    }

    func removeAll(habitId: UUID) {
        persist(allEntries().filter { $0.habitId != habitId })
    }

    // MARK: - Private

    private func allEntries() -> [DrinkLogEntry] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let entries = try? JSONDecoder().decode([DrinkLogEntry].self, from: data)
        else { return [] }
        return entries
    }

    private func persist(_ entries: [DrinkLogEntry]) {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
        NotificationCenter.default.post(name: .drinkLogChanged, object: nil)
    }
}
