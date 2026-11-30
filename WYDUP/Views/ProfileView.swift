import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var state
    @State private var showTips = false
    @State private var showReport = false
    @State private var confirmReset = false

    var body: some View {
        @Bindable var state = state
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    IDCheckBanner()
                    stats

                    if !state.isOrganiser {
                    card(title: "Privacy", note: "Only your first name is ever shown. Your school email stays private.") {
                        toggle("Show me in People", $state.showInPeople)
                        divider
                        toggle("Only verified students can message me", $state.onlyVerifiedCanMessage)
                        divider
                        toggle("Hide my age on my profile", $state.hideAge)
                        divider
                        toggle("Only my group sees which plans I join", $state.shareEventsWithGroupOnly)
                        divider
                        toggle("Parental control: hide 16+ plans", $state.parentalControl)
                    }
                    }

                    // Safety: a bold block, like the "Here when you need us" card.
                    ZStack(alignment: .topTrailing) {
                        Mascot(shape: .block, color: .sage, pose: .wave, happyEyes: false, showGround: false)
                            .frame(width: 120, height: 120)
                            .offset(x: 14, y: -6)
                        VStack(alignment: .leading, spacing: 14) {
                            Headline(lines: ["Here when", "you need us"], size: 40)
                                .foregroundStyle(Color.cream)
                                .padding(.trailing, 90)
                            HStack(spacing: 10) {
                                Image(systemName: "location.slash.fill")
                                Text("No live location, ever. Plans only show a public meeting spot.")
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .font(Fonts.text(14, .medium))
                            .foregroundStyle(Color.cream.opacity(0.85))
                            VStack(spacing: 8) {
                                safetyButton("lightbulb.fill", "Safety tips for meetups") { showTips = true }
                                NavigationLink {
                                    BlockedList()
                                } label: {
                                    safetyLabel("hand.raised.fill", "Blocked people",
                                                detail: state.blocked.isEmpty ? nil : "\(state.blocked.count)")
                                }
                                .buttonStyle(.plain)
                                safetyButton("flag.fill", "Report a problem") { showReport = true }
                            }
                        }
                        .padding(20)
                    }
                    .background(Color(hex: 0x2F4A3A), in: RoundedRectangle(cornerRadius: 32))
                    .clipShape(RoundedRectangle(cornerRadius: 32))

                    Button { withAnimation { state.switchDemoAccount() } } label: {
                        Label(state.isOrganiser ? "Demo: switch to teen view" : "Demo: switch to organiser view",
                              systemImage: "arrow.left.arrow.right")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Button { confirmReset = true } label: {
                        Label("Reset demo", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(PrimaryButtonStyle(filled: false))

                    Text("Prototype for the Eastwood Montreux Hackathon 2026. Events come from real public listings (Nov–Dec 2026); the teens, chats and waves are demo content.")
                        .font(Fonts.text(12))
                        .foregroundStyle(Color.softText)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.canvas.ignoresSafeArea())
            .tabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showTips) { SafetyTipsSheet() }
            .sheet(isPresented: $showReport) { ReportSheet(subject: String(localized: "the app")) }
            .alert("Reset the demo?", isPresented: $confirmReset) {
                Button("Reset", role: .destructive) { state.resetDemo() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Goes back to the welcome screen and clears joined plans, chats and waves.")
            }
        }
    }

    // MARK: Pieces

    private var hero: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 32).fill(Color.brandRed)
            Circle().fill(Color.ink.opacity(0.25))
                .frame(width: 240, height: 240)
                .offset(x: 70, y: 60)
            Mascot(shape: state.isOrganiser ? .star : .blob, color: state.isOrganiser ? .lemon : .pink,
                   pose: .cheer, headband: !state.isOrganiser, showGround: false)
                .frame(width: 170, height: 170)
                .offset(x: 6, y: 8)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Hey").font(Fonts.text(14, .medium)).foregroundStyle(Color.cream.opacity(0.8))
                    if state.isOrganiser ? state.orgVerified : state.verified {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                            Text(state.isOrganiser ? "Verified organiser" : "Verified student")
                        }
                        .font(Fonts.text(12, .semibold))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.cream, in: Capsule())
                    }
                }
                Text(state.isOrganiser ? state.orgName : state.name)
                    .poster(state.isOrganiser ? 52 : 84)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.cream)
                Text(state.isOrganiser ? "\(state.orgKind.label) · \(state.orgTown.label)"
                                       : "\(state.ageGroup.range) · \(state.town.label)")
                    .font(Fonts.text(14, .medium))
                    .foregroundStyle(Color.cream.opacity(0.8))
                Spacer()
                Text(state.isOrganiser ? "\(state.myEvents.count) events posted" : "Chill explorer 🌊")
                    .font(Fonts.text(14, .semibold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.cream, in: Capsule())
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(height: 290)
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .padding(.top, 8)
    }

    /// Big numbers in a row, split by thin lines.
    private var stats: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                if state.isOrganiser {
                    stat("\(state.myEvents.count)", "Events")
                    Rectangle().fill(Color.line).frame(width: 1, height: 56)
                    stat("\(state.myEvents.reduce(0) { $0 + $1.upcoming.count })", "Sessions")
                    Rectangle().fill(Color.line).frame(width: 1, height: 56)
                    stat("\(state.myEvents.reduce(0) { $0 + state.goingCount($1) })", "Going")
                } else {
                    stat("\(state.events.filter { state.joined.contains($0.id) && !$0.isOver }.count)", "Plans")
                    Rectangle().fill(Color.line).frame(width: 1, height: 56)
                    stat("\(state.metPeople.count)", "Met")
                    Rectangle().fill(Color.line).frame(width: 1, height: 56)
                    stat("\(state.interests.count)", "Interests")
                }
            }
            .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }

            FlowLayout(spacing: 8) {
                ForEach(state.me.interests) { i in
                    Text("\(i.emoji) \(i.label)")
                        .font(Fonts.text(13, .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(i.color, in: Capsule())
                }
                ForEach(state.me.languages) { Chip(label: $0.code, emoji: $0.flag, compact: true) }
            }
        }
    }

    private func stat(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(Fonts.text(12, .medium)).foregroundStyle(Color.softText)
            Text(value).bigNumber(44).foregroundStyle(Color.ink).contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 10)
    }

    private func card<C: View>(title: LocalizedStringKey, note: LocalizedStringKey,
                               @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).poster(30).foregroundStyle(Color.ink)
            VStack(spacing: 0) { content() }
                .padding(.horizontal, 16)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 26))
            Text(note).font(Fonts.text(12)).foregroundStyle(Color.softText)
        }
    }

    private var divider: some View { Rectangle().fill(Color.line).frame(height: 1) }

    private func toggle(_ label: LocalizedStringKey, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(label).font(Fonts.text(15, .medium)).foregroundStyle(Color.ink)
        }
        .tint(.ink)
        .padding(.vertical, 12)
    }

    private func safetyButton(_ icon: String, _ title: LocalizedStringKey,
                              _ action: @escaping () -> Void) -> some View {
        Button(action: action) { safetyLabel(icon, title) }
            .buttonStyle(.plain)
    }

    private func safetyLabel(_ icon: String, _ title: LocalizedStringKey, detail: String? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).frame(width: 22)
            Text(title).font(Fonts.text(15, .semibold))
            Spacer()
            if let detail { Text(detail).font(Fonts.number(15)) }
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(Color.cream, in: Capsule())
        .contentShape(Capsule())
    }

    private func row(icon: String, title: LocalizedStringKey, detail: String? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(Color.ink).frame(width: 26)
            Text(title).font(Fonts.text(15, .semibold)).foregroundStyle(Color.ink)
            Spacer()
            if let detail { Text(detail).foregroundStyle(Color.softText) }
        }
    }
}

