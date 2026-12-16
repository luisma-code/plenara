import SwiftUI

let ink = Color(red: 0.07, green: 0.19, blue: 0.26)
let sea = Color(red: 0.03, green: 0.39, blue: 0.4)
let clay = Color(red: 0.72, green: 0.25, blue: 0.15)
let paper = Color(red: 0.98, green: 0.966, blue: 0.93)
extension View {
    func card() -> some View {
        background(.white, in: RoundedRectangle(cornerRadius: 24))
            .shadow(color: ink.opacity(0.06), radius: 12, y: 5)
    }
    func headlineStyle() -> some View {
        font(.system(.title2, design: .serif, weight: .bold)).foregroundStyle(ink)
    }
}
struct Action: ButtonStyle {
    var primary = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity).padding(.vertical,14)
            .foregroundStyle(primary ? .white : sea)
            .background(primary ? sea : sea.opacity(0.09), in: Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
struct Portrait: View {
    let p: Person
    var size: CGFloat = 52
    var body: some View {
        Group {
            if let data = p.photo, let photo = UIImage(data: data) {
                Image(uiImage: photo).resizable().scaledToFill()
            } else {
                let colors = [Color(red:1,green:0.81,blue:0.67), Color(red:0.73,green:0.87,blue:0.84), Color(red:0.86,green:0.81,blue:0.93),Color(red:1,green:0.89,blue:0.63)]
                colors[Int(p.name.utf8.first ?? 0) % colors.count].overlay {
                    Text(p.name.split(separator:" ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased())
                        .font(.system(size:size*0.37,weight:.semibold,design:.serif)).foregroundStyle(ink)
                }
            }
        }.frame(width:size,height:size).clipShape(Circle())
    }
}
enum Sheet: Identifiable {
    case add, contact, edit(Person), visit(Person, Visit), settings
    var id: String { String(describing: Mirror(reflecting:self).children.first?.label ?? String(describing:self)) }
}
@main struct Plenara: App {
    @StateObject private var book = Book()
    @Environment(\.scenePhase) var phase
    @State private var today = Date.now.day
    var body: some Scene {
        WindowGroup {
            TabView {
                Home(page:0).tabItem { Label("Today",systemImage:"sun.max.fill") }
                Home(page:1).tabItem { Label("People",systemImage:"person.2.fill") }
                Home(page:2).tabItem { Label("Birthdays",systemImage:"birthday.cake.fill") }
            }.environmentObject(book).environment(\.today,today)
                .preferredColorScheme(.light).tint(sea)
                .onChange(of: phase) { _, value in
                    if value == .active { today = Date.now.day; book.refresh() }
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = Date.now.day; book.refresh() }
        }
    }
}
private struct TodayKey: EnvironmentKey { static let defaultValue = Date.now.day }
extension EnvironmentValues {
    var today: Date {
        get { self[TodayKey.self] }
        set { self[TodayKey.self] = newValue }
    }
}
struct Home: View {
    let page: Int
    @EnvironmentObject var book: Book
    @Environment(\.today) var today
    @State private var sheet: Sheet?
    @State private var search = ""
    @State private var path = [UUID]()
    var body: some View {
        NavigationStack(path:$path) {
            ScrollView {
                VStack(alignment:.leading,spacing:20) {
                    HStack {
                        VStack(alignment:.leading,spacing:4) {
                            Text(today.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                                .font(.caption.bold()).tracking(1.4).foregroundStyle(clay)
                            Text(["Today","People","Birthdays"][page]).font(.system(.largeTitle, design:.serif,weight:.bold))
                        }
                        Spacer()
                        Button { sheet = .settings } label: {
                            Image(systemName:book.reminders ? "bell.fill" : "bell").frame(width:44,height:44).background(.white,in:Circle())
                        }.accessibilityLabel("Reminders")
                        Button { sheet = .add } label: {
                            Image(systemName:"plus").bold().frame(width:44,height:44).background(ink,in:Circle()).foregroundStyle(.white)
                        }.accessibilityLabel("Add person")
                    }.padding(.top,10)
                    if book.people.isEmpty { welcome }
                    else if page == 0 { feed }
                    else if page == 1 {
                        HStack {
                            Image(systemName:"magnifyingglass")
                            TextField("Search people or family",text:$search)
                            if !search.isEmpty { Button { search = "" } label: { Image(systemName:"xmark.circle.fill") } }
                        }.padding().card()
                        let matches = book.people.filter { p in search.isEmpty || ([p.name,p.city] + p.family.map(\.name)).contains { $0.localizedCaseInsensitiveContains(search) } }
                        if matches.isEmpty { Text("No matches") }
                        forPeople(matches.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
                    } else {
                        let dates = book.people.occasions(today)
                        if dates.isEmpty {
                            Text("Add a birthday").headlineStyle()
                            Text("Pick a person and tap Edit. You can leave the year blank.")
                            forPeople(book.people)
                        } else { occasions(dates) }
                    }
                }.frame(maxWidth:560,alignment:.leading).padding(.horizontal,20).padding(.bottom,32)
            }.frame(maxWidth:.infinity).background(paper).foregroundStyle(ink).toolbar(.hidden,for:.navigationBar)
            .navigationDestination(for:UUID.self) { id in Profile(id:id,sheet:$sheet) }
        }
        .sheet(item:$sheet) { item in
            Group {
                switch item {
                case .add: AddPerson(sheet:$sheet)
                case .contact: PickerView { person in sheet = person.map { .edit($0) } }
                case .edit(let p): Editor(p:p)
                case .visit(let p,let visit): LogVisit(p:p,visit:visit)
                case .settings: Settings()
                }
            }.saveAlert(book)
        }.saveAlert(book,active:sheet == nil)
    }
    var coast: some View { Image("Coast").resizable().scaledToFit().accessibilityHidden(true) }
    var welcome: some View {
        VStack(spacing:0) {
            coast
            VStack(alignment:.leading,spacing:16) {
                Text("Who’s on your mind?").font(.system(.title, design:.serif,weight:.bold))
                Text("Start with someone you miss. Pick how often you’d like to catch up and save a thought for next time.").lineSpacing(3)
                Button { sheet = .contact } label: { Label("Choose from Contacts",systemImage:"person.crop.circle") }.buttonStyle(Action())
                Button { sheet = .edit(Person()) } label: { Text("Add by hand") }.buttonStyle(Action(primary:false))
            }.padding(22)
        }.background(.white).clipShape(RoundedRectangle(cornerRadius:26)).card()
    }
    @ViewBuilder var feed: some View {
        let list = book.people.queue(today)
        let due = list.filter { $0.due <= today }
        let dates = book.people.occasions(today).filter { $0.date <= today.plus(14) }
        if let p = due.first {
            VStack(spacing:0) {
                NavigationLink(value:p.id) {
                    VStack(alignment:.leading,spacing:0) {
                        coast
                        VStack(alignment:.leading,spacing:9) {
                            HStack {
                                Portrait(p:p,size:72).overlay(Circle().stroke(.white,lineWidth:4))
                                Spacer()
                                Image(systemName:"chevron.right").padding(.top,32).foregroundStyle(ink.opacity(0.74))
                            }.padding(.top,-34)
                            Text(p.name).font(.system(.title,design:.serif,weight:.bold))
                            Text([p.city,p.when(today)].filter { !$0.isEmpty }.joined(separator:"  ·  ")).font(.subheadline).foregroundStyle(sea)
                            if !p.prompt.isEmpty { Text(p.prompt).lineLimit(3).fixedSize(horizontal:false,vertical:true).multilineTextAlignment(.leading).padding(.top,4) }
                        }.padding(.horizontal,20)
                    }
                }.buttonStyle(.plain).lineLimit(nil)
                Reach(p:p).padding(.horizontal,20).padding(.top,16)
                HStack {
                    Button("We caught up") { sheet = .visit(p,Visit()) }.bold()
                    Spacer()
                    Button("Tomorrow") { var copy=p; copy.postponed=today.plus(1); _ = book.save(copy) }
                }.font(.subheadline).foregroundStyle(sea).padding(20)
            }.background(.white).clipShape(RoundedRectangle(cornerRadius:26)).card()
        } else if let p = list.first {
            VStack(alignment:.leading,spacing:0) {
                coast
                Text("You’re all caught up.").headlineStyle().padding([.horizontal,.top])
                let next = list.min { $0.due < $1.due } ?? p
                Text("Next check-in with \(next.name) on \(next.due.label).").padding()
            }.background(.white).clipShape(RoundedRectangle(cornerRadius:26)).card()
        }
        if !dates.isEmpty { Text("Birthdays coming up").headlineStyle(); occasions(dates) }
        if due.count > 1 { Text("Also on your list").headlineStyle(); forPeople(Array(due.dropFirst())) }
        if !book.reminders {
            Button { sheet = .settings } label: { Label("Set up reminders",systemImage:"bell") }.foregroundStyle(sea)
        }
    }
    func forPeople(_ people:[Person]) -> some View {
        ForEach(people) { p in
            NavigationLink(value:p.id) {
                HStack(spacing:14) {
                    Portrait(p:p)
                    VStack(alignment:.leading,spacing:4) {
                        Text(p.name).font(.headline)
                        Text(p.when(today)).font(.subheadline).foregroundStyle(ink.opacity(0.74))
                    }
                    Spacer()
                    Image(systemName:"chevron.right").font(.caption)
                }.padding().card()
            }.buttonStyle(.plain).lineLimit(nil)
        }
    }
    func occasions(_ items:[Occasion]) -> some View {
        ForEach(items) { item in
            NavigationLink(value:item.owner) {
                HStack(spacing:14) {
                    VStack {
                        Text(item.date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(.caption2.bold())
                        Text(item.date.formatted(.dateTime.day())).font(.title3.bold())
                    }.frame(width:52,height:56).foregroundStyle(clay).background(clay.opacity(0.1),in:RoundedRectangle(cornerRadius:14))
                    VStack(alignment:.leading, spacing:4) {
                        Text(item.title).bold()
                        let days = item.date.distanceFrom(today)
                        let parent = book.people.first { $0.id == item.owner && item.owner != item.id }
                        Text((days == 0 ? "Today" : days == 1 ? "Tomorrow" : "In \(days) days") + (parent.map { "  ·  \($0.name)" } ?? "")).font(.subheadline).foregroundStyle(ink.opacity(0.74))
                    }
                    Spacer()
                    Image(systemName:"chevron.right").font(.caption)
                }.padding(14).card()
            }.buttonStyle(.plain).lineLimit(nil)
        }
    }
}
extension View {
    func saveAlert(_ book:Book,active:Bool = true) -> some View {
        alert("Plenara",isPresented:Binding(get:{ active && book.error != nil },set:{ if !$0 { book.error=nil } })) {
            Button("OK") { book.error=nil }
        } message: { Text(book.error ?? "") }
    }
}
