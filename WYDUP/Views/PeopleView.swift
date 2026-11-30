import SwiftUI

struct PeopleView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        NavigationStack(path: $state.peoplePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Headline(lines: ["Your", "people"], size: 56)
                            .foregroundStyle(Color.ink)
                        Text("Verified teens nearby who like the same stuff. Wave to say hi. Once you've been to an event together, you can message each other.")
                            .font(Fonts.text(15))
                            .foregroundStyle(Color.softText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 8)

                    let met = state.metPeople
                    if !met.isEmpty {
                        Text("Met at events").poster(28).padding(.top, 6)
                        ForEach(met) { p in
                            NavigationLink(value: Route.person(p.id)) { PersonCard(person: p) }
                                .buttonStyle(.plain)
                        }
                        Text("Suggested for you").poster(28).padding(.top, 10)
                    }
                    ForEach(state.suggestedPeople.filter { !state.canMessage($0) }) { p in
                        NavigationLink(value: Route.person(p.id)) {
                            PersonCard(person: p)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Color.canvas.ignoresSafeArea())
            .tabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .withRoutes()
        }
    }
}

struct PersonCard: View {
    @Environment(AppState.self) private var state
    let person: Person

    var body: some View {
        let shared = state.shared(with: person)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Avatar(person: person, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(person.name).display(28).foregroundStyle(Color.ink)
                        if person.verified { VerifiedBadge(compact: true) }
                    }
                    Text("\(person.age) · \(person.town.label) · \(person.languages.map(\.flag).joined(separator: " "))")
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(Color.ink.opacity(0.65))
                }
                Spacer()
                if state.canMessage(person) {
                    MessageButton(person: person)
                } else {
                    WaveButton(person: person)
                }
            }
            if let e = state.metAt(person) {
                HStack(spacing: 6) {
                    Text(e.emoji)
                    Text("Met at \(e.title) · \(Clock.dayLabel(e.sessions.last!.start))")
                }
                .font(Fonts.text(12, .bold))
                .foregroundStyle(Color.cream)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.ink, in: Capsule())
            }
            if !shared.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                    Text("You both like \(shared.map { $0.label.lowercased() }.formatted(.list(type: .and)))")
                }
                .font(Fonts.text(13, .semibold))
                .foregroundStyle(Color.ink)
            }
            Text(person.bio)
                .font(Fonts.text(14))
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(person.color, in: RoundedRectangle(cornerRadius: 30))
        .contentShape(RoundedRectangle(cornerRadius: 30))
    }
}

struct WaveButton: View {
    @Environment(AppState.self) private var state
    let person: Person
    @State private var wiggle = false

    var body: some View {
        let waved = state.waved.contains(person.id)
        Button {
            guard !waved else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(duration: 0.4, bounce: 0.6)) {
                state.wave(person)
                wiggle.toggle()
            }
        } label: {
            HStack(spacing: 4) {
                Text("👋").rotationEffect(.degrees(wiggle ? 20 : 0))
                Text(waved ? "Waved" : "Wave")
            }
            .font(Fonts.text(14, .bold))
            .foregroundStyle(waved ? Color.ink : Color.cream)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(waved ? Color.cream : Color.ink, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(waved ? "Waved at \(person.name)" : "Wave at \(person.name)"))
    }
}

// MARK: - Someone else's profile

struct PersonProfileView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let personID: String
    @State private var showReport = false
    @State private var confirmBlock = false

    var body: some View {
        if let p = state.person(personID), !state.blocked.contains(personID) {
            profile(p)
        } else {
            VStack(spacing: 10) {
                Image(systemName: "hand.raised.fill").font(.system(size: 40)).foregroundStyle(Color.ink)
                Text("Blocked").display(22)
                Text("You won't see each other anymore.").font(Fonts.text(15)).foregroundStyle(Color.softText)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.canvas.ignoresSafeArea())
        }
    }

    private func profile(_ p: Person) -> some View {
        let shared = state.shared(with: p)
        let theirPlans = state.events.filter { $0.attendeeIDs.contains(p.id) }
        return ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Avatar(person: p, size: 140)
                    HStack(spacing: 8) {
                        Text(p.name).display(48).foregroundStyle(Color.ink)
                    }
                    VerifiedBadge()
                    Text("\(p.age) · \(p.town.label)")
                        .font(Fonts.text(14, .medium)).foregroundStyle(Color.softText)
                    Text(p.bio)
                        .font(Fonts.text(15))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 12)
                    HStack(spacing: 8) {
                        if state.canMessage(p) { MessageButton(person: p) }
                        WaveButton(person: p)
                    }
                    .padding(.top, 4)
                    if !state.canMessage(p) {
                        Label("You can message \(p.name) after you've been to an event together.",
                              systemImage: "lock.fill")
                            .font(Fonts.text(12, .medium))
                            .foregroundStyle(Color.softText)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.top, 12)

                if !shared.isEmpty {
                    infoCard(title: "You both like") {
                        FlowLayout(spacing: 8) {
                            ForEach(shared) { Chip(label: $0.label, emoji: $0.emoji, selected: true, compact: true) }
                        }
                    }
                }
                infoCard(title: "Into") {
                    FlowLayout(spacing: 8) {
                        ForEach(p.interests) { Chip(label: $0.label, emoji: $0.emoji, compact: true) }
                    }
                }
                infoCard(title: "Speaks") {
                    FlowLayout(spacing: 8) {
                        ForEach(p.languages) { l in
                            Chip(label: l.label, emoji: l.flag, selected: state.languages.contains(l), compact: true)
                        }
                    }
                }
                if !theirPlans.isEmpty {
                    infoCard(title: "Going to") {
                        VStack(spacing: 8) {
                            ForEach(theirPlans) { e in
                                Button { state.push(.event(e.id)) } label: {
                                    HStack {
                                        Text("\(e.emoji) \(e.title)").font(Fonts.text(15, .semibold))
                                        Spacer()
                                        Text("\(e.whenText)").font(Fonts.text(13)).foregroundStyle(Color.softText)
                                    }
                                    .foregroundStyle(Color.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button { showReport = true } label: {
                        Label("Report", systemImage: "flag")
                    }
                    .buttonStyle(PrimaryButtonStyle(filled: false))
                    Button { confirmBlock = true } label: {
                        Label("Block", systemImage: "hand.raised")
                    }
                    .buttonStyle(PrimaryButtonStyle(filled: false))
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showReport) { ReportSheet(subject: p.name) }
        .alert(Text("Block \(p.name)?"), isPresented: $confirmBlock) {
            Button("Block", role: .destructive) { state.block(p.id) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("They won't see you, your plans or your messages. They won't be told.")
        }
    }

    private func infoCard<C: View>(title: LocalizedStringKey, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(text: title)
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 26))
    }
}
