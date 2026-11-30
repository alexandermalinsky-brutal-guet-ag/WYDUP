import SwiftUI

/// Age presets organisers can pick from.
private enum AgePreset: String, CaseIterable, Identifiable {
    case all, a12_15, a13_17, a16
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: String(localized: "All ages")
        case .a12_15: "12–15"
        case .a13_17: "13–17"
        case .a16: "16+"
        }
    }
    var range: (Int?, Int?) {
        switch self {
        case .all: (nil, nil)
        case .a12_15: (12, 15)
        case .a13_17: (13, 17)
        case .a16: (16, nil)
        }
    }
}

/// Create or edit an event. Only verified organisers and schools ever see this screen.
struct CreatePlanView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    /// When set, the form edits this event instead of creating a new one.
    var editing: Event? = nil
    @State private var loaded = false
    @State private var confirmDelete = false
    @State private var showAddLocation = false

    @State private var title = ""
    @State private var interest: Interest = .sports
    @State private var days: Set<Int> = [1]
    @State private var startTime = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now
    @State private var endTime = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: .now) ?? .now
    @State private var placeID = DemoData.places[0].id
    @State private var capacity = 20
    @State private var age: AgePreset = .a13_17
    @State private var free = true
    @State private var price = 10
    @State private var registration = false
    @State private var languages: Set<Language> = [.fr, .en]
    @State private var note = ""
    @State private var posted: Event?
    @FocusState private var focused: Bool

    private var canPost: Bool {
        title.trimmingCharacters(in: .whitespaces).count >= 3 && !days.isEmpty && !languages.isEmpty
    }

    var body: some View {
        if editing != nil {
            NavigationStack {
                form
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    }
            }
        } else {
            NavigationStack { form }
        }
    }

    private var form: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    hero
                    titleField
                    step("01", "What kind of event?") {
                        FlowLayout(spacing: 8) {
                            ForEach(Interest.allCases) { i in
                                chip("\(i.emoji) \(i.label)", interest == i, color: i.color) { interest = i }
                            }
                        }
                    }
                    step("02", "Which dates?") {
                        VStack(alignment: .leading, spacing: 12) {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(0..<21, id: \.self) { i in
                                        chip(Clock.dayLabel(dayDate(i)), days.contains(i)) {
                                            if days.contains(i) { days.remove(i) } else { days.insert(i) }
                                        }
                                    }
                                }
                            }
                            Text(days.count == 1 ? "1 date picked" : "\(days.count) dates picked. Pick several for recurring sessions")
                                .font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                            HStack(spacing: 12) {
                                timeBox("Starts", $startTime)
                                timeBox("Ends", $endTime)
                            }
                        }
                    }
                    step("03", "Where?") {
                        VStack(alignment: .leading, spacing: 10) {
                            selectedPlaceCard
                            FlowLayout(spacing: 8) {
                                Button { showAddLocation = true } label: {
                                    Label("Add a location", systemImage: "plus")
                                        .font(Fonts.text(14, .semibold))
                                        .foregroundStyle(Color.cream)
                                        .padding(.horizontal, 14).padding(.vertical, 9)
                                        .background(Color.brandRed, in: Capsule())
                                }
                                .buttonStyle(.plain)
                                ForEach(state.allPlaces.reversed()) { p in
                                    chip(p.name, placeID == p.id) { placeID = p.id }
                                }
                            }
                            Label("Public venues only. Teens never meet at a private address.",
                                  systemImage: "checkmark.shield.fill")
                                .font(Fonts.text(13, .medium))
                                .foregroundStyle(Color.softText)
                        }
                    }
                    step("04", "Who is it for?") {
                        VStack(alignment: .leading, spacing: 14) {
                            FlowLayout(spacing: 8) {
                                ForEach(AgePreset.allCases) { a in
                                    chip(a.label, age == a) { age = a }
                                }
                            }
                            HStack(alignment: .center) {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text("\(capacity)").bigNumber(64).contentTransition(.numericText())
                                    Text("max people").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                                }
                                Spacer()
                                roundStep("minus") { capacity = max(4, capacity - (capacity > 20 ? 5 : 1)) }
                                roundStep("plus") { capacity = min(200, capacity + (capacity >= 20 ? 5 : 1)) }
                            }
                        }
                    }
                    step("05", "Price & booking") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                chip(String(localized: "Free"), free) { free = true }
                                chip(String(localized: "Paid"), !free) { free = false }
                                if !free {
                                    Spacer()
                                    Text("CHF \(price)").bigNumber(30).contentTransition(.numericText())
                                    roundStep("minus", size: 40) { price = max(1, price - 1) }
                                    roundStep("plus", size: 40) { price = min(200, price + 1) }
                                }
                            }
                            Toggle(isOn: $registration) {
                                Text("Registration required").font(Fonts.text(15, .semibold))
                            }
                            .tint(.ink)
                        }
                    }
                    step("06", "Languages spoken") {
                        FlowLayout(spacing: 8) {
                            ForEach(Language.allCases) { l in
                                chip("\(l.flag) \(l.label)", languages.contains(l)) {
                                    if languages.contains(l) { languages.remove(l) } else { languages.insert(l) }
                                }
                            }
                        }
                    }
                    step("07", "Description") {
                        TextField("What will teens do? What should they bring?", text: $note, axis: .vertical)
                            .lineLimit(3...6)
                            .font(Fonts.text(16))
                            .padding(16)
                            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
                            .focused($focused)
                    }

                    Button { post() } label: { Text(editing == nil ? "Publish event" : "Save changes") }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(!canPost)
                        .opacity(canPost ? 1 : 0.35)
                    if editing != nil {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Delete event", systemImage: "trash")
                        }
                        .buttonStyle(PrimaryButtonStyle(filled: false))
                        .foregroundStyle(Color.brandRed)
                    }
                    Text(canPost ? "Posted as \(state.orgName) · verified organiser"
                                 : "Add a name, at least one date and a language.")
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(Color.softText)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: editing == nil ? 70 : 0) }
            .toolbar(editing == nil ? .hidden : .visible, for: .navigationBar)
            .onAppear(perform: load)
            .sheet(isPresented: $showAddLocation) {
                AddLocationView { id in withAnimation { placeID = id } }
            }
            .alert("Delete this event?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive) {
                    if let e = editing { state.deleteEvent(e.id) }
                    dismiss()
                }
                Button("Keep it", role: .cancel) {}
            } message: {
                Text("It disappears from the map and from everyone's plans. This can't be undone.")
            }
            .animation(.spring(duration: 0.35), value: interest)
            .animation(.snappy, value: capacity)
            .animation(.snappy, value: free)
            .alert("Your event is live! 🎉", isPresented: Binding(get: { posted != nil }, set: { if !$0 { posted = nil } })) {
                Button("See it on the map") {
                    if let e = posted {
                        state.filters = Filters()
                        state.tab = .discover
                        state.discoverPath = [.event(e.id)]
                    }
                    posted = nil
                }
                Button("My events", role: .cancel) {
                    posted = nil
                    state.tab = .myEvents
                }
            } message: {
                Text("Teens nearby who like \(interest.label.lowercased()) will see it on the map and in Picked for you.")
            }
    }

    // MARK: Pieces

    private var hero: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 32).fill(interest.color)
            Circle().fill(Color.cream.opacity(0.35))
                .frame(width: 220, height: 220)
                .offset(x: 60, y: 40)
            InterestMascot(interest: interest, color: .cream, showGround: false)
                .frame(width: 150, height: 150)
                .padding(.trailing, 6)
                .padding(.bottom, 4)
                .id(interest)
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                    Text(state.orgName).lineLimit(1)
                }
                .font(Fonts.text(13, .semibold))
                .foregroundStyle(Color.ink.opacity(0.7))
                Headline(lines: editing == nil ? ["New", "event"] : ["Edit", "event"], size: 56)
                    .foregroundStyle(Color.ink)
                Spacer()
                Text("\(interest.emoji) \(interest.label)")
                    .font(Fonts.text(14, .semibold))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.cream, in: Capsule())
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(height: 250)
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .padding(.top, 8)
    }

    /// The chosen venue, with its address.
    private var selectedPlaceCard: some View {
        let p = state.place(placeID)
        return HStack(spacing: 12) {
            Image(systemName: "mappin")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.cream)
                .frame(width: 40, height: 40)
                .background(Color.ink, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(Fonts.text(15, .bold)).foregroundStyle(Color.ink)
                Text("\(p.hint) · \(p.town.label)")
                    .font(Fonts.text(12)).foregroundStyle(Color.softText).lineLimit(2)
            }
            Spacer(minLength: 0)
            if p.id.hasPrefix("custom-") {
                Text("New").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.cream)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.brandRed, in: Capsule())
            }
        }
        .padding(12)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
    }

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Event name").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
            TextField("Winter futsal night", text: $title)
                .font(.system(size: 30, weight: .black).width(.compressed))
                .focused($focused)
                .submitLabel(.done)
            Rectangle().fill(Color.ink).frame(height: 2)
        }
    }

    private func timeBox(_ label: LocalizedStringKey, _ value: Binding<Date>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(Fonts.text(12, .medium)).foregroundStyle(Color.softText)
            DatePicker(label, selection: value, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .tint(.ink)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
    }

    private func step<C: View>(_ number: String, _ title: LocalizedStringKey,
                               @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(number).font(Fonts.number(14)).foregroundStyle(Color.softText)
                Text(title).poster(26).foregroundStyle(Color.ink)
            }
            content()
        }
    }

    private func chip(_ label: String, _ on: Bool, color: Color = .ink,
                      _ action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Text(label)
                .font(Fonts.text(14, .semibold))
                .padding(.horizontal, 14).padding(.vertical, 9)
                .foregroundStyle(on ? (color == .ink ? Color.cream : Color.ink) : Color.ink)
                .background(on ? color : Color.card, in: Capsule())
                .overlay(Capsule().stroke(Color.ink, lineWidth: on && color != .ink ? 1.6 : 0))
        }
        .buttonStyle(.plain)
    }

    private func roundStep(_ icon: String, size: CGFloat = 54, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size * 0.37, weight: .bold))
        }
        .buttonStyle(RoundButtonStyle(color: .ink, size: size))
    }

    private func dayDate(_ offset: Int) -> Date {
        Clock.calendar.date(byAdding: .day, value: offset, to: Clock.calendar.startOfDay(for: Clock.now))!
    }

    private func at(_ day: Date, _ time: Date) -> Date {
        let hm = Calendar.current.dateComponents([.hour, .minute], from: time)
        return Clock.calendar.date(bySettingHour: hm.hour ?? 18, minute: hm.minute ?? 0, second: 0, of: day) ?? day
    }

    /// Fills the form from the event being edited (once).
    private func load() {
        guard let e = editing, !loaded else { return }
        loaded = true
        title = e.title
        interest = e.interest
        let today = Clock.calendar.startOfDay(for: Clock.now)
        days = Set(e.upcoming.compactMap { s in
            let d = Clock.calendar.dateComponents([.day], from: today, to: Clock.calendar.startOfDay(for: s.start)).day
            return d.flatMap { (0..<21).contains($0) ? $0 : nil }
        })
        if let first = e.upcoming.first {
            startTime = first.start
            endTime = first.end
        }
        placeID = e.place.id
        capacity = e.maxGroup
        age = AgePreset.allCases.first { $0.range == (e.minAge, e.maxAge) } ?? .all
        free = (e.price ?? 0) == 0
        price = max(1, e.price ?? 10)
        registration = e.registrationRequired
        languages = Set(e.languages)
        note = e.blurb
    }

    private func post() {
        focused = false
        let sessions: [Session] = days.sorted().map { i in
            let d = dayDate(i)
            var start = at(d, startTime), end = at(d, endTime)
            if end <= start { end = start.addingTimeInterval(2 * 3600) }
            if start < Clock.now && i == 0 { start = max(start, Clock.now) }
            return Session(start: start, end: end)
        }
        let (lo, hi) = age.range
        if let editing {
            state.updateEvent(editing.id, title: title.trimmingCharacters(in: .whitespaces),
                              interest: interest, sessions: sessions,
                              place: state.place(placeID), capacity: capacity,
                              languages: Language.allCases.filter { languages.contains($0) },
                              blurb: note, price: free ? 0 : price,
                              minAge: lo, maxAge: hi, registration: registration)
            dismiss()
            return
        }
        let e = state.publishEvent(title: title.trimmingCharacters(in: .whitespaces),
                                   interest: interest, sessions: sessions,
                                   place: state.place(placeID), capacity: capacity,
                                   languages: Language.allCases.filter { languages.contains($0) },
                                   blurb: note, price: free ? 0 : price,
                                   minAge: lo, maxAge: hi, registration: registration)
        posted = e
        title = ""
        note = ""
    }
}
