import SwiftUI

/// Made-up teens, places and events around the Riviera, for the demo only.
/// No real people, no real accounts, no backend.
enum DemoData {

    // MARK: Public places (map positions are 0...1 on the illustrated map)

    static let places: [PublicPlace] = [
        // Vevey – Open Sport rotates between three halls; the listing doesn't say which date is where.
        PublicPlace(id: "opensport", name: "Open Sport hall, Vevey", town: .vevey,
                    lat: 46.45964, lon: 6.83885,
                    hint: "Salle de Subriez (Av. de Rolliez), Salles de l'Aviron (Quai Maria-Belgia 1) or Salle des Tilleuls (Rue des Tilleuls 2). Check which hall for your date"),
        // Vevey – youth & culture
        PublicPlace(id: "pommedor", name: "Animation-Jeunesse (Pomme d'Or)", town: .vevey,
                    lat: 46.45944, lon: 6.84388, hint: "Rue du Conseil 6, Vevey"),
        PublicPlace(id: "biblio", name: "Bibliothèque municipale de Vevey", town: .vevey,
                    lat: 46.45840, lon: 6.84498, hint: "Quai Perdonnet 33, Vevey"),
        // La Tour-de-Peilz
        PublicPlace(id: "cadet", name: "Salle de gym de Cadet-Rousselle", town: .laTourDePeilz,
                    lat: 46.45701, lon: 6.86066, hint: "Chemin Adolphe-Burnat 3, La Tour-de-Peilz"),
        // Montreux
        PublicPlace(id: "noel", name: "Montreux Noël – Christmas market", town: .montreux,
                    lat: 46.43282, lon: 6.90946, hint: "Quai de Montreux, between the CGN pier and Place du Marché"),
        PublicPlace(id: "lilo", name: "Winter LILO chalet, Montreux Noël", town: .montreux,
                    lat: 46.43184, lon: 6.90978, hint: "On the Montreux Noël quay near Place du Marché"),
        PublicPlace(id: "cgn", name: "Débarcadère CGN Montreux", town: .montreux,
                    lat: 46.43310, lon: 6.91013, hint: "CGN boat pier, Grand-Rue, Montreux"),
        PublicPlace(id: "chillon", name: "Château de Chillon", town: .montreux,
                    lat: 46.41400, lon: 6.92785, hint: "Avenue de Chillon 21, Veytaux"),
    ]

    static func place(_ id: String) -> PublicPlace { places.first { $0.id == id }! }

    // MARK: Teens

    static let people: [Person] = [
        Person(id: "noah", name: "Noah", age: 17, town: .clarens, emoji: "🦊", color: Color(hex: 0xF07A2A),
               interests: [.sports, .music, .film], languages: [.en, .fr],
               bio: String(localized: "Moved from London last year. Will talk football for hours.")),
        Person(id: "sofia", name: "Sofia", age: 16, town: .montreux, emoji: "🌻", color: Color(hex: 0xEEDC6A),
               interests: [.sports, .food, .photography], languages: [.it, .en, .fr],
               bio: String(localized: "Volleyball, gelato, repeat. Always down for a beach day.")),
        Person(id: "elif", name: "Elif", age: 16, town: .vevey, emoji: "🎧", color: Color(hex: 0xB9B1E6),
               interests: [.music, .art, .sports], languages: [.en, .de],
               bio: String(localized: "Making playlists for every mood. Learning French, be patient 🙏")),
        Person(id: "mateo", name: "Mateo", age: 17, town: .clarens, emoji: "⚡️", color: Color(hex: 0x7E9C6B),
               interests: [.skating, .sports, .film], languages: [.es, .en, .fr],
               bio: String(localized: "Skating since I was 8. Still falling, still having fun.")),
        Person(id: "yuki", name: "Yuki", age: 15, town: .montreux, emoji: "🐼", color: Color(hex: 0xB4ADA3),
               interests: [.games, .photography, .food], languages: [.en, .fr],
               bio: String(localized: "Board game collector. I will teach you Catan whether you like it or not.")),
        Person(id: "luca", name: "Luca", age: 18, town: .vevey, emoji: "🏔️", color: Color(hex: 0x8FB0C9),
               interests: [.outdoors, .music, .games], languages: [.fr, .it, .en],
               bio: String(localized: "Born in Vevey. Ask me for the best hidden viewpoints.")),
        Person(id: "amara", name: "Amara", age: 16, town: .montreux, emoji: "🌙", color: Color(hex: 0xF2A0BF),
               interests: [.photography, .skating, .outdoors], languages: [.en, .fr],
               bio: String(localized: "Film camera, always. New here and looking for my people.")),
        Person(id: "chloe", name: "Chloé", age: 17, town: .vevey, emoji: "🍒", color: Color(hex: 0xE8492B),
               interests: [.photography, .music, .art], languages: [.fr, .en],
               bio: String(localized: "Local! Happy to help with French. Sings badly, loudly.")),
        Person(id: "jonas", name: "Jonas", age: 17, town: .montreux, emoji: "🛹", color: Color(hex: 0xC4A27C),
               interests: [.skating, .study, .music], languages: [.de, .en],
               bio: String(localized: "Maths nerd by day, skater by evening.")),
        Person(id: "maya", name: "Maya", age: 16, town: .clarens, emoji: "🌿", color: Color(hex: 0x9DBFB7),
               interests: [.art, .study, .film], languages: [.en, .pt],
               bio: String(localized: "Sketchbook in my bag 24/7. Movie nights > parties.")),
    ]

