import SwiftUI
import ContactsUI

struct Reach: View {
    let p: Person
    @Environment(\.openURL) var open
    @State private var failure = false
    var body: some View {
        if p.phoneNumber.contains(where: \.isNumber) {
            HStack {
                Button { launch("sms") } label: { Label("Text",systemImage:"message.fill") }.buttonStyle(Action())
                Button { launch("tel") } label: { Label("Call",systemImage:"phone.fill") }.buttonStyle(Action(primary:false))
            }.alert("Couldn’t open that app",isPresented:$failure) { Button("OK") {} } message: { Text(p.phone) }
        }
    }
    func launch(_ scheme:String) {
        guard let url = URL(string:"\(scheme):\(p.phoneNumber)") else { failure=true; return }
        open(url) { success in failure = !success }
    }
}
struct Profile: View {
    let id: UUID
    @Binding var sheet: Sheet?
    @EnvironmentObject var book:Book
    @Environment(\.today) var today
    @Environment(\.dismiss) var dismiss
    @State private var confirm = false
    var body: some View {
        if let p = book.people.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    HStack {
                        Portrait(p:p,size:76)
                        VStack(alignment:.leading) {
                            Text(p.name).headlineStyle()
                            if !p.city.isEmpty { Text(p.city) }
                            if !p.phone.isEmpty { Text(p.phone).textSelection(.enabled) }
                        }
                    }
                    Reach(p:p)
                    VStack(alignment:.leading,spacing:12) {
                        Text(p.when(today)).bold()
                        Text("Every \(p.interval) days · " + (p.due <= today ? "Due now" : "Next on \(p.due.label)")).foregroundStyle(sea)
                        Button { sheet = .visit(p,Visit()) } label: { Label("We caught up",systemImage:"checkmark") }.buttonStyle(Action())
                        if p.postponed != nil {
                            Button("Undo postponement") { var copy=p; copy.postponed=nil; _ = book.save(copy) }
                        }
                    }.padding().card()
                    if let b = p.birthday { Label(b.label,systemImage:"birthday.cake").foregroundStyle(clay) }
                    if !p.details.isEmpty { Text("Remember").headlineStyle(); Text(p.details).textSelection(.enabled) }
                    if !p.family.isEmpty {
                        Text("Family").headlineStyle()
                        ForEach(p.family) { r in
                            VStack(alignment:.leading,spacing:5) {
                                Text(r.name).bold()
                                Text([r.role,r.age(today),r.birthday?.label ?? ""].filter { !$0.isEmpty }.joined(separator:" · ")).font(.subheadline)
                            }.frame(maxWidth:.infinity,alignment:.leading).padding().card()
                        }
                    }
                    if !p.visits.isEmpty {
                        Text("When you caught up").headlineStyle()
                        ForEach(p.visits.sorted { $0.date > $1.date }) { v in
                            Button { sheet = .visit(p,v) } label: {
                                VStack(alignment:.leading,spacing:6) {
                                    Text(v.date.formatted(date:.abbreviated,time:.omitted)).font(.subheadline.bold()).foregroundStyle(sea)
                                    if !v.note.isEmpty { Text(v.note).multilineTextAlignment(.leading) }
                                }.frame(maxWidth:.infinity,alignment:.leading).padding().card()
                            }.buttonStyle(.plain)
                        }
                    }
                    Button("Remove person",role:.destructive) { confirm=true }.padding(.vertical)
                        .confirmationDialog("Remove \(p.name), their family details and all check-ins from Plenara?",isPresented:$confirm,titleVisibility:.visible) {
                            Button("Remove",role:.destructive) { if book.save(p,remove:true) { dismiss() } }
                        }
                }.padding(20)
            }.background(paper).foregroundStyle(ink).toolbar { Button("Edit") { sheet = .edit(p) } }
        }
    }
}
struct LogVisit: View {
    let p:Person
    @State var visit:Visit
    @EnvironmentObject var book:Book
    @Environment(\.dismiss) var dismiss
    var existing: Bool { p.visits.contains { $0.id == visit.id } }
    @State private var confirm=false
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("When",selection:$visit.date,in: ...Date.now,displayedComponents:.date)
                Section("For next time") {
                    TextField("What do you want to ask about?",text:$visit.note,axis:.vertical).lineLimit(3...8)
                }
                if existing {
                    Button("Delete check-in",role:.destructive) { confirm=true }
                        .confirmationDialog("Delete this check-in?",isPresented:$confirm) {
                            Button("Delete",role:.destructive) { save(true) }
                        }
                }
            }.navigationTitle(p.name).navigationBarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement:.confirmationAction) { Button("Save") { save(false) } }
            }
        }
    }
    func save(_ remove:Bool) {
        var copy = p
        copy.visits.removeAll { $0.id == visit.id }
        if !remove { copy.visits.append(visit) }
        if copy.last != p.last { copy.postponed=nil }
        if book.save(copy) { dismiss() }
    }
}
struct Settings: View {
    @EnvironmentObject var book:Book
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Check-ins and birthdays",isOn:Binding(get:{ book.reminders },set:{ on in Task { await book.setReminders(on) } }))
                } footer: {
                    Text("Get a reminder at 10 am local time on days you have a birthday or check-in. Names and notes stay off the lock screen.")
                }
                Link("Open iPhone settings",destination:URL(string:UIApplication.openSettingsURLString)!)
                Text("Plenara keeps your people and notes on this iPhone. It doesn’t read your texts or call history. Tap We caught up to record a conversation.").font(.subheadline)
            }.navigationTitle("Reminders").toolbar { Button("Done") { dismiss() } }
        }.presentationDetents([.medium,.large])
    }
}
struct AddPerson: View {
    @Binding var sheet:Sheet?
    var body: some View {
        VStack(spacing:20) {
            Text("Add someone").headlineStyle()
            Button { sheet = .contact } label: { Label("Choose from Contacts",systemImage:"person.crop.circle") }.buttonStyle(Action())
            Button { sheet = .edit(Person()) } label: { Text("Add by hand") }.buttonStyle(Action(primary:false))
        }.padding(24).presentationDetents([.height(290)])
    }
}
struct PickerView: UIViewControllerRepresentable {
    var complete:(Person?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(complete) }
    func makeUIViewController(context:Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate=context.coordinator
        return picker
    }
    func updateUIViewController(_ controller:CNContactPickerViewController,context:Context) {}
    class Coordinator: NSObject,CNContactPickerDelegate {
        var complete:(Person?) -> Void
        init(_ complete:@escaping(Person?) -> Void) { self.complete=complete }
        func contactPickerDidCancel(_ picker:CNContactPickerViewController) { complete(nil) }
        func contactPicker(_ picker:CNContactPickerViewController,didSelect c:CNContact) {
            var p = Person(name:CNContactFormatter.string(from:c,style:.fullName) ?? c.organizationName)
            p.phone = (c.phoneNumbers.first { $0.label == CNLabelPhoneNumberMobile || $0.label == CNLabelPhoneNumberiPhone } ?? c.phoneNumbers.first)?.value.stringValue ?? ""
            p.city = c.postalAddresses.first?.value.city ?? ""
            if c.isKeyAvailable(CNContactThumbnailImageDataKey) { p.photo = c.thumbnailImageData }
            if let parts = c.birthday,let month = parts.month,let day = parts.day {
                let year = parts.year.flatMap { (1...cal.component(.year,from:.now)).contains($0) ? $0 : nil }
                if let date = cal.date(from:DateComponents(year:year ?? 2000,month:month,day:day)) {
                    p.birthday = Birthday(date,knownYear:year != nil)
                }
            }
            p.family = c.contactRelations.map { r in
                Relative(name:r.value.name,role:r.label.map { CNLabeledValue<CNContactRelation>.localizedString(forLabel:$0) } ?? "Family")
            }
            complete(p)
        }
    }
}
