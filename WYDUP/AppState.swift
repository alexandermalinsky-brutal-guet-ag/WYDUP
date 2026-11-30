import SwiftUI
import Observation

enum AgeGroup: String, CaseIterable, Identifiable {
    case younger, older
    var id: String { rawValue }
    var range: String { self == .younger ? "13–15" : "16–19" }
}

/// Who is using the app. Only organisers and schools can create events.
enum AccountType: String, CaseIterable, Identifiable {
    case teen, organiser, school
    var id: String { rawValue }

    var title: String {
        switch self {
        case .teen: String(localized: "Teen")
        case .organiser: String(localized: "Event organiser")
        case .school: String(localized: "School / institution")
        }
    }

    var subtitle: String {
        switch self {
        case .teen: String(localized: "I'm 13–19 and want stuff to do and people to do it with.")
        case .organiser: String(localized: "I run events, clubs or activities for teens.")
        case .school: String(localized: "We're a school, youth centre or town service.")
        }
    }

    var canCreateEvents: Bool { self != .teen }
}

enum IDCheckStatus: String {
    case notStarted, skipped, verified
}

enum IDDocument: String, CaseIterable, Identifiable {
    case swissID, passport, permit
    var id: String { rawValue }
    var label: String {
        switch self {
        case .swissID: String(localized: "Swiss ID card")
        case .passport: String(localized: "Passport")
        case .permit: String(localized: "Residence permit")
        }
    }
    var icon: String {
        switch self {
        case .swissID: "person.text.rectangle"
        case .passport: "book.closed"
        case .permit: "doc.text"
        }
    }
}

enum OrgKind: String, CaseIterable, Identifiable {
    case club, venue, youthCentre, school, town, festival
    var id: String { rawValue }
    var label: String {
        switch self {
        case .club: String(localized: "Club or association")
        case .venue: String(localized: "Venue")
        case .youthCentre: String(localized: "Youth centre")
        case .school: String(localized: "School")
        case .town: String(localized: "Town / commune")
        case .festival: String(localized: "Festival / event")
        }
    }
}

enum Route: Hashable {
    case event(String)
    case chat(String)
    case person(String)
    case allPicks
    case dm(String)
}

enum Tab: Hashable {
    case discover, people, create, chats, myEvents, me
}

/// What the map and "Picked for you" show. Every filter narrows both.
struct Filters: Equatable {
    // When
    var when: WhenFilter? = nil
    // Price
    var price: PriceFilter? = nil
    // Location
    var area: Town? = nil
    // Personal choices
    var interest: Interest? = nil
    var language: Language? = nil
    var size: GroupSize? = nil
    var onlyMyInterests = false

    var isActive: Bool { self != Filters() }

    var activeCount: Int {
        [when != nil, price != nil, area != nil, interest != nil, language != nil, size != nil, onlyMyInterests]
            .filter { $0 }.count
    }

    func matches(_ e: Event) -> Bool {
        if let when, !when.matches(e) { return false }
        if let price, !price.allows(e.price) { return false }
        if let area, e.place.town != area { return false }
        if let interest, e.interest != interest { return false }
        if let language, !e.languages.contains(language) { return false }
        if let size, !size.contains(e.maxGroup) { return false }
        return true
    }
}

/// All demo state lives in memory. Nothing is sent anywhere.
@Observable
final class AppState {
    // Profile
    var onboarded = false
    var accountType: AccountType = .teen
    var orgName = "Vevey Youth Sports"
    var orgKind: OrgKind = .club
    var orgTown: Town = .vevey
    var orgVerified = false
    /// ID check of the person running the organiser account (mocked, no images stored).
    var orgIDStatus: IDCheckStatus = .notStarted
    /// Public venues organisers have added themselves.
    var customPlaces: [PublicPlace] = []

    /// Built-in venues plus the ones organisers added.
    var allPlaces: [PublicPlace] { DemoData.places + customPlaces }

    func place(_ id: String) -> PublicPlace {
        allPlaces.first { $0.id == id } ?? DemoData.places[0]
    }

