import SwiftUI
import CoreLocation

enum Interest: String, CaseIterable, Identifiable, Codable {
    case sports, music, games, art, photography, skating, food, study, outdoors, film

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .sports: "🏐"
        case .music: "🎸"
        case .games: "🎲"
        case .art: "🎨"
        case .photography: "📸"
        case .skating: "🛹"
        case .food: "🧋"
        case .study: "📚"
        case .outdoors: "🥾"
        case .film: "🎬"
        }
    }

    var label: String {
        switch self {
        case .sports: String(localized: "Sports")
        case .music: String(localized: "Music")
        case .games: String(localized: "Board games")
        case .art: String(localized: "Art")
        case .photography: String(localized: "Photography")
        case .skating: String(localized: "Skating")
        case .food: String(localized: "Food & cafés")
        case .study: String(localized: "Study buddies")
        case .outdoors: String(localized: "Hiking")
        case .film: String(localized: "Movies")
        }
    }
}

enum Language: String, CaseIterable, Identifiable, Codable {
    case en, fr, de, it, es, pt

    var id: String { rawValue }
    var code: String { rawValue.uppercased() }

    var flag: String {
        switch self {
        case .en: "🇬🇧"
        case .fr: "🇫🇷"
        case .de: "🇩🇪"
        case .it: "🇮🇹"
        case .es: "🇪🇸"
        case .pt: "🇵🇹"
        }
    }

    var label: String {
        switch self {
        case .en: String(localized: "English")
        case .fr: String(localized: "French")
        case .de: String(localized: "German")
        case .it: String(localized: "Italian")
        case .es: String(localized: "Spanish")
        case .pt: String(localized: "Portuguese")
        }
    }
}

enum GroupSize: String, CaseIterable, Identifiable {
    case small, medium, big
    var id: String { rawValue }
    var label: String {
        switch self {
        case .small: String(localized: "Small (up to 5)")
        case .medium: String(localized: "Medium (6–10)")
        case .big: String(localized: "Big (11+)")
        }
    }
    func contains(_ n: Int) -> Bool {
        switch self {
        case .small: n <= 5
        case .medium: (6...10).contains(n)
        case .big: n > 10
        }
    }
}

enum Town: String, CaseIterable, Codable {
    case vevey, laTourDePeilz, clarens, montreux
    var label: String {
        switch self {
        case .vevey: "Vevey"
        case .laTourDePeilz: "La Tour-de-Peilz"
        case .clarens: "Clarens"
        case .montreux: "Montreux"
        }
    }

    /// Rough town centres, to label a new location with the closest town.
    var centre: (Double, Double) {
        switch self {
        case .vevey: (46.4607, 6.8426)
        case .laTourDePeilz: (46.4560, 6.8590)
        case .clarens: (46.4385, 6.8940)
        case .montreux: (46.4312, 6.9107)
        }
    }

    static func nearest(lat: Double, lon: Double) -> Town {
        allCases.min { a, b in
            pow(a.centre.0 - lat, 2) + pow((a.centre.1 - lon) * 0.69, 2)
                < pow(b.centre.0 - lat, 2) + pow((b.centre.1 - lon) * 0.69, 2)
        } ?? .vevey
    }
}

struct Person: Identifiable, Hashable {
    let id: String
    let name: String
    let age: Int
    let town: Town
    let emoji: String
    let color: Color
    let interests: [Interest]
    let languages: [Language]
    let bio: String
    var verified = true
}

/// A public place where plans can happen. No home addresses, ever.
struct PublicPlace: Identifiable, Hashable {
    let id: String
    let name: String
    let town: Town
    let lat: Double
    let lon: Double
    let hint: String

    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }
}

struct ChatMessage: Identifiable, Hashable {
    let id = UUID()
    let senderID: String   // "me" for the user
    let text: String
    var isIceBreaker = false
}

// MARK: - Time

enum Clock {
    static let zone = TimeZone(identifier: "Europe/Zurich")!
    static var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        c.firstWeekday = 2
        return c
    }()
    /// The app's "now". Real time, so "live" and "today" are true to the calendar.
    static var now: Date { Date() }

    /// 28 Nov 2026 at 18:30 (Swiss time).
    static func at(_ day: Int, _ month: Int, _ hour: Int = 0, _ minute: Int = 0, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    static func hm(_ d: Date) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    static func dayLabel(_ d: Date) -> String {
        if calendar.isDate(d, inSameDayAs: now) { return String(localized: "Today") }
        if let t = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(d, inSameDayAs: t) {
            return String(localized: "Tomorrow")
        }
        let f = DateFormatter()
        f.timeZone = zone
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate("EEE d MMM")
        return f.string(from: d)
    }
}

/// One date an event happens on.
struct Session: Hashable {
    let start: Date
    let end: Date
    /// False when the organiser lists the date but not the time.
    var timeKnown = true
    /// False when only a start time is published.
    var endKnown = true

    /// A session on a date with a known time.
    static func on(_ day: Int, _ month: Int, _ from: (Int, Int), _ to: (Int, Int)) -> Session {
        Session(start: Clock.at(day, month, from.0, from.1), end: Clock.at(day, month, to.0, to.1))
    }

