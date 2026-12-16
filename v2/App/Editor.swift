import SwiftUI
struct BirthdayForm: View {
    @Binding var value:Birthday?
    var body: some View {
        if let b = value {
            Toggle("Include birth year",isOn:Binding(get:{ b.year != nil },set:{ on in
                value = Birthday(b.inYear(min(2000,cal.component(.year,from:.now))),knownYear:on)
            }))
            if let year = b.year {
                DatePicker("Birthday",selection:Binding(get:{ b.inYear(year) },set:{ value = Birthday($0) }),in: ...Date.now,displayedComponents:.date)
            } else {
                Picker("Month",selection:Binding(get:{ b.month },set:{ month in
                    var copy=b; copy.month=month
                    let start=cal.date(from:DateComponents(year:2000,month:month,day:1))!
                    copy.day=min(copy.day,cal.range(of:.day,in:.month,for:start)!.count)
                    value=copy
                })) { ForEach(1...12,id:\.self) { Text(cal.monthSymbols[$0-1]).tag($0) } }
                Picker("Day",selection:Binding(get:{ b.day },set:{ day in var copy=b; copy.day=day; value=copy })) {
                    ForEach(1...cal.range(of:.day,in:.month,for:b.inYear(2000))!.count,id:\.self) { Text("\($0)").tag($0) }
                }
            }
            Button("Remove birthday",role:.destructive) { value=nil }
        } else { Button("Add birthday") { value = Birthday(.now,knownYear:false) } }
    }
}
struct Editor: View {
    @State var p:Person
    @EnvironmentObject var book:Book
    @Environment(\.dismiss) var dismiss
    @State private var last:Date?
    @State private var duplicate = false
    var existing:Bool { book.people.contains { $0.id == p.id } }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name",text:$p.name).textContentType(.name)
                    TextField("Phone",text:$p.phone).keyboardType(.phonePad)
                    TextField("City",text:$p.city)
                }
                Section("Check in") {
                    Picker("How often",selection:$p.interval) {
                        ForEach([7,14,21,28,42,60,90,180,365],id:\.self) { days in
                            Text(days % 7 == 0 ? (days == 7 ? "Weekly" : "Every \(days/7) weeks") : "Every \(days) days").tag(days)
                        }
                    }
                    if !existing {
                        Toggle("I remember our last chat",isOn:Binding(get:{ last != nil },set:{ last = $0 ? .now : nil }))
                        if let date=last {
                            DatePicker("Last chat",selection:Binding(get:{ date },set:{ last=$0 }),in: ...Date.now,displayedComponents:.date)
                        }
                    }
                }
                Section("Remember") { TextField("What’s going on in their life?",text:$p.details,axis:.vertical).lineLimit(2...6) }
                Section("Birthday") { BirthdayForm(value:$p.birthday) }
                ForEach($p.family) { $member in
                    Section("Family") {
                        TextField("Family member’s name",text:$member.name)
                        TextField("Relationship",text:$member.role)
                        if member.birthday?.year == nil {
                            TextField("Approximate age",value:$member.approximateAge,format:.number).keyboardType(.numberPad)
                                .onChange(of:member.approximateAge) { _,_ in member.recorded = .now }
                        }
                        BirthdayForm(value:$member.birthday)
                        Button("Remove family member",role:.destructive) {
                            let id=member.id
                            p.family.removeAll { $0.id == id }
                        }
                    }
                }
                Button("Add family member") { p.family.append(Relative()) }
            }.scrollContentBackground(.hidden).background(paper)
            .navigationTitle(existing ? "Edit person" : "Add person").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement:.confirmationAction) {
                    Button("Save") {
                        if book.people.contains(where:{ $0.id != p.id && ($0.name.caseInsensitiveCompare(p.name) == .orderedSame || (!p.phoneNumber.isEmpty && $0.phoneNumber == p.phoneNumber)) }) {
                            duplicate=true
                        } else { save() }
                    }.disabled(p.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || p.family.contains { $0.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !(0...125).contains($0.approximateAge ?? 0) })
                }
            }.alert("Someone has this name or number already.",isPresented:$duplicate) {
                Button("Save anyway") { save() }
                Button("Cancel",role:.cancel) {}
            }
        }
    }
    func save() {
        var copy=p
        copy.name=copy.name.trimmingCharacters(in:.whitespacesAndNewlines)
        if let last { copy.visits.append(Visit(date:last)) }
        if book.save(copy) { dismiss() }
    }
}
