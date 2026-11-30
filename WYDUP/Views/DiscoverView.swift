import SwiftUI
import MapKit

// MARK: - Discover: full-screen heat map + picked for you

struct DiscoverView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        NavigationStack(path: $state.discoverPath) {
            HeatMapScreen()
                .toolbar(.hidden, for: .navigationBar)
                .withRoutes()
        }
    }
}

/// The whole Riviera, Vevey to Chillon.
private let rivieraRegion = MKCoordinateRegion(
    center: CLLocationCoordinate2D(latitude: 46.4380, longitude: 6.8830),
    span: MKCoordinateSpan(latitudeDelta: 0.055, longitudeDelta: 0.135))

struct EventCluster: Identifiable {
    let events: [Event]
    var id: String { events.map(\.id).sorted().joined(separator: "|") }
    var center: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: events.map(\.place.lat).reduce(0, +) / Double(events.count),
                               longitude: events.map(\.place.lon).reduce(0, +) / Double(events.count))
    }
    var liveCount: Int { events.filter(\.isLive).count }
    var going: Int { events.reduce(0) { $0 + $1.attendeeIDs.count } }
    var areaName: String {
        let towns = events.map(\.place.town)
        let top = Town.allCases.max { a, b in towns.filter { $0 == a }.count < towns.filter { $0 == b }.count }
        return top?.label ?? ""
    }
}

/// Groups events that sit close together at the current zoom level,
/// then keeps merging groups until no two bubbles would overlap on screen.
func makeClusters(_ events: [Event], span: Double) -> [EventCluster] {
    let threshold = span * 0.085
    func center(_ g: [Event]) -> (Double, Double) {
        (g.map(\.place.lat).reduce(0, +) / Double(g.count), g.map(\.place.lon).reduce(0, +) / Double(g.count))
    }
    func close(_ a: (Double, Double), _ b: (Double, Double)) -> Bool {
        abs(a.0 - b.0) < threshold && abs(a.1 - b.1) * 0.69 < threshold
    }
    var groups: [[Event]] = events.map { [$0] }
    var merged = true
    while merged {
        merged = false
        outer: for i in groups.indices {
            for j in groups.indices where j > i && close(center(groups[i]), center(groups[j])) {
                groups[i] += groups[j]
                groups.remove(at: j)
                merged = true
                break outer
            }
        }
    }
    return groups.map(EventCluster.init)
}

private struct HeatMapScreen: View {
    @Environment(AppState.self) private var state
    @State private var camera: MapCameraPosition = .region(rivieraRegion)
    @State private var span: Double = 0.13
    @State private var selectedEventID: String?
    @State private var openCluster: EventCluster?
    @State private var pendingRoute: Route?
    @State private var showFilters = false
    @State private var currentPick: String?

    private var currentIndex: Int {
        state.pickedForYou.prefix(8).firstIndex { $0.id == currentPick } ?? 0
    }

    private var deviceTopInset: CGFloat {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets.top ?? 59
    }

    private var clusters: [EventCluster] { makeClusters(state.visibleEvents, span: span) }

