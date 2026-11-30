import SwiftUI

struct EventDetailView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let eventID: String

    @State private var showJoined = false
    @State private var editing: Event?
    @State private var showReport = false

    var body: some View {
        if let e = state.event(eventID) {
            content(e)
        } else {
            Text("This plan isn't available anymore.")
                .font(Fonts.text(16))
        }
    }

    private func content(_ e: Event) -> some View {
        let isIn = state.joined.contains(e.id) || e.createdByMe
        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero(e)
                quickFacts(e)
                dates(e)
                meetingSpot(e)
                expect(e)
                if state.isOrganiser { goingCountOnly(e) } else { whoIsGoing(e) }
                infoSource(e)
                safetyNote
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ShareLink(item: "\(e.title) · \(e.whenText)") {
                        Label("Share with a friend", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { showReport = true } label: {
                        Label("Report this plan", systemImage: "flag")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if state.isOrganiser { organiserBar(e) } else { bottomBar(e, isIn: isIn) }
        }
        .sheet(isPresented: $showJoined) {
            JoinedSheet(event: e) {
                showJoined = false
                state.push(.chat(e.id))
            }
            .presentationDetents([.medium])
            .presentationCornerRadius(28)
        }
        .sheet(item: $editing) { ev in CreatePlanView(editing: ev) }
        .sheet(isPresented: $showReport) {
            ReportSheet(subject: e.title)
        }
    }

    // MARK: Sections

    private func hero(_ e: Event) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .topLeading) {
                Color.card
                // Big soft circle in the interest colour behind the buddy.
                Circle().fill(e.interest.color.opacity(0.35))
                    .frame(width: 300, height: 300)
                    .offset(x: 150, y: -90)
                InterestMascot(interest: e.interest)
                    .frame(width: 230, height: 230)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                Text(e.emoji)
                    .font(.system(size: 22))
                    .frame(width: 44, height: 44)
                    .background(Color.cream, in: Circle())
                    .padding(16)
            }
            .frame(height: 260)
            .clipShape(RoundedRectangle(cornerRadius: 32))

            HStack(spacing: 8) {
                if e.isLive {
                    Chip(label: String(localized: "LIVE now"), selected: true, compact: true)
                }
                Chip(label: e.interest.label, emoji: e.interest.emoji, compact: true)
                ForEach(e.languages) { Chip(label: $0.code, emoji: $0.flag, compact: true) }
            }
            Text(e.title)
                .poster(56)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(e.blurb)
                .font(Fonts.text(16))
                .foregroundStyle(Color.softText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Big numbers in a row, split by thin lines, like the references.
    private func quickFacts(_ e: Event) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            fact(label: String(localized: "Going"), value: "\(state.goingCount(e))", suffix: "/\(e.maxGroup)")
            Rectangle().fill(Color.line).frame(width: 1, height: 64)
            fact(label: e.isLive ? String(localized: "Live now") : e.dayText,
                 value: e.next.timeKnown ? Clock.hm(e.next.start) : "TBC", suffix: "")
            Rectangle().fill(Color.line).frame(width: 1, height: 64)
            fact(label: String(localized: "Ages"), value: e.ageText, suffix: "")
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }

    private func fact(label: String, value: String, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(Fonts.text(12, .medium)).foregroundStyle(Color.softText).lineLimit(1)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(value).bigNumber(36).foregroundStyle(Color.ink)
                Text(suffix).font(Fonts.text(15, .medium)).foregroundStyle(Color.softText)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
    }

    /// Every upcoming date, like a ticket stub list.
    private func dates(_ e: Event) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "Dates")
                Text(e.priceNote ?? e.priceText)
                    .font(Fonts.text(13, .bold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(e.interest.color, in: Capsule())
                    .fixedSize()
            }
            VStack(spacing: 0) {
                ForEach(Array(e.upcoming.prefix(8).enumerated()), id: \.offset) { i, s in
                    if i > 0 { Rectangle().fill(Color.line).frame(height: 1) }
                    HStack {
                        Text(Clock.dayLabel(s.start)).font(Fonts.text(15, .semibold)).foregroundStyle(Color.ink)
                        Spacer()
                        if s.isLive {
                            Text("LIVE").font(.system(size: 11, weight: .heavy)).foregroundStyle(Color.cream)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Color.brandRed, in: Capsule())
                        }
                        Text(s.timeText).font(Fonts.number(15)).foregroundStyle(Color.ink)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                }
                if e.upcoming.count > 8 {
                    Text("+\(e.upcoming.count - 8) more dates")
                        .font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                        .padding(.vertical, 10)
                }
            }
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
            if e.registrationRequired {
                Label("Registration or tickets needed. Book before you go.", systemImage: "ticket.fill")
                    .font(Fonts.text(13, .semibold))
                    .foregroundStyle(Color.ink)
            }
        }
    }

    /// Who runs it and where the info comes from.
    @ViewBuilder
    private func infoSource(_ e: Event) -> some View {
        if let organiser = e.organiser {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow(text: "Organised by")
                Text(organiser).font(Fonts.text(16, .semibold)).foregroundStyle(Color.ink)
                if let url = e.sourceURL {
                    Link(destination: url) {
                        Label("Official info", systemImage: "arrow.up.right.square")
                            .font(Fonts.text(14, .semibold))
                            .foregroundStyle(Color.cream)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Color.ink, in: Capsule())
                    }
                }
                Text("Times and details come from the organiser's public listing. Double-check before you go.")
                    .font(Fonts.text(12)).foregroundStyle(Color.softText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func meetingSpot(_ e: Event) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Where we meet")
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "mappin")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.cream)
                    .frame(width: 44, height: 44)
                    .background(Color.ink, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.place.name).font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                    Text("\(e.place.hint) · \(e.place.town.label)")
                        .font(Fonts.text(14)).foregroundStyle(Color.softText)
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.shield.fill")
                        Text("Public place")
                    }
                    .font(Fonts.text(12, .bold))
                    .foregroundStyle(Color.ink)
                    .padding(.top, 4)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 26))
        }
    }

    private func expect(_ e: Event) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "What to expect")
            VStack(alignment: .leading, spacing: 10) {
                ForEach(e.expect, id: \.self) { line in
                    HStack(alignment: .top, spacing: 10) {
                        Circle().fill(Color.ink).frame(width: 7, height: 7).padding(.top, 7)
                        Text(line).font(Fonts.text(15)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func whoIsGoing(_ e: Event) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "Who's going")
                Text("\(state.spotsLeft(e)) spots left")
                    .font(Fonts.text(13, .bold))
                    .foregroundStyle(Color.brandRed)
                    .fixedSize()
            }
            VStack(spacing: 0) {
                ForEach(Array(state.attendees(of: e).enumerated()), id: \.element.id) { idx, p in
                    if idx > 0 { Divider().overlay(Color.line) }
                    if p.id == "me" {
                        AttendeeRow(person: p, shared: [], isMe: true, isHost: e.hostID == "me")
                    } else {
                        NavigationLink(value: Route.person(p.id)) {
                            AttendeeRow(person: p, shared: state.shared(with: p), isMe: false, isHost: e.hostID == p.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if state.attendees(of: e).isEmpty {
                    Text("Nobody yet. Be the first! 🙌")
                        .font(Fonts.text(15, .medium))
                        .foregroundStyle(Color.softText)
                        .padding(16)
                }
            }
            .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var safetyNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield.fill").foregroundStyle(Color.brandRed)
            Text("Everyone here is a verified student. Only first names are shown, and nobody sees your location.")
                .font(Fonts.text(13, .medium))
                .foregroundStyle(Color.softText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
    }

    // MARK: Bottom bar

    /// What organisers see instead of the attendee list: a number, no names.
    private func goingCountOnly(_ e: Event) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.shield.fill").font(.system(size: 26)).foregroundStyle(Color.ink)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(state.goingCount(e)) teens going").font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                Text("Organisers see numbers only, never names or profiles.")
                    .font(Fonts.text(13)).foregroundStyle(Color.softText)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
    }

    private func organiserBar(_ e: Event) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(state.goingCount(e))").bigNumber(44).foregroundStyle(Color.ink)
                Text("going").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
            }
            Spacer()
            if e.createdByMe {
                Button { editing = e } label: {
                    Label("Edit event", systemImage: "pencil")
                        .font(Fonts.text(15, .semibold))
                        .foregroundStyle(Color.cream)
                        .padding(.horizontal, 18).padding(.vertical, 14)
                        .background(Color.ink, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Text("Organiser view")
                    .font(Fonts.text(15, .semibold))
                    .foregroundStyle(Color.cream)
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(Color.ink, in: Capsule())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.canvas.shadow(.drop(color: .black.opacity(0.08), radius: 12, y: -4)))
    }

    private func bottomBar(_ e: Event, isIn: Bool) -> some View {
        HStack(spacing: 12) {
            if isIn {
                Button {
                    state.push(.chat(e.id))
                } label: {
                    Label("Open group chat", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(state.spotsLeft(e))").bigNumber(44).foregroundStyle(Color.ink)
                    Text("spots left").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                }
                .fixedSize()
                Spacer()
                Button {
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    withAnimation(.spring) { state.join(e) }
                    showJoined = true
                } label: {
                    Text("I'm in")
                }
                .buttonStyle(RoundButtonStyle(color: .brandRed, size: 84))
                .disabled(state.spotsLeft(e) == 0)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.canvas.shadow(.drop(color: .black.opacity(0.08), radius: 12, y: -4)))
    }
}

struct AttendeeRow: View {
    let person: Person
    let shared: [Interest]
    let isMe: Bool
    var isHost = false

    var body: some View {
        HStack(spacing: 12) {
            Avatar(person: person, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(isMe ? String(localized: "You") : person.name)
                        .font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                    if person.verified { VerifiedBadge(compact: true) }
                    if isHost {
                        Text("Host")
                            .font(Fonts.text(11, .bold))
                            .foregroundStyle(Color.cream)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.ink, in: Capsule())
                    }
                }
                if !shared.isEmpty {
                    Text("You both like \(shared.map { $0.label.lowercased() }.formatted(.list(type: .and)))")
                        .font(Fonts.text(13, .semibold))
                        .foregroundStyle(Color.brandRed)
                } else if !isMe {
                    Text(person.languages.map(\.flag).joined(separator: " "))
                        .font(.system(size: 13))
                }
            }
            Spacer()
            if !isMe {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.softText)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - "You're in" sheet

private struct JoinedSheet: View {
    @Environment(AppState.self) private var state
    let event: Event
    let openChat: () -> Void
    @State private var pop = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: -10) {
                ForEach(Array(state.attendees(of: event).prefix(4).enumerated()), id: \.element.id) { i, p in
                    Mascot(shape: ([.blob, .star, .ball, .flower] as [MascotShape])[i % 4], color: p.color,
                           pose: i == 0 ? .cheer : (i % 2 == 0 ? .wave : .cheer), showGround: false)
                        .frame(width: 92, height: 92)
                        .offset(y: pop ? 0 : 40)
                        .opacity(pop ? 1 : 0)
                        .animation(.spring(duration: 0.5, bounce: 0.5).delay(Double(i) * 0.07), value: pop)
                }
            }
            Text("You're in!")
                .poster(80)
                .foregroundStyle(Color.ink)
            Text("You won't walk in alone. Say hi to the group now, and we'll drop an ice-breaker to get things going.")
                .font(Fonts.text(16))
                .foregroundStyle(Color.softText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: openChat) {
                Label("Say hi in the group chat", systemImage: "hand.wave.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.canvas)
        .onAppear { pop = true }
    }
}