    static func person(_ id: String) -> Person? { people.first { $0.id == id } }

    // MARK: Events
    // Real public events from the organisers' listings (Nov–Dec 2026).
    // The teens "going" and the chats are demo content.

    /// The event used in the live 60-second demo.
    static let featuredEventID = "opensport"

    private static let veveyYouth = URL(string: "https://www.vevey.ch/vivre-vevey/jeunesse/jeunesse")!
    private static let montreuxNoel = URL(string: "https://www.montreuxnoel.com/en/")!

    /// Montreux Noël opening hours (shops): Mon–Wed 11–21, Thu–Fri 11–22, Sat 10–22, Sun 10–20.
    private static func noelSessions(from start: (Int, Int), to end: (Int, Int)) -> [Session] {
        var out: [Session] = []
        var d = Clock.at(start.0, start.1)
        let last = Clock.at(end.0, end.1)
        while d <= last {
            let wd = Clock.calendar.component(.weekday, from: d) // 1 = Sun
            let (o, c): (Int, Int) = switch wd {
            case 1: (10, 20)
            case 7: (10, 22)
            case 5, 6: (11, 22)
            default: (11, 21)
            }
            let day = Clock.calendar.component(.day, from: d), month = Clock.calendar.component(.month, from: d)
            out.append(.on(day, month, (o, 0), (c, 0)))
            d = Clock.calendar.date(byAdding: .day, value: 1, to: d)!
        }
        return out
    }

    /// Past events the demo teen already went to, so "Message" is unlocked for people she met.
    static let pastJoinedIDs: Set<String> = ["past-opensport", "past-boardgames"]