    var body: some View {
        Color.clear
            .background { map.ignoresSafeArea() }
            .overlay(alignment: .top) {
                // Pinned to the device's real top edge (status bar), not the
                // navigation container's inset, which can include a hidden bar.
                header.padding(.top, deviceTopInset)
            }
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .bottom) { bottom }
            .background(Color.canvas)
        .sheet(item: $openCluster, onDismiss: {
            if let r = pendingRoute { state.discoverPath.append(r); pendingRoute = nil }
        }) { cluster in
            HappeningHereSheet(cluster: cluster) { id in
                pendingRoute = .event(id)
                openCluster = nil
            }
            .presentationDetents([.medium, .large])
            .presentationCornerRadius(28)
        }
        .sheet(isPresented: $showFilters) {
            FilterSheet()
                .presentationDetents([.large])
                .presentationCornerRadius(28)
        }
        .onChange(of: state.filters) { selectedEventID = nil }
        .onChange(of: state.parentalControl) { selectedEventID = nil }
    }

    // MARK: Map

    private var map: some View {
        Map(position: $camera, interactionModes: [.pan, .zoom]) {
            ForEach(clusters) { c in
                Annotation("", coordinate: c.center, anchor: .bottom) {
                    if c.events.count == 1, let e = c.events.first {
                        EventPin(event: e, selected: selectedEventID == e.id)
                            .onTapGesture {
                                withAnimation(.spring(duration: 0.35)) {
                                    selectedEventID = selectedEventID == e.id ? nil : e.id
                                }
                            }
                    } else {
                        HeatBubble(cluster: c)
                            .onTapGesture { open(c) }
                    }
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
        .mapControls { }
        .onMapCameraChange(frequency: .onEnd) { ctx in
            withAnimation(.spring(duration: 0.4)) { span = ctx.region.span.latitudeDelta }
        }
    }

    private func open(_ c: EventCluster) {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        selectedEventID = nil
        withAnimation(.easeInOut(duration: 0.6)) {
            // Zoom in and keep the bubble in the top half, above the sheet.
            let newSpan = span / 3.5
            camera = .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: c.center.latitude - newSpan * 0.22, longitude: c.center.longitude),
                span: MKCoordinateSpan(latitudeDelta: newSpan, longitudeDelta: newSpan)))
        }
        openCluster = c
    }

    // MARK: Header

    private var header: some View {
        @Bindable var state = state
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hey \(state.name)")
                        .font(Fonts.text(14, .medium))
                        .foregroundStyle(Color.softText)
                    Text("What you doing?")
                        .poster(40)
                        .foregroundStyle(Color.ink)
                }
                Spacer()
                Button { state.tab = .me } label: { Avatar(person: state.me, size: 42) }
                    .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button { showFilters = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "slider.horizontal.3")
                            Text("Filters")
                            if state.filters.activeCount + (state.parentalControl ? 1 : 0) > 0 {
                                Text("\(state.filters.activeCount + (state.parentalControl ? 1 : 0))")
                                    .font(Fonts.text(11, .bold))
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(Color.cream, in: Capsule())
                                    .foregroundStyle(Color.brandRed)
                            }
                        }
                        .font(Fonts.text(13, .bold))
                        .foregroundStyle(Color.cream)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.ink, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    quickChip(label: String(localized: "🔥 \(state.events.filter(\.isLive).count) live now"),
                              on: state.filters.when == .now) {
                        state.filters.when = state.filters.when == .now ? nil : .now
                    }
                    quickChip(label: String(localized: "Free"), on: state.filters.price == .free) {
                        state.filters.price = state.filters.price == .free ? nil : .free
                    }
                    Menu {
                        Button("Anywhere") { state.filters.area = nil; zoom(to: nil) }
                        ForEach(Town.allCases.filter { t in state.allPlaces.contains { $0.town == t } }, id: \.self) { t in
                            Button(t.label) { state.filters.area = t; zoom(to: t) }
                        }
                    } label: {
                        Chip(label: state.filters.area.map { "📍 \($0.label)" } ?? String(localized: "📍 Area"),
                             selected: state.filters.area != nil, compact: true)
                    }
                    quickChip(label: String(localized: "✨ My interests"), on: state.filters.onlyMyInterests) {
                        state.filters.onlyMyInterests.toggle()
                    }
                }
                .padding(.vertical, 2)
            }

            HStack(spacing: 6) {
                Image(systemName: "location.slash.fill")
                Text("You're never on the map. Only public meeting spots are.")
            }
            .font(Fonts.text(11, .semibold))
            .foregroundStyle(Color.softText)
        }
        .padding(18)
        .background(Color.canvas, in: RoundedRectangle(cornerRadius: 30))
        .shadow(color: .black.opacity(0.10), radius: 20, y: 8)
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private func quickChip(label: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy) { action() } }) {
            Chip(label: label, selected: on, compact: true)
        }
        .buttonStyle(.plain)
    }

    private func zoom(to town: Town?) {
        let region: MKCoordinateRegion
        if let town {
            let pts = state.allPlaces.filter { $0.town == town }
            let lat = pts.map(\.lat).reduce(0, +) / Double(pts.count)
            let lon = pts.map(\.lon).reduce(0, +) / Double(pts.count)
            region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: lat - 0.006, longitude: lon),
                                        span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025))
        } else {
            region = rivieraRegion
        }
        withAnimation(.easeInOut(duration: 0.7)) { camera = .region(region) }
    }

    // MARK: Bottom

    @ViewBuilder
    private var bottom: some View {
        VStack(alignment: .trailing, spacing: 10) {
            Button { zoom(to: state.filters.area) } label: {
                Image(systemName: "arrow.down.right.and.arrow.up.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44)
                    .background(Color.cream, in: Circle())
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
            }
            .accessibilityLabel(Text("Show the whole Riviera"))
            .padding(.trailing, 16)

            if let id = selectedEventID, let e = state.event(id) {
                Button { state.discoverPath.append(.event(e.id)) } label: {
                    CompactEventCard(event: e)
                        .shadow(color: .black.opacity(0.14), radius: 12, y: 5)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                pickedCarousel
            }
        }
        .padding(.bottom, 68)
    }

    private var pickedCarousel: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Slim label row: small pills floating on the map.
            HStack(spacing: 6) {
                Text("Picked for you")
                    .poster(16)
                    .foregroundStyle(Color.cream)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.ink, in: Capsule())
                if !state.pickedForYou.isEmpty {
                    Text("\(currentIndex + 1)/\(min(8, state.pickedForYou.count))")
                        .font(Fonts.number(13))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color.cream, in: Capsule())
                }
                Spacer()
                if !state.pickedForYou.isEmpty {
                    Button("See all \(state.pickedForYou.count)") { state.discoverPath.append(.allPicks) }
                        .font(Fonts.text(13, .bold))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.cream, in: Capsule())
                }
            }
            .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
            .padding(.horizontal, 16)

            if state.pickedForYou.isEmpty {
                VStack(spacing: 8) {
                    Text("Nothing matches those filters 🤔").font(Fonts.text(15, .semibold))
                    Button("Clear filters") {
                        withAnimation { state.filters = Filters(); state.parentalControl = false }
                    }
                    .font(Fonts.text(15, .bold))
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(Color.cream, in: RoundedRectangle(cornerRadius: 22))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .bottom, spacing: 12) {
                        ForEach(Array(state.pickedForYou.prefix(8).enumerated()), id: \.element.id) { idx, e in
                            NavigationLink(value: Route.event(e.id)) {
                                CompactEventCard(event: e, isTopPick: idx == 0 && !state.filters.isActive)
                                    .frame(width: 330)
                                    .shadow(color: .black.opacity(0.14), radius: 10, y: 5)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.bottom, 8)
                }
                .scrollPosition(id: $currentPick)
                .scrollTargetBehavior(.viewAligned)
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Compact card (one row, for the map)

struct CompactEventCard: View {
    @Environment(AppState.self) private var state
    let event: Event
    var isTopPick = false

    var body: some View {
        HStack(spacing: 12) {
            InterestMascot(interest: event.interest, animated: false, showGround: false)
                .padding(4)
                .frame(width: 58, height: 58)
                .background(Color.cream, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    if isTopPick { badge(String(localized: "Top pick")) }
                    if event.isLive { badge(String(localized: "LIVE")) }
                    if state.joined.contains(event.id) || event.createdByMe {
                        badge(event.createdByMe ? String(localized: "Your event") : String(localized: "You're in"))
                    }
                }
                Text(event.title)
                    .poster(22)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(event.whenText) · \(event.place.town.label) · \(event.priceText)")
                    .font(Fonts.text(12, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.7))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            VStack(spacing: -4) {
                Text("\(state.goingCount(event))").bigNumber(34)
                Text("going").font(Fonts.text(10, .medium)).foregroundStyle(Color.ink.opacity(0.6))
            }
            .foregroundStyle(Color.ink)
        }
        .padding(.leading, 10).padding(.trailing, 14).padding(.vertical, 10)
        .background(event.interest.color, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.ink, lineWidth: isTopPick ? 2 : 0))
        .contentShape(RoundedRectangle(cornerRadius: 26))
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(Color.cream)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Color.ink, in: Capsule())
    }
}