    @discardableResult
    func addPlace(name: String, address: String, lat: Double, lon: Double) -> PublicPlace {
        let p = PublicPlace(id: "custom-\(UUID().uuidString.prefix(6))", name: name,
                            town: Town.nearest(lat: lat, lon: lon), lat: lat, lon: lon, hint: address)
        customPlaces.append(p)
        return p
    }

    var isOrganiser: Bool { accountType.canCreateEvents }

    /// Events this organiser account has published.
    var myEvents: [Event] { events.filter(\.createdByMe) }
    var name = "Lina"
    var age = 16
    var town: Town = .montreux
    var ageGroup: AgeGroup = .older
    var verified = false
    var interests: Set<Interest> = [.sports, .music, .photography, .food]
    var languages: Set<Language> = [.en, .fr]
    var vibe: [Int?] = [nil, nil, nil]

    // Content
    var events: [Event] = DemoData.events
    var joined: Set<String> = DemoData.pastJoinedIDs
    /// Direct messages, keyed by the other teen's id.
    var dms: [String: [ChatMessage]] = [:]
    var chats: [String: [ChatMessage]] = [:]
    var unread: Set<String> = []
    var waved: Set<String> = []
    var blocked: Set<String> = []
    var mutedChats: Set<String> = []

    // Privacy
    var showInPeople = true
    var onlyVerifiedCanMessage = true
    var hideAge = false
    var shareEventsWithGroupOnly = true
    /// Parental control: hide plans meant for older teens.
    var parentalControl = false

    // Navigation
    var tab: Tab = .discover
    var discoverPath: [Route] = []
    var peoplePath: [Route] = []
    var chatsPath: [Route] = []
    var filters = Filters()

    var me: Person {
        Person(id: "me", name: name, age: age, town: town, emoji: "😊", color: .brandRed,
               interests: Interest.allCases.filter { interests.contains($0) },
               languages: Language.allCases.filter { languages.contains($0) },
               bio: String(localized: "New-ish to the Riviera. Down for anything outdoors."),
               verified: verified)
    }

    func person(_ id: String) -> Person? {
        if id == "org" {
            return Person(id: "org", name: orgName, age: 0, town: orgTown, emoji: "⭐️", color: .lemon,
                          interests: [], languages: [], bio: orgKind.label)
        }
        return id == "me" ? me : DemoData.person(id)
    }

    func event(_ id: String) -> Event? { events.first { $0.id == id } }

    // MARK: Matching

    func shared(with p: Person) -> [Interest] {
        p.interests.filter { interests.contains($0) }
    }

    func sharedLanguages(with p: Person) -> [Language] {
        p.languages.filter { languages.contains($0) }
    }

    func score(_ e: Event) -> Int {
        var s = 0
        if interests.contains(e.interest) { s += 10 }
        s += e.languages.filter { languages.contains($0) }.count * 2
        s += e.attendeeIDs.compactMap(DemoData.person).reduce(0) { $0 + shared(with: $1).count }
        // Sooner is better: today/tomorrow first, then this week.
        let days = Clock.calendar.dateComponents([.day], from: Clock.calendar.startOfDay(for: Clock.now),
                                                 to: e.next.start).day ?? 30
        s += max(0, 8 - days) * 2
        if e.isLive { s += 6 }
        if e.id == DemoData.featuredEventID { s += 100 }   // keeps the live demo path stable
        return s
    }

    var visibleEvents: [Event] {
        events.filter { e in
            filters.matches(e)
                && !blocked.contains(e.hostID)
                && (!filters.onlyMyInterests || interests.contains(e.interest) || e.createdByMe)
                && !e.isOver
                && (!parentalControl || e.fitsAge(age))
        }
    }

    var liveCount: Int { visibleEvents.filter(\.isLive).count }

    var pickedForYou: [Event] {
        visibleEvents.sorted { score($0) > score($1) }
    }

