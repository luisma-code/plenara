import Foundation

func date(_ y:Int, _ m:Int, _ d:Int) -> Date {
    cal.date(from: DateComponents(year:y,month:m,day:d))!
}
let today = date(2026,12,31)
let jan = Birthday(date(2018,1,1))
precondition(jan.age(today) == 8)
precondition(jan.age(today.plus(1)) == 9)
precondition(jan.next(today) == today.plus(1))
precondition(jan.next(today.plus(1)) == today.plus(1))
let leap = Birthday(date(2020,2,29))
precondition(leap.next(today) == date(2027,3,1))
precondition(leap.next(date(2028,1,1)) == date(2028,2,29))
precondition(Birthday(today,knownYear:false).age(today) == nil)
let child = Relative(name:"Joe",birthday:jan)
var p = Person(name:"Jo",family:[child],visits:[Visit(date:today.plus(-29)),Visit(date:today.plus(-30))])
precondition(p.due == today.plus(-1))
precondition([p].occasions(today).first?.title == "Joe turns 9")
precondition([p].occasions(today).first?.owner == p.id)
p.postponed = today.plus(2)
precondition(p.due == today.plus(2))
let data = try JSONEncoder().encode([p])
let restored = try JSONDecoder().decode([Person].self,from:data)
precondition(restored == [p])
print("Calendar, ages, check-ins and storage passed")
