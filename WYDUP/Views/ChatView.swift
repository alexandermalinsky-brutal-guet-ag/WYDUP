import SwiftUI

struct ChatView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let eventID: String

    @State private var draft = ""
    @State private var answeringIceBreaker = false
    @State private var reportTarget: String?
    @State private var blockTarget: Person?
    @State private var confirmLeave = false
    @FocusState private var inputFocused: Bool

    private var messages: [ChatMessage] { state.chats[eventID] ?? [] }

    var body: some View {
        if let e = state.event(eventID) {
            chat(e)
        } else {
            Text("This chat isn't available anymore.")
        }
    }

    private func chat(_ e: Event) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        safetyBanner
                        iceBreakerCard(e)
                        ForEach(messages) { m in
                            MessageRow(message: m, person: state.person(m.senderID))
                                .id(m.id)
                                .contextMenu {
                                    if m.senderID != "me", let p = state.person(m.senderID) {
                                        Button(role: .destructive) { reportTarget = p.name } label: {
                                            Label("Report message", systemImage: "flag")
                                        }
                                        Button(role: .destructive) { blockTarget = p } label: {
                                            Label("Block \(p.name)", systemImage: "hand.raised")
                                        }
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: messages.count) {
                    if let last = messages.last {
                        withAnimation(.easeOut) { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
            composer(e)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text("\(e.emoji) \(e.title)")
                        .font(Fonts.text(15, .bold))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                    Text("\(state.goingCount(e)) people · \(e.whenText)")
                        .font(Fonts.text(12, .medium))
                        .foregroundStyle(Color.softText)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { state.push(.event(e.id)) } label: {
                        Label("Plan details", systemImage: "info.circle")
                    }
                    Button {
                        if state.mutedChats.contains(e.id) { state.mutedChats.remove(e.id) } else { state.mutedChats.insert(e.id) }
                    } label: {
                        Label(state.mutedChats.contains(e.id) ? "Unmute" : "Mute",
                              systemImage: state.mutedChats.contains(e.id) ? "bell" : "bell.slash")
                    }
                    Divider()
                    Button(role: .destructive) { reportTarget = e.title } label: {
                        Label("Report this chat", systemImage: "flag")
                    }
                    Menu {
                        ForEach(state.attendees(of: e).filter { $0.id != "me" }) { p in
                            Button(role: .destructive) { blockTarget = p } label: { Text(p.name) }
                        }
                    } label: {
                        Label("Block someone", systemImage: "hand.raised")
                    }
                    if !e.createdByMe {
                        Button(role: .destructive) { confirmLeave = true } label: {
                            Label("Leave plan", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: Binding(get: { reportTarget != nil }, set: { if !$0 { reportTarget = nil } })) {
            ReportSheet(subject: reportTarget ?? "")
        }
        .alert(Text("Block \(blockTarget?.name ?? "")?"),
               isPresented: Binding(get: { blockTarget != nil }, set: { if !$0 { blockTarget = nil } })) {
            Button("Block", role: .destructive) {
                if let p = blockTarget { state.block(p.id) }
                blockTarget = nil
            }
            Button("Cancel", role: .cancel) { blockTarget = nil }
        } message: {
            Text("They won't see you, your plans or your messages. They won't be told.")
        }
        .alert("Leave this plan?", isPresented: $confirmLeave) {
            Button("Leave", role: .destructive) {
                state.leave(e)
                dismiss()
            }
            Button("Stay", role: .cancel) {}
        } message: {
            Text("No worries, nobody gets notified.")
        }
    }

    // MARK: Pieces

    private var safetyBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.shield.fill")
            Text("Meet at the public spot. Never share your address or live location.")
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(Fonts.text(12, .semibold))
        .foregroundStyle(Color.softText)
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 12))
    }

    private func iceBreakerCard(_ e: Event) -> some View {
        ZStack(alignment: .topTrailing) {
            // A friend peeking in from the corner.
            Friend(color: .brandRed, look: -1)
                .frame(width: 110, height: 110)
                .offset(x: 30, y: -30)
            VStack(alignment: .leading, spacing: 10) {
                Text("Ice-breaker")
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.6))
                Text(e.iceBreaker)
                    .display(28)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 60)
                Button {
                    answeringIceBreaker = true
                    inputFocused = true
                } label: {
                    Text("Answer it first")
                        .font(Fonts.text(14, .semibold))
                        .foregroundStyle(Color.cream)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Color.ink, in: Capsule())
                }
                .padding(.top, 4)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.lemon, in: RoundedRectangle(cornerRadius: 30))
        .clipShape(RoundedRectangle(cornerRadius: 30))
    }

    private func composer(_ e: Event) -> some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(e.starters, id: \.self) { s in
                        Button { send(s) } label: {
                            Text(s)
                                .font(Fonts.text(13, .semibold))
                                .foregroundStyle(Color.ink)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Color.card, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
            if answeringIceBreaker {
                HStack(spacing: 6) {
                    Text("🧊 Answering: \(e.iceBreaker)")
                        .lineLimit(1)
                    Spacer()
                    Button { answeringIceBreaker = false } label: { Image(systemName: "xmark") }
                }
                .font(Fonts.text(12, .semibold))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 20)
            }
            HStack(spacing: 10) {
                TextField("Say something nice…", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(Fonts.text(16))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
                    .focused($inputFocused)
                    .submitLabel(.send)
                    .onSubmit { send(draft) }
                Button { send(draft) } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(draft.trimmingCharacters(in: .whitespaces).isEmpty ? Color.line : Color.ink)
                }
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel(Text("Send"))
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 10)
        .background(Color.canvas)
        .overlay(alignment: .top) { Divider().overlay(Color.line) }
    }

    private func send(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        state.send(answeringIceBreaker ? "🧊 \(t)" : t, in: eventID)
        draft = ""
        answeringIceBreaker = false
    }
}