// MARK: - Map pieces

/// A small pointer under a map sticker, tip at the exact spot.
private struct StickerTail: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.midX - r.width * 0.1, y: r.midY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX + r.width * 0.1, y: r.midY))
            p.closeSubpath()
        }
    }
}

/// A tiny flat face in an interest colour, for map stickers.
struct MiniFace: View {
    let color: Color
    var happy = true

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(color))
            let ink = GraphicsContext.Shading.color(.ink)
            let lw = max(1.3, w * 0.065)
            let y = w * 0.44, e = w * 0.09
            for x in [w * 0.36, w * 0.64] {
                if happy {
                    var p = Path()
                    p.move(to: CGPoint(x: x - e, y: y))
                    p.addQuadCurve(to: CGPoint(x: x + e, y: y), control: CGPoint(x: x, y: y - e * 1.8))
                    ctx.stroke(p, with: ink, style: StrokeStyle(lineWidth: lw, lineCap: .round))
                } else {
                    ctx.fill(Path(ellipseIn: CGRect(x: x - e * 0.7, y: y - e * 0.7, width: e * 1.4, height: e * 1.4)), with: ink)
                }
            }
            var m = Path()
            m.move(to: CGPoint(x: w * 0.4, y: w * 0.6))
            m.addQuadCurve(to: CGPoint(x: w * 0.6, y: w * 0.6), control: CGPoint(x: w * 0.5, y: w * 0.74))
            ctx.stroke(m, with: ink, style: StrokeStyle(lineWidth: lw, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

/// Blinking red dot for things happening right now.
private struct LiveDot: View {
    @State private var on = false
    var body: some View {
        Circle().fill(Color.brandRed)
            .frame(width: 8, height: 8)
            .opacity(on ? 1 : 0.25)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { on = true }
            }
    }
}

/// A group of plans close together: a cream sticker with stacked mascot heads,
/// a big number and a flat heat glow on the map underneath.
struct HeatBubble: View {
    let cluster: EventCluster
    @State private var breathe = false

    private var count: Int { cluster.events.count }
    private var live: Int { cluster.liveCount }
    private var heads: [Interest] {
        var seen: [Interest] = []
        for e in cluster.events where !seen.contains(e.interest) { seen.append(e.interest) }
        return Array(seen.prefix(3))
    }

    var body: some View {
        let glow = min(90 + CGFloat(count) * 12, 180)
        VStack(spacing: -1) {
            HStack(spacing: 8) {
                HStack(spacing: -10) {
                    ForEach(Array(heads.enumerated()), id: \.offset) { i, interest in
                        MiniFace(color: interest.color, happy: i % 2 == 0)
                            .frame(width: 30, height: 30)
                            .overlay(Circle().stroke(Color.cream, lineWidth: 2))
                            .zIndex(Double(heads.count - i))
                    }
                }
                VStack(alignment: .leading, spacing: -4) {
                    Text("\(count)").poster(28).foregroundStyle(Color.ink)
                    HStack(spacing: 4) {
                        if live > 0 {
                            LiveDot()
                            Text("\(live) live").font(.system(size: 10, weight: .heavy)).foregroundStyle(Color.brandRed)
                        } else {
                            Text("plans").font(.system(size: 10, weight: .bold)).foregroundStyle(Color.softText)
                        }
                    }
                }
            }
            .padding(.leading, 6).padding(.trailing, 12).padding(.vertical, 6)
            .background(Color.cream, in: Capsule())
            .overlay(Capsule().stroke(Color.ink, lineWidth: 2))
            StickerTail()
                .fill(Color.ink)
                .frame(width: 16, height: 10)
        }
        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
        // Heat: crisp red rings rippling out from the exact spot (the tail tip).
        // More plans = bigger rings; live plans ripple faster.
        .background(alignment: .bottom) {
            ZStack {
                ForEach(0..<2) { i in
                    Circle()
                        .stroke(Color.brandRed, lineWidth: 2.5)
                        .frame(width: glow, height: glow)
                        .scaleEffect(breathe ? 1.0 : 0.25)
                        .opacity(breathe ? 0 : 0.9)
                        .animation(.easeOut(duration: live > 0 ? 1.6 : 2.8)
                                    .repeatForever(autoreverses: false)
                                    .delay(Double(i) * (live > 0 ? 0.8 : 1.4)), value: breathe)
                }
                Circle().fill(Color.brandRed).frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.cream, lineWidth: 2))
            }
            .offset(y: glow / 2)
            .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onAppear { breathe = true }
        .accessibilityElement()
        .accessibilityLabel(Text("\(count) plans here, \(live) live now"))
        .accessibilityAddTraits(.isButton)
    }
}