private struct BlockedList: View {
    @Environment(AppState.self) private var state

    var body: some View {
        List {
            if state.blocked.isEmpty {
                Text("You haven't blocked anyone.")
                    .font(Fonts.text(15))
                    .foregroundStyle(Color.softText)
            }
            ForEach(Array(state.blocked).sorted(), id: \.self) { id in
                if let p = DemoData.person(id) {
                    HStack(spacing: 12) {
                        Avatar(person: p, size: 36)
                        Text(p.name).font(Fonts.text(16, .semibold))
                        Spacer()
                        Button("Unblock") { state.blocked.remove(id) }
                            .font(Fonts.text(14, .bold))
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.canvas.ignoresSafeArea())
        .navigationTitle("Blocked people")
    }
}

private struct SafetyTipsSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let tips: [(String, LocalizedStringKey, LocalizedStringKey)] = [
        ("📍", "Stick to the meeting spot", "Every plan meets at a public place. Don't move somewhere private with people you just met."),
        ("👥", "Tell someone", "Let a parent or friend know where you're going and when you'll be back."),
        ("🔒", "Keep private stuff private", "No home address, no live location, no personal photos. Your first name is enough."),
        ("🚪", "You can always leave", "Not feeling it? Leave the plan or the chat. Nobody gets notified."),
        ("🚩", "Report anything weird", "Someone pushy, mean, or asking for private info? Report or block them. It's anonymous."),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(tips.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 14) {
                            Text(tips[i].0).font(.system(size: 28))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tips[i].1).font(Fonts.text(16, .bold)).foregroundStyle(Color.ink)
                                Text(tips[i].2).font(Fonts.text(14)).foregroundStyle(Color.softText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
                .padding(20)
            }
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("Safety tips")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