    func whyPicked(_ e: Event) -> String {
        if interests.contains(e.interest) {
            return String(localized: "Because you like \(e.interest.label.lowercased())")
        }
        let friends = e.attendeeIDs.compactMap(DemoData.person).filter { !shared(with: $0).isEmpty }
        if let f = friends.first {
            return String(localized: "\(f.name) is going, you have stuff in common")
        }
        return String(localized: "Popular near you")
    }

    var suggestedPeople: [Person] {
        DemoData.people
            .filter { !blocked.contains($0.id) }
            .sorted { shared(with: $0).count > shared(with: $1).count }
    }

    func attendees(of e: Event) -> [Person] {
        var list = e.attendeeIDs.filter { !blocked.contains($0) }.compactMap(DemoData.person)
        if joined.contains(e.id) { list.insert(me, at: 0) }
        return list
    }

    func goingCount(_ e: Event) -> Int {
        e.attendeeIDs.count + (joined.contains(e.id) ? 1 : 0)
    }

    func spotsLeft(_ e: Event) -> Int { max(0, e.maxGroup - goingCount(e)) }

    // MARK: Actions

    /// Pushes a screen onto whichever tab is showing.
    func push(_ r: Route) {
        switch tab {
        case .people: peoplePath.append(r)
        case .chats: chatsPath.append(r)
        default: tab = .discover; discoverPath.append(r)
        }
    }

    func join(_ e: Event) {
        guard !joined.contains(e.id) else { return }
        joined.insert(e.id)
        if chats[e.id] == nil {
            chats[e.id] = e.seededChat
        }
    }

    func leave(_ e: Event) {
        joined.remove(e.id)
    }