/// One plan: a speech-bubble sticker with its mascot and time.
struct EventPin: View {
    let event: Event
    var selected = false

    /// "18:30" today, otherwise "Sat 10:00" (or just "Sat" if the time isn't published).
    private var pinLabel: String {
        let s = event.next
        let isToday = Clock.calendar.isDate(s.start, inSameDayAs: Clock.now)
        let f = DateFormatter()
        f.timeZone = Clock.zone
        f.setLocalizedDateFormatFromTemplate("EEE")
        let day = f.string(from: s.start)
        if !s.timeKnown { return isToday ? String(localized: "Today") : day }
        return isToday ? Clock.hm(s.start) : "\(day) \(Clock.hm(s.start))"
    }

    var body: some View {
        let bg: Color = selected ? .ink : .cream
        let fg: Color = selected ? .cream : .ink
        VStack(spacing: -1) {
            HStack(spacing: 6) {
                MiniFace(color: event.interest.color, happy: true)
                    .frame(width: 30, height: 30)
                if event.isLive {
                    HStack(spacing: 4) {
                        LiveDot()
                        Text("NOW").poster(17).foregroundStyle(selected ? Color.cream : Color.brandRed)
                    }
                } else {
                    Text(pinLabel)
                        .poster(17).foregroundStyle(fg)
                }
            }
            .padding(.leading, 4).padding(.trailing, 10).padding(.vertical, 4)
            .background(bg, in: Capsule())
            .overlay(Capsule().stroke(Color.ink, lineWidth: 2))
            StickerTail()
                .fill(Color.ink)
                .frame(width: 14, height: 9)
        }
        .scaleEffect(selected ? 1.15 : 1, anchor: .bottom)
        .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        .animation(.spring(duration: 0.3, bounce: 0.4), value: selected)
        .contentShape(Rectangle())
        .accessibilityElement()
        .accessibilityLabel(Text(event.title))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - "Happening here" sheet

private struct HappeningHereSheet: View {
    @Environment(AppState.self) private var state
    let cluster: EventCluster
    let onSelect: (String) -> Void

    var body: some View {
        let events = cluster.events.sorted { ($0.isLive ? 0 : 1, -state.score($0)) < ($1.isLive ? 0 : 1, -state.score($1)) }
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow(text: "Happening around \(cluster.areaName)")
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(cluster.events.count)").bigNumber(64)
                    Text("plans, \(cluster.going) people going")
                        .display(22)
                }
                    .foregroundStyle(Color.ink)
                if cluster.liveCount > 0 {
                    Text("🔥 \(cluster.liveCount) happening right now")
                        .font(Fonts.text(14, .bold))
                        .foregroundStyle(Color.brandRed)
                }
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(events) { e in
                        Button { onSelect(e.id) } label: { HereRow(event: e) }
                            .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .background(Color.canvas.ignoresSafeArea())
    }
}

private struct HereRow: View {
    @Environment(AppState.self) private var state
    let event: Event

    var body: some View {
        HStack(spacing: 12) {
            InterestMascot(interest: event.interest, animated: false, showGround: false)
                .padding(4)
                .frame(width: 58, height: 58)
                .background(Color.cream, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title).font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                Text("\(event.whenText) · \(event.place.name)")
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(event.isLive ? Color.brandRed : Color.softText)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    AvatarStack(people: state.attendees(of: event), size: 22)
                    Text("\(state.goingCount(event)) going · \(event.priceText) · \(event.ageText)")
                        .font(Fonts.text(12, .semibold))
                        .foregroundStyle(Color.softText)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(Color.softText)
        }
        .padding(12)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Filters sheet

struct FilterSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var state = state
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    group("When") {
                        chip(String(localized: "Any time"), state.filters.when == nil) { state.filters.when = nil }
                        ForEach(WhenFilter.allCases) { w in
                            chip(w.label, state.filters.when == w) { state.filters.when = w }
                        }
                    }
                    group("Price") {
                        chip(String(localized: "Any price"), state.filters.price == nil) { state.filters.price = nil }
                        ForEach(PriceFilter.allCases) { p in
                            chip(p.label, state.filters.price == p) { state.filters.price = p }
                        }
                    }
                    group("Location") {
                        chip(String(localized: "Anywhere"), state.filters.area == nil) { state.filters.area = nil }
                        ForEach(Town.allCases.filter { t in state.allPlaces.contains { $0.town == t } }, id: \.self) { t in
                            chip(t.label, state.filters.area == t) { state.filters.area = t }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: "Your choices")
                        Toggle(isOn: $state.filters.onlyMyInterests) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Only my interests").font(Fonts.text(16, .semibold))
                                Text(state.me.interests.map { $0.emoji }.joined(separator: " "))
                                    .font(.system(size: 14))
                            }
                        }
                        .tint(.brandRed)
                        subgroup("Interest") {
                            chip(String(localized: "All"), state.filters.interest == nil) { state.filters.interest = nil }
                            ForEach(Interest.allCases) { i in
                                chip("\(i.emoji) \(i.label)", state.filters.interest == i) { state.filters.interest = i }
                            }
                        }
                        subgroup("Language") {
                            chip(String(localized: "Any"), state.filters.language == nil) { state.filters.language = nil }
                            ForEach(Language.allCases) { l in
                                chip("\(l.flag) \(l.code)", state.filters.language == l) { state.filters.language = l }
                            }
                        }
                        subgroup("Group size") {
                            chip(String(localized: "Any"), state.filters.size == nil) { state.filters.size = nil }
                            ForEach(GroupSize.allCases) { s in
                                chip(s.label, state.filters.size == s) { state.filters.size = s }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: "Age & parental control")
                        Toggle(isOn: $state.parentalControl) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Parental control").font(Fonts.text(16, .semibold))
                                Text("Only show plans made for your age (\(state.age)). Hides 16+ plans for younger teens.")
                                    .font(Fonts.text(13))
                                    .foregroundStyle(Color.softText)
                            }
                        }
                        .tint(.brandRed)
                    }
                    .padding(16)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
                }
                .padding(20)
                .padding(.bottom, 90)
            }
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") {
                        withAnimation { state.filters = Filters(); state.parentalControl = false }
                    }
                    .disabled(!state.filters.isActive && !state.parentalControl)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button { dismiss() } label: {
                    Text("Show \(state.visibleEvents.count) plans")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
            }
        }
    }

    private func group<C: View>(_ title: LocalizedStringKey, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: title)
            FlowLayout(spacing: 8) { content() }
        }
    }

    private func subgroup<C: View>(_ title: LocalizedStringKey, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
            FlowLayout(spacing: 8) { content() }
        }
    }

    private func chip(_ label: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { action() } } label: {
            Chip(label: label, selected: on, compact: true)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - All picks list (stacked, wallet-style)

struct PickedListView: View {
    @Environment(AppState.self) private var state
    @State private var showFilters = false

    var body: some View {
        let picks = state.pickedForYou
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .lastTextBaseline) {
                    Headline(lines: ["Picked", "for you"], size: 48)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(picks.count)").bigNumber(56)
                        Text("plans").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)

                VStack(spacing: -34) {
                    ForEach(Array(picks.enumerated()), id: \.element.id) { idx, e in
                        NavigationLink(value: Route.event(e.id)) {
                            StackCard(event: e)
                        }
                        .buttonStyle(.plain)
                        .zIndex(Double(idx))
                    }
                }
                .padding(.horizontal, 12)
            }
            .padding(.bottom, 40)
        }
        .background(Color.canvas.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showFilters = true } label: { Image(systemName: "slider.horizontal.3") }
            }
        }
        .sheet(isPresented: $showFilters) { FilterSheet() }
    }
}