    /// A session with a published start time but no end time (assumes ~2 h for "live").
    static func from(_ day: Int, _ month: Int, _ at: (Int, Int)) -> Session {
        let start = Clock.at(day, month, at.0, at.1)
        return Session(start: start, end: start.addingTimeInterval(2 * 3600), endKnown: false)
    }

    /// A session on a date whose time hasn't been published.
    static func dateOnly(_ day: Int, _ month: Int) -> Session {
        Session(start: Clock.at(day, month, 0, 0), end: Clock.at(day, month, 23, 59), timeKnown: false)
    }

    var isLive: Bool { timeKnown && start <= Clock.now && Clock.now < end }
    var timeText: String {
        guard timeKnown else { return String(localized: "Time TBC") }
        return endKnown ? "\(Clock.hm(start))–\(Clock.hm(end))" : String(localized: "from \(Clock.hm(start))")
    }
}

struct Event: Identifiable, Hashable {
    let id: String
    var title: String
    var emoji: String
    var interest: Interest
    var sessions: [Session]
    var place: PublicPlace
    var maxGroup: Int
    var attendeeIDs: [String]
    var hostID: String
    var languages: [Language]
    var blurb: String
    var expect: [String]
    var iceBreaker: String
    var starters: [String]
    var seededChat: [ChatMessage]
    var createdByMe = false
    /// Price in CHF. 0 = free, nil = not listed by the organiser.
    var price: Int? = nil
    /// Extra price/booking info shown on the event page.
    var priceNote: String? = nil
    /// Age range from the organiser. nil = not stated / all ages.
    var minAge: Int? = nil
    var maxAge: Int? = nil
    var registrationRequired = false
    /// Who runs it and where the info comes from (real public listings).
    var organiser: String? = nil
    var sourceURL: URL? = nil

    var spotsLeft: Int { max(0, maxGroup - attendeeIDs.count) }

    /// Sessions that haven't ended yet (or the last one, if all are over).
    var upcoming: [Session] {
        let s = sessions.sorted { $0.start < $1.start }.filter { $0.end > Clock.now }
        return s.isEmpty ? Array(sessions.suffix(1)) : s
    }

    var next: Session { upcoming.first ?? sessions[0] }
    var isLive: Bool { sessions.contains(where: \.isLive) }
    var isOver: Bool { sessions.allSatisfy { $0.end <= Clock.now } }
    var moreDates: Int { max(0, upcoming.count - 1) }

    /// "18:30–20:00", or "Time TBC".
    var time: String { next.timeText }
    var dayText: String { Clock.dayLabel(next.start) }

    var whenText: String {
        if isLive, let s = sessions.first(where: \.isLive) {
            return s.endKnown ? String(localized: "Live now · till \(Clock.hm(s.end))") : String(localized: "Live now")
        }
        return next.timeKnown ? "\(dayText) · \(Clock.hm(next.start))" : "\(dayText) · \(String(localized: "time TBC"))"
    }

    var priceText: String {
        guard let price else { return String(localized: "Price TBC") }
        return price == 0 ? String(localized: "Free") : "CHF \(price)"
    }

    var ageText: String {
        switch (minAge, maxAge) {
        case let (lo?, hi?): "\(lo)–\(hi)"
        case let (lo?, nil): "\(lo)+"
        case let (nil, hi?): String(localized: "up to \(hi)")
        default: String(localized: "All ages")
        }
    }

    func fitsAge(_ age: Int) -> Bool {
        (minAge ?? 0) <= age && age <= (maxAge ?? 120)
    }
}

enum PriceFilter: String, CaseIterable, Identifiable {
    case free, upTo10, upTo20
    var id: String { rawValue }
    var label: String {
        switch self {
        case .free: String(localized: "Free")
        case .upTo10: String(localized: "Up to CHF 10")
        case .upTo20: String(localized: "Up to CHF 20")
        }
    }
    func allows(_ price: Int?) -> Bool {
        guard let price else { return false }
        switch self {
        case .free: return price == 0
        case .upTo10: return price <= 10
        case .upTo20: return price <= 20
        }
    }
}

enum WhenFilter: String, CaseIterable, Identifiable {
    case now, today, tomorrow, weekend, week
    var id: String { rawValue }
    var label: String {
        switch self {
        case .now: String(localized: "🔥 Now")
        case .today: String(localized: "Today")
        case .tomorrow: String(localized: "Tomorrow")
        case .weekend: String(localized: "This weekend")
        case .week: String(localized: "Next 7 days")
        }
    }

    func matches(_ e: Event) -> Bool {
        let cal = Clock.calendar, now = Clock.now
        let upcoming = e.upcoming.filter { $0.end > now }
        switch self {
        case .now:
            return e.isLive
        case .today:
            return upcoming.contains { cal.isDate($0.start, inSameDayAs: now) }
        case .tomorrow:
            let t = cal.date(byAdding: .day, value: 1, to: now)!
            return upcoming.contains { cal.isDate($0.start, inSameDayAs: t) }
        case .weekend:
            // The coming Saturday and Sunday (or today, if it's the weekend).
            return upcoming.contains { s in
                let wd = cal.component(.weekday, from: s.start)
                let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: s.start).day ?? 99
                return (wd == 7 || wd == 1) && days < 7
            }
        case .week:
            let limit = cal.date(byAdding: .day, value: 7, to: now)!
            return upcoming.contains { $0.start < limit }
        }
    }
}