private struct MessageRow: View {
    let message: ChatMessage
    let person: Person?

    var body: some View {
        let mine = message.senderID == "me"
        HStack(alignment: .bottom, spacing: 8) {
            if mine { Spacer(minLength: 50) }
            if !mine, let person { Avatar(person: person, size: 30) }
            VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
                if !mine, let person {
                    Text(person.name)
                        .font(Fonts.text(12, .bold))
                        .foregroundStyle(Color.softText)
                }
                Text(message.text)
                    .font(Fonts.text(15))
                    .foregroundStyle(mine ? Color.cream : Color.ink)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(mine ? Color.ink : Color.card,
                                in: UnevenRoundedRectangle(topLeadingRadius: 18,
                                                           bottomLeadingRadius: mine ? 18 : 4,
                                                           bottomTrailingRadius: mine ? 4 : 18,
                                                           topTrailingRadius: 18))
            }
            if !mine { Spacer(minLength: 50) }
        }
        .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
    }
}

// MARK: - Chats tab

struct ChatsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        NavigationStack(path: $state.chatsPath) {
            ScrollView {
                let mine = state.events.filter { (state.joined.contains($0.id) && !$0.isOver) || $0.createdByMe }
                let dmPeople = state.metPeople.filter { state.dms[$0.id]?.isEmpty == false }
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .lastTextBaseline) {
                        Headline(lines: ["Your", "chats"], size: 56)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("\(mine.count)").bigNumber(56)
                            Text("groups").font(Fonts.text(13, .medium)).foregroundStyle(Color.softText)
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 6)