    func send(_ text: String, in eventID: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let e = event(eventID) else { return }
        chats[eventID, default: []].append(ChatMessage(senderID: "me", text: trimmed))

        // A friendly scripted reply so the demo chat feels alive.
        let others = e.attendeeIDs.filter { !blocked.contains($0) }
        guard let replier = others.randomElement() else { return }
        let replies = [
            String(localized: "haha same 😂"),
            String(localized: "love that!! 🙌"),
            String(localized: "omg yes, can't wait"),
            String(localized: "welcome!! see you there 👋"),
            String(localized: "no stress, we'll show you 😊"),
        ]
        let reply = replies.randomElement()!
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            self?.chats[eventID, default: []].append(ChatMessage(senderID: replier, text: reply))
        }
    }

    func wave(_ p: Person) { waved.insert(p.id) }

    // MARK: Direct messages
    // Teens can only text someone after they've been to an event together.

    /// The most recent past event you both went to.
    func metAt(_ p: Person) -> Event? {
        events
            .filter { joined.contains($0.id) && $0.isOver && $0.attendeeIDs.contains(p.id) }
            .max { $0.sessions.last!.start < $1.sessions.last!.start }
    }

    func canMessage(_ p: Person) -> Bool {
        !isOrganiser && p.id != "me" && p.id != "org" && !blocked.contains(p.id) && metAt(p) != nil
    }

    /// Teens you've met at events, most recent first.
    var metPeople: [Person] {
        DemoData.people.filter { canMessage($0) }
    }

    func sendDM(_ text: String, to id: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let p = person(id), canMessage(p) else { return }
        dms[id, default: []].append(ChatMessage(senderID: "me", text: t))
        let replies = [
            String(localized: "heyy!! 👋"),
            String(localized: "haha yes that was so fun"),
            String(localized: "for sure, let's go to the next one together"),
            String(localized: "omg same 😂"),
            String(localized: "deal! see you there 🙌"),
        ]
        let reply = replies.randomElement()!
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            guard let self, !self.blocked.contains(id) else { return }
            self.dms[id, default: []].append(ChatMessage(senderID: id, text: reply))
        }
    }

    func block(_ id: String) {
        blocked.insert(id)
        discoverPath.removeAll { if case .person(id) = $0 { return true } else { return false } }
        peoplePath.removeAll { if case .person(id) = $0 { return true } else { return false } }
        chatsPath.removeAll { if case .person(id) = $0 { return true } else { return false } }
    }

    /// Edits one of this organiser's own events. Teens who joined stay in; their chat is kept.
    func updateEvent(_ id: String, title: String, interest: Interest, sessions: [Session], place: PublicPlace,
                     capacity: Int, languages: [Language], blurb: String, price: Int?,
                     minAge: Int?, maxAge: Int?, registration: Bool) {
        guard let i = events.firstIndex(where: { $0.id == id && $0.createdByMe }) else { return }
        events[i].title = title
        events[i].interest = interest
        events[i].emoji = interest.emoji
        events[i].sessions = sessions
        events[i].place = place
        events[i].maxGroup = max(capacity, events[i].attendeeIDs.count)
        events[i].languages = languages
        if !blurb.isEmpty { events[i].blurb = blurb }
        events[i].price = price
        events[i].minAge = minAge
        events[i].maxAge = maxAge
        events[i].registrationRequired = registration
        // Let the group know something changed.
        if chats[id] != nil {
            chats[id, default: []].append(ChatMessage(senderID: "org",
                text: String(localized: "📣 \(orgName) updated this event. Check the details before you go.")))
        }
    }

    /// Removes one of this organiser's own events.
    func deleteEvent(_ id: String) {
        guard events.contains(where: { $0.id == id && $0.createdByMe }) else { return }
        events.removeAll { $0.id == id }
        joined.remove(id)
        chats[id] = nil
        discoverPath.removeAll { if case .event(id) = $0 { return true } else { return false } }
    }

    /// Puts everything back for the next live demo.
    func resetDemo() {
        let fresh = AppState()
        onboarded = false
        verified = false
        accountType = .teen
        orgVerified = false
        orgIDStatus = .notStarted
        customPlaces = []
        interests = fresh.interests
        languages = fresh.languages
        vibe = fresh.vibe
        events = DemoData.events
        joined = DemoData.pastJoinedIDs
        dms = [:]
        chats = [:]
        waved = []
        blocked = []
        mutedChats = []
        filters = Filters()
        parentalControl = false
        discoverPath = []
        peoplePath = []
        chatsPath = []
        tab = .discover
    }

    /// Jumps straight into the app with the demo profile (used by "Skip to demo").
    func skipToDemo() {
        accountType = .teen
        verified = true
        onboarded = true
        tab = .discover
    }

    /// Jumps straight into the organiser side with a demo organisation.
    func skipToOrganiserDemo(_ type: AccountType = .organiser) {
        accountType = type
        orgVerified = true
        if orgIDStatus == .notStarted { orgIDStatus = .skipped }
        onboarded = true
        tab = .myEvents
        discoverPath = []
    }

    /// Demo helper on the Me screen: flip between the teen and organiser views.
    func switchDemoAccount() {
        if isOrganiser {
            accountType = .teen
            verified = true
            tab = .discover
        } else {
            skipToOrganiserDemo()
        }
        discoverPath = []; peoplePath = []; chatsPath = []
    }

    /// Publishes a real event from a verified organiser account.
    @discardableResult
    func publishEvent(title: String, interest: Interest, sessions: [Session], place: PublicPlace,
                      capacity: Int, languages: [Language], blurb: String, price: Int?,
                      minAge: Int?, maxAge: Int?, registration: Bool) -> Event {
        let id = "org-\(UUID().uuidString.prefix(6))"
        let e = Event(id: id, title: title, emoji: interest.emoji, interest: interest, sessions: sessions,
                      place: place, maxGroup: capacity, attendeeIDs: [], hostID: "org",
                      languages: languages,
                      blurb: blurb.isEmpty ? String(localized: "New event on WYDUP.") : blurb,
                      expect: [
                        String(localized: "Run by a verified organiser"),
                        String(localized: "Meet at the public venue"),
                      ],
                      iceBreaker: String(localized: "What made you sign up?"),
                      starters: [
                        String(localized: "Hey everyone! 👋"),
                        String(localized: "Anyone going together?"),
                      ],
                      seededChat: [],
                      createdByMe: true,
                      price: price,
                      minAge: minAge, maxAge: maxAge,
                      registrationRequired: registration,
                      organiser: orgName)
        events.insert(e, at: 0)
        chats[id] = []
        return e
    }
}
