import Foundation

let cal = Calendar(identifier: .gregorian)
extension Date {
    var day: Date { cal.startOfDay(for: self) }
    func plus(_ days: Int) -> Date { cal.date(byAdding: .day, value: days, to: day)! }
    func distanceFrom(_ date: Date) -> Int { cal.dateComponents([.day], from: date.day, to: day).day! }
    var label: String { formatted(.dateTime.month(.abbreviated).day()) }
}

struct Birthday: Codable, Hashable {
    var month: Int
    var day: Int
    var year: Int?
    init(_ date: Date, knownYear: Bool = true) {
        month = cal.component(.month, from: date)
        day = cal.component(.day, from: date)
        year = knownYear ? cal.component(.year, from: date) : nil
    }
    func inYear(_ y: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: month, day: day))!
    }
    func next(_ today: Date) -> Date {
        let y = cal.component(.year, from: today)
        return inYear(y) < today.day ? inYear(y+1) : inYear(y)
    }
    func age(_ today: Date) -> Int? {
        guard let year else { return nil }
        let y = cal.component(.year, from: today)
        return y - year - (inYear(y) > today.day ? 1 : 0)
    }
    var label: String { inYear(year ?? 2000).label + (year.map { ", \($0)" } ?? "") }
}
struct Relative: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    var role = "Child"
    var birthday: Birthday?
    var approximateAge: Int?
    var recorded = Date.now
    func age(_ now: Date) -> String {
        if let age = birthday?.age(now) { return age == 0 ? "Under 1" : "Age \(age)" }
        if let approximateAge {
            return "About \(approximateAge + max(0, cal.dateComponents([.year], from: recorded, to: now).year ?? 0))"
        }
        return ""
    }
}
struct Visit: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date.now
    var note = ""
}
struct Person: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    var phone = ""
    var city = ""
    var photo: Data?
    var birthday: Birthday?
    var family = [Relative]()
    var details = ""
    var visits = [Visit]()
    var interval = 28
    var postponed: Date?
    var added = Date.now
    var last: Date? { visits.map(\.date).max() }
    var due: Date { postponed ?? last?.plus(interval) ?? added.day }
    var first: String { String(name.split(separator: " ").first ?? "") }
    var prompt: String { visits.sorted { $0.date > $1.date }.first { !$0.note.isEmpty }?.note ?? details }
    var phoneNumber: String { phone.filter { $0.isNumber || $0 == "+" } }
    func when(_ today: Date) -> String {
        guard let last else { return "First check-in" }
        let days = today.distanceFrom(last)
        switch days {
        case ...0: return "Caught up today"
        case 1: return "Caught up yesterday"
        default: return "\(days) days since you caught up"
        }
    }
    func dates(_ today: Date) -> [Occasion] {
        var items = [Occasion]()
        if let birthday { items.append(Occasion(owner: id, id: id, name: name, birthday: birthday, today: today)) }
        for member in family {
            if let b = member.birthday {
                items.append(Occasion(owner: id, id: member.id, name: member.name, birthday: b, today: today))
            }
        }
        return items
    }
}
struct Occasion: Identifiable {
    let owner: UUID
    let id: UUID
    let name: String
    let birthday: Birthday
    let today: Date
    var date: Date { birthday.next(today) }
    var title: String {
        if let age = birthday.age(date), age > 0 { return "\(name) turns \(age)" }
        return "\(name)’s birthday"
    }
}
extension Array where Element == Person {
    func occasions(_ today: Date) -> [Occasion] {
        flatMap { $0.dates(today) }.sorted { $0.date < $1.date }
    }
    func queue(_ today: Date) -> [Person] {
        sorted { a,b in
            func priority(_ p: Person) -> Date {
                let soon = p.dates(today).map(\.date).min()
                return Swift.min(p.due, soon ?? .distantFuture)
            }
            return priority(a) < priority(b)
        }
    }
}