                    if !dmPeople.isEmpty {
                        Text("Messages").poster(28)
                        ForEach(dmPeople) { p in
                            NavigationLink(value: Route.dm(p.id)) {
                                HStack(spacing: 14) {
                                    Avatar(person: p, size: 56)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(p.name).poster(24).foregroundStyle(Color.ink)
                                        Text(dmLastLine(p))
                                            .font(Fonts.text(14, .medium))
                                            .foregroundStyle(Color.ink.opacity(0.7))
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .bold)).foregroundStyle(Color.ink)
                                }
                                .padding(14)
                                .background(Color.card, in: RoundedRectangle(cornerRadius: 26))
                            }
                            .buttonStyle(.plain)
                        }
                        if !mine.isEmpty { Text("Groups").poster(28).padding(.top, 8) }
                    }

                    if mine.isEmpty && dmPeople.isEmpty {
                        VStack(spacing: 14) {
                            Mascot(shape: .ball, color: .lilac, pose: .wave, happyEyes: false)
                                .frame(width: 160, height: 160)
                            Text("No chats yet").poster(34)
                            Text("Join a plan and you'll meet the group here before you go.")
                                .font(Fonts.text(15))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.softText)
                            Button("Find a plan") { state.tab = .discover }
                                .buttonStyle(PrimaryButtonStyle())
                                .padding(.top, 4)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 32))
                    }

                    ForEach(mine) { e in
                        NavigationLink(value: Route.chat(e.id)) {
                            HStack(spacing: 14) {
                                InterestMascot(interest: e.interest, color: .cream, animated: false, showGround: false)
                                    .padding(6)
                                    .frame(width: 64, height: 64)
                                    .background(Color.ink.opacity(0.12), in: Circle())
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(e.title).poster(24).foregroundStyle(Color.ink).lineLimit(1)
                                    Text(lastLine(e))
                                        .font(Fonts.text(14, .medium))
                                        .foregroundStyle(Color.ink.opacity(0.7))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                if state.mutedChats.contains(e.id) {
                                    Image(systemName: "bell.slash").foregroundStyle(Color.ink)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color.ink)
                            }
                            .padding(16)
                            .background(e.interest.color, in: RoundedRectangle(cornerRadius: 28))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.canvas.ignoresSafeArea())
            .tabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .withRoutes()
        }
    }

    private func dmLastLine(_ p: Person) -> String {
        guard let m = state.dms[p.id]?.last else { return "" }
        return m.senderID == "me" ? String(localized: "You: \(m.text)") : m.text
    }

    private func lastLine(_ e: Event) -> String {
        guard let m = state.chats[e.id]?.last else { return String(localized: "Say hi to the group 👋") }
        let who = m.senderID == "me" ? String(localized: "You") : (state.person(m.senderID)?.name ?? "")
        return "\(who): \(m.text)"
    }
}

// MARK: - Report sheet (used on every profile, plan and chat)

struct ReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let subject: String
    @State private var reason: String?
    @State private var sent = false

    private let reasons: [LocalizedStringKey] = [
        "Mean or bullying",
        "Makes me uncomfortable",
        "Asking for private info or photos",
        "Seems older than they say",
        "Spam or fake",
        "Something else",
    ]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                if sent {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.brandRed)
                        Text("Thanks for telling us").display(24)
                        Text("Our safety team checks every report within 24 hours. They won't know it was you.")
                            .font(Fonts.text(15))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Color.softText)
                        Button("Done") { dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                            .padding(.top, 10)
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    Text("What's wrong with \(subject)?")
                        .display(22)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Reports are anonymous.")
                        .font(Fonts.text(14)).foregroundStyle(Color.softText)
                    VStack(spacing: 8) {
                        ForEach(reasons.indices, id: \.self) { i in
                            Button { reason = "\(i)" } label: {
                                HStack {
                                    Text(reasons[i]).font(Fonts.text(16, .medium))
                                    Spacer()
                                    Image(systemName: reason == "\(i)" ? "largecircle.fill.circle" : "circle")
                                }
                                .foregroundStyle(Color.ink)
                                .padding(14)
                                .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Spacer()
                    Button("Send report") { withAnimation { sent = true } }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(reason == nil)
                        .opacity(reason == nil ? 0.4 : 1)
                }
            }
            .padding(24)
            .background(Color.canvas.ignoresSafeArea())
            .toolbar {
                if !sent {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                }
            }
        }
    }
}