/// One card in the stacked deck: flat interest colour, label, title, price.
private struct StackCard: View {
    @Environment(AppState.self) private var state
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                InterestMascot(interest: event.interest, animated: false, showGround: false)
                    .padding(3)
                    .frame(width: 44, height: 44)
                    .background(Color.cream, in: Circle())
                Spacer()
                if event.isLive {
                    Text("LIVE").font(.system(size: 11, weight: .heavy)).foregroundStyle(Color.cream)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.ink, in: Capsule())
                }
            }
            Text(event.interest.label)
                .font(Fonts.text(12, .medium))
                .foregroundStyle(Color.ink.opacity(0.6))
                .padding(.top, 6)
            HStack(alignment: .lastTextBaseline) {
                Text(event.title)
                    .poster(26)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                Spacer()
                Text(event.priceText)
                    .font(Fonts.text(19, .semibold))
                    .foregroundStyle(Color.ink)
            }
            Text("\(event.whenText) · \(event.place.town.label) · \(state.goingCount(event)) going")
                .font(Fonts.text(13, .medium))
                .foregroundStyle(Color.ink.opacity(0.65))
                .padding(.bottom, 34)
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .background(event.interest.color, in: RoundedRectangle(cornerRadius: 26))
        .shadow(color: .black.opacity(0.12), radius: 10, y: -2)
    }
}

