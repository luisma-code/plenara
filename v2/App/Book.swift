import SwiftUI
import UserNotifications

@MainActor final class Book: ObservableObject {
    @Published private(set) var people = [Person]()
    @Published var error: String?
    @Published var reminders = false
    private var failed = false
    private var revision = 0
    private let file: URL
    private let center = UNUserNotificationCenter.current()
    init() {
        var filename = "PlenaraV2.json"
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("preview-test") {
            filename = "ui-check.json"
        }
        #endif
        file = URL.applicationSupportDirectory.appending(path: filename)
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("reset-test") && filename == "ui-check.json" {
            try? FileManager.default.removeItem(at: file)
        }
        #endif
        reminders = UserDefaults.standard.bool(forKey: "V2alerts")
        if FileManager.default.fileExists(atPath: file.path) {
            do { people = try JSONDecoder().decode([Person].self, from: Data(contentsOf: file)) }
            catch { failed = true; self.error = "Couldn’t read your saved people. The file is untouched. Editing is paused." }
        }
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("sample-test") && filename == "ui-check.json" {
            people = [
                Person(name: "Maya Chen", phone: "2025550101", city: "Portland", family: [
                    Relative(name: "Leo", birthday: Birthday(cal.date(byAdding: .year, value: -6, to: Date.now.plus(3))!)),
                    Relative(name: "June", approximateAge: 7)
                ], visits: [Visit(date: Date.now.plus(-37), note: "Ask how Leo’s first week at his new school went.")]),
                Person(name: "Daniel Reed", city: "Austin", birthday: Birthday(.now.plus(6), knownYear: false), visits: [Visit(date: .now.plus(-16))], interval: 14),
                Person(name: "Sofia Flores", city: "Seattle", visits: [Visit(date: .now.plus(-7))])
            ]
        }
        #endif
    }
    func save(_ person: Person, remove: Bool = false) -> Bool {
        guard !failed else { error = "Couldn’t open your saved data. Editing is paused."; return false }
        var copy = people.filter { $0.id != person.id }
        if !remove { copy.append(person) }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(copy).write(to: file, options: [.atomic, .completeFileProtection])
            people = copy
            refresh()
            return true
        } catch { self.error = "Couldn’t save your changes. Check available storage and try again."; return false }
    }
    func setReminders(_ enabled: Bool) async {
        if enabled {
            do {
                guard try await center.requestAuthorization(options: [.alert,.sound]) else {
                    error = "Allow notifications for Plenara in Settings to get reminders."
                    return
                }
            } catch { self.error = "Couldn’t enable notifications."; return }
        }
        reminders = enabled
        UserDefaults.standard.set(enabled, forKey: "V2alerts")
        refresh()
    }
    func refresh() {
        revision += 1
        let current = revision
        Task {
            let old = await center.pendingNotificationRequests()
            guard current == revision else { return }
            center.removePendingNotificationRequests(withIdentifiers: old.map(\.identifier).filter { $0.hasPrefix("v2.") })
            guard reminders else { return }
            let today = Date.now.day
            let earliest = cal.component(.hour, from: .now) < 10 ? today : today.plus(1)
            var days = Set(people.map { max(earliest,$0.due) })
            let birthdays = Set(people.occasions(today).map(\.date))
            days.formUnion(birthdays)
            for day in days.sorted().prefix(60) {
                guard current == revision else { return }
                var parts = Calendar.current.dateComponents([.year,.month,.day], from: day)
                parts.hour = 10
                guard let fire = Calendar.current.date(from: parts), fire > .now else { continue }
                let content = UNMutableNotificationContent()
                content.title = birthdays.contains(day) ? "A birthday today" : "Time to catch up?"
                content.body = "Open Plenara to see who’s up today."
                content.sound = .default
                let request = UNNotificationRequest(identifier: "v2.\(day.timeIntervalSince1970)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
                do { try await center.add(request) }
                catch { self.error = "Couldn’t schedule all reminders."; return }
            }
        }
    }
}
