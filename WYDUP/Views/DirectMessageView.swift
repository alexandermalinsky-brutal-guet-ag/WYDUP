import SwiftUI

/// One-to-one chat between two teens who've already been to an event together.
struct DirectMessageView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let personID: String

    @State private var draft = ""
    @State private var showReport = false
    @State private var confirmBlock = false
    @FocusState private var focused: Bool

    private var messages: [ChatMessage] { state.dms[personID] ?? [] }

    var body: some View {
        if let p = state.person(personID), state.canMessage(p) {
            chat(p)
        } else {
            VStack(spacing: 12) {
                Mascot(shape: .ball, color: .lilac, pose: .wave, happyEyes: false)
                    .frame(width: 140, height: 140)
                Text("Can't message").poster(32)
                Text("You can text someone after you've been to an event together.")
                    .font(Fonts.text(15)).multilineTextAlignment(.center).foregroundStyle(Color.softText)
            }
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.canvas.ignoresSafeArea())
        }
    }

    private func chat(_ p: Person) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        header(p)
                        ForEach(messages) { m in
                            bubble(m, p).id(m.id)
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
            composer(p)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    Avatar(person: p, size: 30)
                    Text(p.name).font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                    VerifiedBadge(compact: true)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { state.push(.person(p.id)) } label: { Label("View profile", systemImage: "person") }
                    Divider()
                    Button(role: .destructive) { showReport = true } label: {
                        Label("Report \(p.name)", systemImage: "flag")
                    }
                    Button(role: .destructive) { confirmBlock = true } label: {
                        Label("Block \(p.name)", systemImage: "hand.raised")
                    }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .sheet(isPresented: $showReport) { ReportSheet(subject: p.name) }
        .alert(Text("Block \(p.name)?"), isPresented: $confirmBlock) {
            Button("Block", role: .destructive) {
                state.block(p.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("They won't see you, your plans or your messages. They won't be told.")
        }
    }

    private func header(_ p: Person) -> some View {
        VStack(spacing: 10) {
            Avatar(person: p, size: 84)
            Text(p.name).poster(36)
            if let e = state.metAt(p) {
                HStack(spacing: 6) {
                    Text(e.emoji)
                    Text("You met at \(e.title) · \(Clock.dayLabel(e.sessions.last!.start))")
                }
                .font(Fonts.text(13, .semibold))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(e.interest.color, in: Capsule())
            }
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                Text("Keep it kind. Never share your address or live location. Long-press a message to report it.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(Fonts.text(12, .semibold))
            .foregroundStyle(Color.softText)
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(.bottom, 8)
    }

    private func bubble(_ m: ChatMessage, _ p: Person) -> some View {
        let mine = m.senderID == "me"
        return HStack {
            if mine { Spacer(minLength: 50) }
            Text(m.text)
                .font(Fonts.text(15))
                .foregroundStyle(mine ? Color.cream : Color.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(mine ? Color.ink : p.color,
                            in: UnevenRoundedRectangle(topLeadingRadius: 18,
                                                       bottomLeadingRadius: mine ? 18 : 4,
                                                       bottomTrailingRadius: mine ? 4 : 18,
                                                       topTrailingRadius: 18))
                .contextMenu {
                    if !mine {
                        Button(role: .destructive) { showReport = true } label: {
                            Label("Report message", systemImage: "flag")
                        }
                    }
                }
            if !mine { Spacer(minLength: 50) }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func composer(_ p: Person) -> some View {
        let starters: [String] = {
            guard let e = state.metAt(p) else { return [] }
            return [
                String(localized: "Hey! Fun seeing you at \(e.title) 👋"),
                String(localized: "Going to the next one?"),
                String(localized: "Want to team up next time?"),
            ]
        }()
        return VStack(spacing: 8) {
            if messages.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(starters, id: \.self) { s in
                            Button { state.sendDM(s, to: p.id) } label: {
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
            }
            HStack(spacing: 10) {
                TextField("Message \(p.name)…", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(Fonts.text(16))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
                    .focused($focused)
                    .submitLabel(.send)
                    .onSubmit(send)
                Button(action: send) {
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

    private func send() {
        state.sendDM(draft, to: personID)
        draft = ""
    }
}

/// The Message button shown on people you've met.
struct MessageButton: View {
    @Environment(AppState.self) private var state
    let person: Person

    var body: some View {
        Button { state.push(.dm(person.id)) } label: {
            HStack(spacing: 5) {
                Image(systemName: "bubble.left.fill")
                Text("Message").fixedSize()
            }
            .font(Fonts.text(14, .bold))
            .foregroundStyle(Color.cream)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(Color.ink, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Message \(person.name)"))
    }
}