// MARK: - Event card (flat colour block with a big number)

struct EventCard: View {
    @Environment(AppState.self) private var state
    let event: Event
    var isTopPick = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        if isTopPick { badge(String(localized: "Top pick")) }
                        if event.isLive { badge(String(localized: "LIVE")) }
                        if state.joined.contains(event.id) || event.createdByMe {
                            badge(event.createdByMe ? String(localized: "Your event") : String(localized: "You're in"))
                        }
                    }
                    Text(event.interest.label)
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(Color.ink.opacity(0.6))
                }
                Spacer()
                InterestMascot(interest: event.interest, showGround: false)
                    .padding(4)
                    .frame(width: 58, height: 58)
                    .background(Color.cream, in: Circle())
            }

            Text(event.title)
                .poster(30)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(event.whenText) · \(event.place.town.label)")
                        .font(Fonts.text(13, .semibold))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        AvatarStack(people: state.attendees(of: event), size: 26)
                        tag(event.priceText)
                        tag(event.ageText)
                    }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: -2) {
                    Text("\(state.goingCount(event))").bigNumber(52)
                    Text("going").font(Fonts.text(12, .medium)).foregroundStyle(Color.ink.opacity(0.6))
                }
                .foregroundStyle(Color.ink)
            }
            .padding(.top, 12)
        }
        .padding(18)
        .background(event.interest.color, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.ink, lineWidth: isTopPick ? 2.5 : 0))
        .contentShape(RoundedRectangle(cornerRadius: 28))
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Color.cream)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color.ink, in: Capsule())
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(Fonts.text(11, .semibold))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color.cream.opacity(0.7), in: Capsule())
            .fixedSize()
    }
}

struct AvatarStack: View {
    let people: [Person]
    var size: CGFloat = 30
    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(people.prefix(4)) { Avatar(person: $0, size: size) }
        }
    }
}

// MARK: - Shared navigation destinations

extension View {
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .event(let id): EventDetailView(eventID: id)
            case .chat(let id): ChatView(eventID: id)
            case .person(let id): PersonProfileView(personID: id)
            case .allPicks: PickedListView()
            case .dm(let id): DirectMessageView(personID: id)
            }
        }
    }
}