    static let events: [Event] = [
        // Past sessions (hidden from Discover because they're over).
        Event(id: "past-opensport",
              title: "Open Sport Vevey",
              emoji: "🏀", interest: .sports,
              sessions: [.on(21, 11, (18, 30), (20, 0))],
              place: place("opensport"), maxGroup: 30,
              attendeeIDs: ["noah", "sofia", "elif", "mateo"], hostID: "luca",
              languages: [.fr, .en],
              blurb: String(localized: "Open sports session in Vevey for ages 10–25."),
              expect: [], iceBreaker: "", starters: [], seededChat: [],
              minAge: 10, maxAge: 25,
              organiser: "Ville de Vevey · Open Sport"),
        Event(id: "past-boardgames",
              title: "Accueil Jeunes",
              emoji: "🛋️", interest: .games,
              sessions: [.on(26, 11, (16, 30), (20, 0))],
              place: place("pommedor"), maxGroup: 30,
              attendeeIDs: ["chloe", "yuki"], hostID: "chloe",
              languages: [.fr, .en],
              blurb: String(localized: "Vevey's free drop-in youth space for 13–17."),
              expect: [], iceBreaker: "", starters: [], seededChat: [],
              price: 0, minAge: 13, maxAge: 17,
              organiser: "Ville de Vevey · Animation-Jeunesse"),

        Event(id: "opensport",
              title: "Open Sport Vevey",
              emoji: "🏀", interest: .sports,
              sessions: [.on(28, 11, (18, 30), (20, 0)),
                         .on(3, 12, (16, 45), (18, 0)), .on(3, 12, (18, 0), (19, 15)),
                         .on(5, 12, (18, 30), (20, 0)),
                         .on(10, 12, (16, 45), (18, 0)), .on(10, 12, (18, 0), (19, 15))],
              place: place("opensport"), maxGroup: 30,
              attendeeIDs: ["luca", "noah", "elif", "mateo", "amara"], hostID: "luca",
              languages: [.fr, .en],
              blurb: String(localized: "Open sports sessions in Vevey's gyms for ages 10–25. Just turn up and play."),
              expect: [
                String(localized: "Mixed sports, open to all levels"),
                String(localized: "In one of Vevey's sports halls: Subriez, Aviron or Tilleuls. Check the hall for your date"),
                String(localized: "Bring sports clothes, indoor shoes and water"),
              ],
              iceBreaker: String(localized: "What's a sport you've always wanted to try?"),
              starters: [
                String(localized: "First time coming, go easy on me 😅"),
                String(localized: "Which hall is it this week?"),
                String(localized: "Anyone walking from the station?"),
              ],
              seededChat: [
                ChatMessage(senderID: "luca", text: String(localized: "Who's in for Saturday? 🏀")),
                ChatMessage(senderID: "elif", text: String(localized: "me!! bringing water for everyone")),
                ChatMessage(senderID: "noah", text: String(localized: "Let's do teams when we get there")),
              ],
              minAge: 10, maxAge: 25,
              organiser: "Ville de Vevey · Open Sport"),

        Event(id: "fb-younger",
              title: "Football & basketball (12–15)",
              emoji: "⚽️", interest: .sports,
              sessions: [.on(29, 11, (14, 0), (15, 15)), .on(6, 12, (14, 0), (15, 15))],
              place: place("opensport"), maxGroup: 24,
              attendeeIDs: ["yuki"], hostID: "yuki",
              languages: [.fr, .en],
              blurb: String(localized: "Sunday football and basketball for ages 12–15, part of Open Sport Vevey."),
              expect: [
                String(localized: "Football and basketball, all levels"),
                String(localized: "Hall varies between Subriez, Aviron and Tilleuls. Check before you go"),
                String(localized: "Indoor shoes needed"),
              ],
              iceBreaker: String(localized: "Football or basketball, pick one!"),
              starters: [
                String(localized: "Anyone want to team up?"),
                String(localized: "Is it ok if I'm a beginner?"),
                String(localized: "See you Sunday 👋"),
              ],
              seededChat: [ChatMessage(senderID: "yuki", text: String(localized: "First time going, anyone else?"))],
              minAge: 12, maxAge: 15,
              organiser: "Ville de Vevey · Open Sport"),

        Event(id: "fb-older",
              title: "Football & basketball (16+)",
              emoji: "🏀", interest: .sports,
              sessions: [.on(29, 11, (15, 30), (16, 45)), .on(6, 12, (15, 30), (16, 45))],
              place: place("opensport"), maxGroup: 24,
              attendeeIDs: ["mateo", "noah", "jonas", "luca"], hostID: "mateo",
              languages: [.fr, .en, .es],
              blurb: String(localized: "Sunday football and basketball for 16+, part of Open Sport Vevey."),
              expect: [
                String(localized: "Pick-up games, teams made on the spot"),
                String(localized: "Hall varies between Subriez, Aviron and Tilleuls. Check before you go"),
                String(localized: "Indoor shoes needed"),
              ],
              iceBreaker: String(localized: "Who's your favourite athlete, any sport?"),
              starters: [
                String(localized: "Need one more player?"),
                String(localized: "I'm short but fast 😂"),
                String(localized: "Be there in 5"),
              ],
              seededChat: [ChatMessage(senderID: "mateo", text: String(localized: "We need 2 more for basketball 🏀"))],
              minAge: 16,
              organiser: "Ville de Vevey · Open Sport"),

        Event(id: "accueil",
              title: "Accueil Jeunes",
              emoji: "🛋️", interest: .games,
              sessions: [.on(2, 12, (14, 30), (18, 30)), .on(3, 12, (16, 30), (20, 0)),
                         .on(9, 12, (14, 30), (18, 30)), .on(10, 12, (16, 30), (20, 0))],
              place: place("pommedor"), maxGroup: 30,
              attendeeIDs: ["chloe", "maya", "elif"], hostID: "chloe",
              languages: [.fr, .en],
              blurb: String(localized: "Vevey's free drop-in youth space for 13–17. Come hang out, play games, chill with youth workers around."),
              expect: [
                String(localized: "Free, no registration, come and go"),
                String(localized: "Games, music and a place to chill"),
                String(localized: "Youth workers on site"),
              ],
              iceBreaker: String(localized: "What's your go-to game when you're bored?"),
              starters: [
                String(localized: "Is anyone there right now?"),
                String(localized: "Anyone up for ping-pong?"),
                String(localized: "First time going, what's it like?"),
              ],
              seededChat: [ChatMessage(senderID: "chloe", text: String(localized: "I'll be there Wednesday after school 🙌"))],
              price: 0, minAge: 13, maxAge: 17,
              organiser: "Ville de Vevey · Animation-Jeunesse", sourceURL: veveyYouth),

        Event(id: "boxe",
              title: "Boxe Lab",
              emoji: "🥊", interest: .sports,
              sessions: [.on(10, 12, (18, 0), (19, 30))],
              place: place("cadet"), maxGroup: 16,
              attendeeIDs: ["yuki", "amara"], hostID: "amara",
              languages: [.fr],
              blurb: String(localized: "Supervised recreational boxing classes for ages 12–16."),
              expect: [
                String(localized: "Recreational, no sparring experience needed"),
                String(localized: "Supervised by coaches"),
                String(localized: "Free, but you need to register first"),
              ],
              iceBreaker: String(localized: "What gets you hyped before sport?"),
              starters: [
                String(localized: "Did everyone register?"),
                String(localized: "Never boxed before 😬"),
                String(localized: "What should I wear?"),
              ],
              seededChat: [ChatMessage(senderID: "amara", text: String(localized: "Registered! Who else is coming? 🥊"))],
              price: 0, priceNote: String(localized: "Free · registration required"),
              minAge: 12, maxAge: 16, registrationRequired: true,
              organiser: "La Tour-de-Peilz"),

        Event(id: "pixel",
              title: "Pixel Academy",
              emoji: "🎮", interest: .games,
              sessions: [.from(16, 12, (13, 30))],
              place: place("biblio"), maxGroup: 12,
              attendeeIDs: ["jonas", "yuki"], hostID: "jonas",
              languages: [.fr],
              blurb: String(localized: "Video games afternoon at Vevey's library."),
              expect: [
                String(localized: "Video games at the library"),
                String(localized: "Check the library's page for ages and sign-up"),
              ],
              iceBreaker: String(localized: "Which game could you play forever?"),
              starters: [
                String(localized: "Anyone going after school?"),
                String(localized: "Mario Kart rematch? 🏎️"),
              ],
              seededChat: [ChatMessage(senderID: "jonas", text: String(localized: "Going straight after school 🎮"))],
              organiser: "Bibliothèque municipale de Vevey"),

        Event(id: "boardgames",
              title: "Ça joue ou bien ? Board games night",
              emoji: "🎲", interest: .games,
              sessions: [.from(16, 12, (18, 30))],
              place: place("biblio"), maxGroup: 20,
              attendeeIDs: ["yuki", "luca", "maya"], hostID: "yuki",
              languages: [.fr, .en],
              blurb: String(localized: "Board games evening at Vevey's library."),
              expect: [
                String(localized: "Lots of games to try, rules explained"),
                String(localized: "Check the library's page for details"),
              ],
              iceBreaker: String(localized: "Which game makes you way too competitive?"),
              starters: [
                String(localized: "Never played Catan, is that ok?"),
                String(localized: "Team up for the first game?"),
              ],
              seededChat: [ChatMessage(senderID: "yuki", text: String(localized: "Saving a table by the window 😄"))],
              organiser: "Bibliothèque municipale de Vevey"),

        Event(id: "noel",
              title: "Montreux Noël Christmas market",
              emoji: "🎄", interest: .food,
              sessions: noelSessions(from: (27, 11), to: (20, 12)),
              place: place("noel"), maxGroup: 12,
              attendeeIDs: ["sofia", "noah", "elif", "amara", "chloe"], hostID: "sofia",
              languages: [.en, .fr, .it],
              blurb: String(localized: "150+ chalets on the lake, the flying Santa, a big wheel and lots of food. Free entry."),
              expect: [
                String(localized: "Free entry, food and drinks to buy"),
                String(localized: "Santa flies over the market in the evening"),
                String(localized: "Free buses 201 & 204 on weekends from 13:00"),
              ],
              iceBreaker: String(localized: "Best Christmas market snack, go!"),
              starters: [
                String(localized: "Meet at the big wheel?"),
                String(localized: "Who's getting churros? 😋"),
                String(localized: "What time does Santa fly?"),
              ],
              seededChat: [
                ChatMessage(senderID: "sofia", text: String(localized: "Meet at the big wheel at 17:00? 🎡")),
                ChatMessage(senderID: "noah", text: String(localized: "I'm in, I want to see the flying Santa")),
              ],
              price: 0, priceNote: String(localized: "Free entry"),
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "santacruise",
              title: "Flying Santa Cruise",
              emoji: "🎅", interest: .outdoors,
              sessions: [.on(28, 11, (15, 45), (19, 40)), .on(5, 12, (15, 45), (19, 40)),
                         .on(12, 12, (15, 45), (19, 40)), .on(19, 12, (15, 45), (19, 40))],
              place: place("cgn"), maxGroup: 8,
              attendeeIDs: ["maya", "sofia"], hostID: "maya",
              languages: [.en, .fr],
              blurb: String(localized: "A Belle Époque boat trip on Lake Geneva where Santa flies from the boat. Four cruises per evening."),
              expect: [
                String(localized: "Cruises at 15:45, 16:45, 17:45 and 18:45 (about 55 min)"),
                String(localized: "Tickets on cgn.ch"),
                String(localized: "Family show, dress warm"),
              ],
              iceBreaker: String(localized: "Lake in winter: magical or freezing?"),
              starters: [
                String(localized: "Which cruise are you booking?"),
                String(localized: "Is it worth it? 👀"),
              ],
              seededChat: [ChatMessage(senderID: "maya", text: String(localized: "Booked the 17:45 one 🎅"))],
              priceNote: String(localized: "Ticketed · book on cgn.ch"),
              registrationRequired: true,
              organiser: "Montreux Noël × CGN", sourceURL: URL(string: "https://www.montreuxnoel.com/en/event/flying-santa-cruise-7/")),

        Event(id: "karaoke",
              title: "Karaoke at Montreux Noël",
              emoji: "🎤", interest: .music,
              sessions: [.dateOnly(30, 11), .dateOnly(1, 12), .dateOnly(7, 12), .dateOnly(8, 12)],
              place: place("lilo"), maxGroup: 15,
              attendeeIDs: ["chloe", "sofia", "elif", "noah"], hostID: "chloe",
              languages: [.en, .fr],
              blurb: String(localized: "Karaoke nights on the Christmas market. Sing, scream, or just cheer."),
              expect: [
                String(localized: "Interactive entertainment, all welcome to sing"),
                String(localized: "Times not published yet. Check the Montreux Noël site"),
              ],
              iceBreaker: String(localized: "What's your go-to karaoke song?"),
              starters: [
                String(localized: "Duet anyone? 🎤"),
                String(localized: "I'll only do group songs 😅"),
              ],
              seededChat: [ChatMessage(senderID: "chloe", text: String(localized: "Mic is ready, are you? 🎤"))],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "malle",
              title: "La Malle à Mamie",
              emoji: "🪕", interest: .music,
              sessions: [.dateOnly(28, 11)],
              place: place("lilo"), maxGroup: 15,
              attendeeIDs: ["luca", "chloe"], hostID: "luca",
              languages: [.fr],
              blurb: String(localized: "Folk music live on the Christmas market."),
              expect: [String(localized: "Live folk music"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "What song is stuck in your head right now?"),
              starters: [String(localized: "Who's going after the market?")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "melodie",
              title: "Melodie",
              emoji: "🎶", interest: .music,
              sessions: [.dateOnly(29, 11)],
              place: place("lilo"), maxGroup: 15,
              attendeeIDs: ["elif"], hostID: "elif",
              languages: [.fr, .en],
              blurb: String(localized: "Live music on the Christmas market."),
              expect: [String(localized: "Live music"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "Best concert you've ever been to?"),
              starters: [String(localized: "Anyone going Sunday?")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "akazaz",
              title: "DJ Akazaz",
              emoji: "🎧", interest: .music,
              sessions: [.dateOnly(4, 12)],
              place: place("lilo"), maxGroup: 20,
              attendeeIDs: ["noah", "mateo", "amara"], hostID: "noah",
              languages: [.en, .fr],
              blurb: String(localized: "DJ set on the Christmas market."),
              expect: [String(localized: "DJ / music"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "Name a song that always gets you dancing"),
              starters: [String(localized: "Who's coming Friday? 🎧")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "azure",
              title: "Azure – live jazz",
              emoji: "🎷", interest: .music,
              sessions: [.dateOnly(5, 12)],
              place: place("lilo"), maxGroup: 15,
              attendeeIDs: ["maya", "luca"], hostID: "maya",
              languages: [.en, .fr],
              blurb: String(localized: "Jazz live on the Christmas market."),
              expect: [String(localized: "Live jazz"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "Jazz: love it or never tried it?"),
              starters: [String(localized: "Going after the Santa cruise?")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "flowfusion",
              title: "Flow Fusion",
              emoji: "🎵", interest: .music,
              sessions: [.dateOnly(6, 12)],
              place: place("lilo"), maxGroup: 15,
              attendeeIDs: ["sofia"], hostID: "sofia",
              languages: [.en, .fr],
              blurb: String(localized: "Live music on the Christmas market."),
              expect: [String(localized: "Live music"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "What are you listening to on repeat?"),
              starters: [String(localized: "Sunday market + music?")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "aito",
              title: "DJ Aïto",
              emoji: "🎧", interest: .music,
              sessions: [.dateOnly(11, 12)],
              place: place("lilo"), maxGroup: 20,
              attendeeIDs: ["mateo", "jonas"], hostID: "mateo",
              languages: [.en, .fr],
              blurb: String(localized: "DJ set on the Christmas market."),
              expect: [String(localized: "DJ / music"), String(localized: "Time not published yet")],
              iceBreaker: String(localized: "Best song to end a night with?"),
              starters: [String(localized: "Who's coming? 🎧")],
              seededChat: [],
              organiser: "Montreux Noël", sourceURL: montreuxNoel),

        Event(id: "chillon",
              title: "Medieval Christmas at Chillon",
              emoji: "🏰", interest: .art,
              sessions: [.on(28, 11, (10, 0), (17, 0)), .on(29, 11, (10, 0), (17, 0)),
                         .on(5, 12, (10, 0), (17, 0)), .on(6, 12, (10, 0), (17, 0)),
                         .on(12, 12, (10, 0), (17, 0)), .on(13, 12, (10, 0), (17, 0))],
              place: place("chillon"), maxGroup: 10,
              attendeeIDs: ["maya", "amara", "chloe"], hostID: "maya",
              languages: [.fr, .en],
              blurb: String(localized: "Christmas weekends in medieval style at the Château de Chillon."),
              expect: [
                String(localized: "Medieval Christmas activities in the castle"),
                String(localized: "Some activities have a fee, check chillon.ch"),
                String(localized: "Nice lakeside walk from Montreux"),
              ],
              iceBreaker: String(localized: "If you lived in a castle, which room would be yours?"),
              starters: [
                String(localized: "Walk there from Montreux together?"),
                String(localized: "Saturday or Sunday?"),
              ],
              seededChat: [ChatMessage(senderID: "maya", text: String(localized: "Bringing my sketchbook 🏰"))],
              priceNote: String(localized: "Castle entry and some activities are paid"),
              organiser: "Château de Chillon",
              sourceURL: URL(string: "https://www.chillon.ch/en/monagenda/medieval-christmas-at-the-castle/")),
    ]
}
