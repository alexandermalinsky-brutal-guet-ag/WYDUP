import SwiftUI

private enum Step: Hashable {
    case welcome, role
    // Teen path
    case age, verify, interests, languages, quiz, done
    // Organiser / school path
    case orgDetails, orgVerify, orgID, orgDone
}

struct OnboardingFlow: View {
    @Environment(AppState.self) private var state
    @State private var step: Step = .welcome

    /// The steps for the chosen account type, in order.
    private var path: [Step] {
        state.isOrganiser
            ? [.welcome, .role, .orgDetails, .orgVerify, .orgID, .orgDone]
            : [.welcome, .role, .age, .verify, .interests, .languages, .quiz, .done]
    }

    var body: some View {
        ZStack {
            if step == .welcome {
                WelcomeView(onStart: { go(.role) }, onSkip: { state.skipToDemo() })
                    .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    header
                    Group {
                        switch step {
                        case .role: RoleStep { go(state.isOrganiser ? .orgDetails : .age) }
                        case .age: AgeStep { go(.verify) }
                        case .verify: VerifyStep { go(.interests) }
                        case .interests: InterestsStep { go(.languages) }
                        case .languages: LanguagesStep { go(.quiz) }
                        case .quiz: VibeQuizStep { go(.done) }
                        case .done: DoneStep { state.onboarded = true }
                        case .orgDetails: OrgDetailsStep { go(.orgVerify) }
                        case .orgVerify: OrgVerifyStep { go(.orgID) }
                        case .orgID: OrgIDStep { go(.orgDone) }
                        case .orgDone: OrgDoneStep {
                            state.tab = .myEvents
                            state.onboarded = true
                        }
                        case .welcome: EmptyView()
                        }
                    }
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                    .id(step)
                }
                .background(Color.canvas.ignoresSafeArea())
            }
        }
        .animation(.easeInOut(duration: 0.3), value: step)
    }

    private var header: some View {
        let index = path.firstIndex(of: step) ?? 0
        return HStack(spacing: 16) {
            Button {
                if index > 0 { step = path[index - 1] }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel(Text("Back"))

            ProgressView(value: Double(index), total: Double(path.count - 1))
                .tint(.ink)

            Button("Skip") {
                if state.isOrganiser { state.skipToOrganiserDemo(state.accountType) } else { state.skipToDemo() }
            }
            .font(Fonts.text(14, .semibold))
            .foregroundStyle(Color.softText)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func go(_ s: Step) { step = s }
}

// MARK: - Who are you?

private struct RoleStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "Welcome",
                     title: "Who are you?",
                     subtitle: "Teens find plans. Organisers and schools create them. Everyone is verified.",
                     onContinue: next) {
            VStack(spacing: 12) {
                ForEach(AccountType.allCases) { type in
                    let on = state.accountType == type
                    Button {
                        withAnimation(.snappy) {
                            state.accountType = type
                            state.orgKind = type == .school ? .school : .club
                        }
                    } label: {
                        HStack(spacing: 14) {
                            mascot(type)
                                .frame(width: 70, height: 70)
                                .background(Color.cream.opacity(on ? 1 : 0.6), in: Circle())
                            VStack(alignment: .leading, spacing: 4) {
                                Text(type.title).poster(26)
                                Text(type.subtitle)
                                    .font(Fonts.text(13, .medium))
                                    .opacity(0.75)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 24))
                        }
                        .padding(16)
                        .foregroundStyle(Color.ink)
                        .background(on ? color(type) : Color.card, in: RoundedRectangle(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.ink, lineWidth: on ? 2 : 0))
                    }
                    .buttonStyle(.plain)
                }
                if state.isOrganiser {
                    Label("Organiser accounts can create events, but can't see teen profiles or join teen chats.",
                          systemImage: "lock.shield.fill")
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(Color.softText)
                        .padding(.top, 4)
                }
            }
        }
    }

    private func color(_ t: AccountType) -> Color {
        switch t {
        case .teen: .tomato
        case .organiser: .lemon
        case .school: .sage
        }
    }

    @ViewBuilder
    private func mascot(_ t: AccountType) -> some View {
        switch t {
        case .teen: Mascot(shape: .blob, color: .brandRed, pose: .cheer, headband: true, animated: false, showGround: false).padding(6)
        case .organiser: Mascot(shape: .star, color: .tangerine, pose: .wave, animated: false, showGround: false).padding(6)
        case .school: Mascot(shape: .block, color: .sky, pose: .chill, happyEyes: false, animated: false, showGround: false).padding(6)
        }
    }
}

// MARK: - Organiser path

private struct OrgDetailsStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        @Bindable var state = state
        StepScaffold(eyebrow: state.accountType == .school ? "Step 1 · Your institution" : "Step 1 · Your organisation",
                     title: "Tell us who you are",
                     subtitle: "Teens see this name on every event you post.",
                     canContinue: state.orgName.trimmingCharacters(in: .whitespaces).count >= 3,
                     onContinue: next) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Name").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                    TextField("e.g. Vevey Youth Sports", text: $state.orgName)
                        .font(.system(size: 26, weight: .black).width(.compressed))
                    Rectangle().fill(Color.ink).frame(height: 2)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Type").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                    FlowLayout(spacing: 8) {
                        ForEach(OrgKind.allCases) { k in
                            Button { state.orgKind = k } label: {
                                Chip(label: k.label, selected: state.orgKind == k, compact: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Where are you based?").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                    FlowLayout(spacing: 8) {
                        ForEach(Town.allCases, id: \.self) { t in
                            Button { state.orgTown = t } label: {
                                Chip(label: t.label, selected: state.orgTown == t, compact: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

private struct OrgVerifyStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void
    @State private var email = "events@organiser.example"
    @State private var checking = false

    var body: some View {
        StepScaffold(eyebrow: "Step 2 · Organisation",
                     title: state.orgVerified ? "Organisation verified ✅" : "Get verified",
                     subtitle: state.orgVerified
                        ? "Your events get a verified badge. Teens know they're real and safe."
                        : "We check every organiser before they can post. Use your official email.",
                     buttonTitle: state.orgVerified ? "Continue" : "Send for review",
                     canContinue: !checking,
                     onContinue: {
                        if state.orgVerified { next() } else { verify() }
                     }) {
            if state.orgVerified {
                VStack(spacing: 14) {
                    ZStack {
                        Circle().fill(Color.lemon).frame(width: 170, height: 170)
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 78)).foregroundStyle(Color.ink)
                    }
                    Text(state.orgName).poster(32)
                    Text(state.orgKind.label).font(Fonts.text(14, .medium)).foregroundStyle(Color.softText)
                }
                .frame(maxWidth: .infinity)
                .transition(.scale.combined(with: .opacity))
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Official email").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                        TextField("Official email", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(Fonts.text(17, .medium))
                            .padding(14)
                            .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        rule("Events only at public places")
                        rule("No private messages with teens")
                        rule("Age range shown on every event")
                        rule("Reports reviewed within 24 hours")
                    }
                    .padding(16)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
                    if checking {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Checking your organisation…").font(Fonts.text(14, .medium)).foregroundStyle(Color.softText)
                        }
                    }
                }
            }
        }
        .animation(.spring(duration: 0.5), value: state.orgVerified)
    }

    private func rule(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .font(Fonts.text(14, .medium))
            .foregroundStyle(Color.ink)
    }

    private func verify() {
        checking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            checking = false
            state.orgVerified = true
        }
    }
}

// MARK: - ID check (organisers only)

/// Mocked ID verification for the person behind an organiser account.
/// Nothing is photographed or stored in this prototype.
private struct OrgIDStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void
    @State private var doc: IDDocument = .swissID
    @State private var done = 0          // 0…3 checks completed
    @State private var running = false

    private let checks: [(String, LocalizedStringKey)] = [
        ("rectangle.portrait", "Scan the front"),
        ("rectangle.portrait.rotate", "Scan the back"),
        ("face.smiling", "Quick selfie match"),
    ]

    var body: some View {
        let verified = state.orgIDStatus == .verified
        VStack(spacing: 0) {
            StepScaffold(eyebrow: "Step 3 · ID check",
                         title: verified ? "ID verified ✅" : "Verify your identity",
                         subtitle: verified
                            ? "Thanks! Only verified adults can run events for teens on WYDUP."
                            : "Everyone who runs events for teens is ID-checked. Your ID is only used for this check and never shown to anyone.",
                         buttonTitle: verified ? "Continue" : (running ? "Checking…" : "Start ID check"),
                         canContinue: !running,
                         onContinue: { verified ? next() : start() }) {
                VStack(alignment: .leading, spacing: 16) {
                    if !verified {
                        Text("Document").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                        HStack(spacing: 8) {
                            ForEach(IDDocument.allCases) { d in
                                Button { doc = d } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: d.icon).font(.system(size: 22, weight: .semibold))
                                        Text(d.label).font(Fonts.text(12, .semibold)).multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 78)
                                    .foregroundStyle(doc == d ? Color.cream : Color.ink)
                                    .background(doc == d ? Color.ink : Color.card, in: RoundedRectangle(cornerRadius: 20))
                                }
                                .buttonStyle(.plain)
                                .disabled(running)
                            }
                        }
                    }
                    VStack(spacing: 0) {
                        ForEach(checks.indices, id: \.self) { i in
                            if i > 0 { Rectangle().fill(Color.line).frame(height: 1) }
                            HStack(spacing: 12) {
                                Image(systemName: checks[i].0).frame(width: 24)
                                Text(checks[i].1).font(Fonts.text(15, .semibold))
                                Spacer()
                                if verified || i < done {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.moss)
                                } else if running && i == done {
                                    ProgressView()
                                } else {
                                    Image(systemName: "circle").foregroundStyle(Color.line)
                                }
                            }
                            .foregroundStyle(Color.ink)
                            .padding(.horizontal, 16).padding(.vertical, 14)
                        }
                    }
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
                    Label("Demo only: no camera is used and nothing is stored.", systemImage: "lock.fill")
                        .font(Fonts.text(12, .medium))
                        .foregroundStyle(Color.softText)
                }
                .animation(.snappy, value: done)
            }
            if !verified {
                Button("Skip for now") {
                    state.orgIDStatus = .skipped
                    next()
                }
                .font(Fonts.text(15, .semibold))
                .foregroundStyle(Color.ink)
                .padding(.bottom, 12)
                .disabled(running)
            }
        }
    }

    private func start() {
        running = true
        done = 0
        for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7 * Double(i)) {
                done = i
                if i == 3 {
                    running = false
                    state.orgIDStatus = .verified
                }
            }
        }
    }
}

private struct OrgDoneStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "All set",
                     title: "Post your first event",
                     subtitle: "Your events show up on the map and in teens' Picked for you, matched by interest, age and language.",
                     buttonTitle: "Go to my events",
                     onContinue: next) {
            Mascot(shape: .star, color: .lemon, pose: .cheer)
                .frame(width: 220, height: 220)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Welcome

private struct WelcomeView: View {
    var onStart: () -> Void
    var onSkip: () -> Void
    @State private var appear = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    AppLogo(size: 48, animated: true)
                    Text("WYDUP")
                        .font(Fonts.text(17, .bold))
                        .tracking(0.5)
                        .foregroundStyle(Color.ink)
                    Spacer()
                    Text("Riviera · 13–19")
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(Color.softText)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Headline(lines: ["No plans?", "Now you do."], size: 56)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 24)
                    .padding(.top, 36)
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 20)

                Spacer(minLength: 12)

                // Three buddies hanging out on one line.
                HStack(spacing: 0) {
                    Mascot(shape: .star, color: .lemon, pose: .wave, showGround: false)
                        .frame(width: w * 0.32)
                    Mascot(shape: .blob, color: .brandRed, pose: .cheer, headband: true, showGround: false)
                        .frame(width: w * 0.32)
                        .zIndex(1)
                    Mascot(shape: .flower, color: .pink, pose: .chill, happyEyes: false, showGround: false)
                        .frame(width: w * 0.32)
                }
                .frame(width: w, height: w * 0.36, alignment: .bottom)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color.ink).frame(height: 2.5).padding(.horizontal, 24).offset(y: -w * 0.32 * 0.07 + 1)
                }
                .scaleEffect(appear ? 1 : 0.9, anchor: .bottom)
                .opacity(appear ? 1 : 0)

                Spacer(minLength: 12)

                Text("Find stuff to do around the Riviera, and people to do it with. Verified students only.")
                    .font(Fonts.text(16, .medium))
                    .foregroundStyle(Color.softText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 24)

                HStack(spacing: 12) {
                    Button("Get started", action: onStart)
                        .buttonStyle(PrimaryButtonStyle())
                    Button(action: onStart) {
                        Image(systemName: "arrow.right").font(.system(size: 20, weight: .semibold))
                    }
                    .buttonStyle(RoundButtonStyle(color: .brandRed, size: 56))
                    .accessibilityLabel(Text("Get started"))
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                Button("I already have an account", action: onSkip)
                    .font(Fonts.text(15, .semibold))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
        }
        .background(Color.canvas.ignoresSafeArea())
        .onAppear { withAnimation(.spring(duration: 0.8)) { appear = true } }
    }
}

/// A flat circle character with eyes, from the WYDUP friend family.
struct Friend: View {
    let color: Color
    /// -1 looks left, 0 straight, 1 right.
    var look: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(color)
                HStack(spacing: d * 0.1) {
                    eye(d); eye(d)
                }
                .offset(x: look * d * 0.12, y: -d * 0.12)
            }
            .frame(width: d, height: d)
        }
    }

    private func eye(_ d: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.cream).frame(width: d * 0.16, height: d * 0.16)
            Circle().fill(Color.ink).frame(width: d * 0.08, height: d * 0.08)
                .offset(x: look * d * 0.03)
        }
    }
}

// MARK: - Shared step layout

private struct StepScaffold<Content: View>: View {
    let eyebrow: LocalizedStringKey
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil
    var buttonTitle: LocalizedStringKey = "Continue"
    var canContinue = true
    let onContinue: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Eyebrow(text: eyebrow)
                    Text(title)
                        .display(38)
                        .foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(subtitle)
                            .font(Fonts.text(16))
                            .foregroundStyle(Color.softText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    content.padding(.top, 16)
                }
                .padding(24)
            }
            Button(action: onContinue) { Text(buttonTitle) }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.4)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
        }
    }
}

// MARK: - Age group

private struct AgeStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "Step 1 · You",
                     title: "How old are you?",
                     subtitle: "This helps us suggest the right plans for you.",
                     onContinue: next) {
            VStack(spacing: 14) {
                ForEach(AgeGroup.allCases) { g in
                    Button { state.ageGroup = g; state.age = g == .younger ? 14 : 16 } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(g.range)
                                    .bigNumber(48)
                                Text(g == .younger ? "Middle years" : "Older teens")
                                    .font(Fonts.text(14, .medium))
                                    .opacity(0.8)
                            }
                            Spacer()
                            Image(systemName: state.ageGroup == g ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 26))
                        }
                        .padding(22)
                        .foregroundStyle(state.ageGroup == g ? Color.cream : Color.ink)
                        .background(state.ageGroup == g ? (g == .younger ? Color.tomato : Color.brandRed) : Color.card,
                                    in: RoundedRectangle(cornerRadius: 28))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Verification

private struct VerifyStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void
    @State private var email = "lina@student.example"
    @State private var sending = false
    @FocusState private var focused: Bool

    var body: some View {
        @Bindable var state = state
        StepScaffold(eyebrow: "Step 2 · Verify",
                     title: state.verified ? "You're verified! 🎉" : "Show you're a real student",
                     subtitle: state.verified
                        ? "Everyone on WYDUP is checked like you. No fakes, no randoms."
                        : "We send a code to your school email. Nobody else ever sees it.",
                     buttonTitle: state.verified ? "Continue" : "Verify me",
                     canContinue: !sending && !state.name.isEmpty,
                     onContinue: {
                        if state.verified { next() } else { verify() }
                     }) {
            if state.verified {
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(Color.brandRed).frame(width: 170, height: 170)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 78))
                            .foregroundStyle(Color.cream)
                            .symbolEffect(.bounce, value: state.verified)
                    }
                    Text(state.name).display(24).foregroundStyle(Color.ink)
                    VerifiedBadge()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                .transition(.scale.combined(with: .opacity))
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    field("First name", text: $state.name)
                    field("School email", text: $email, keyboard: .emailAddress)
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                        Text("Only your first name is shown on WYDUP.")
                    }
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(Color.softText)
                    if sending {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Checking with your school…")
                                .font(Fonts.text(14, .medium))
                                .foregroundStyle(Color.softText)
                        }
                    }
                }
            }
        }
        .animation(.spring(duration: 0.5), value: state.verified)
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>,
                       keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
            TextField(title, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled()
                .font(Fonts.text(17, .medium))
                .padding(14)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                .focused($focused)
        }
    }

    private func verify() {
        focused = false
        sending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            sending = false
            state.verified = true
        }
    }
}

// MARK: - Interests

private struct InterestsStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "Step 3 · Interests",
                     title: "What are you into?",
                     subtitle: "Pick at least 3. We use these to find your people.",
                     canContinue: state.interests.count >= 3,
                     onContinue: next) {
            FlowLayout(spacing: 10) {
                ForEach(Interest.allCases) { i in
                    Button {
                        toggle(i)
                    } label: {
                        Chip(label: i.label, emoji: i.emoji, selected: state.interests.contains(i))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func toggle(_ i: Interest) {
        if state.interests.contains(i) { state.interests.remove(i) } else { state.interests.insert(i) }
    }
}

// MARK: - Languages

private struct LanguagesStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "Step 4 · Languages",
                     title: "Which languages do you speak?",
                     subtitle: "Even a little counts. We'll match you with plans you can join without stress.",
                     canContinue: !state.languages.isEmpty,
                     onContinue: next) {
            FlowLayout(spacing: 10) {
                ForEach(Language.allCases) { l in
                    Button {
                        if state.languages.contains(l) { state.languages.remove(l) } else { state.languages.insert(l) }
                    } label: {
                        Chip(label: l.label, emoji: l.flag, selected: state.languages.contains(l))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Vibe quiz

private struct QuizQuestion {
    let question: LocalizedStringKey
    let answers: [LocalizedStringKey]
}

private struct VibeQuizStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void
    @State private var index = 0

    private let questions: [QuizQuestion] = [
        QuizQuestion(question: "Saturday afternoon, you're…",
                     answers: ["Out moving 🏃", "Making something 🎨", "Chilling with snacks 🍿"]),
        QuizQuestion(question: "Big group or small crew?",
                     answers: ["The more the merrier 🎉", "4–6 is perfect 👌", "1 or 2 close friends 🫶"]),
        QuizQuestion(question: "Meeting new people makes you feel…",
                     answers: ["Excited 🤩", "A bit nervous 😬", "Depends on the day 🤷"]),
    ]

    var body: some View {
        let q = questions[index]
        ZStack {
        StepScaffold(eyebrow: "Vibe check · \(index + 1) of 3",
                     title: q.question,
                     buttonTitle: index < 2 ? "Next" : "See my vibe",
                     canContinue: state.vibe[index] != nil,
                     onContinue: {
                        if index < 2 { withAnimation { index += 1 } } else { next() }
                     }) {
            VStack(spacing: 12) {
                ForEach(q.answers.indices, id: \.self) { a in
                    Button { state.vibe[index] = a } label: {
                        HStack {
                            Text(q.answers[a]).font(Fonts.text(17, .semibold))
                            Spacer()
                            if state.vibe[index] == a {
                                Image(systemName: "checkmark.circle.fill")
                            }
                        }
                        .padding(20)
                        .foregroundStyle(state.vibe[index] == a ? Color.cream : Color.ink)
                        .background(state.vibe[index] == a ? Color.ink : Color.card,
                                    in: RoundedRectangle(cornerRadius: 24))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .id(index)
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
        }
        .clipped()
    }
}

// MARK: - Done

private struct DoneStep: View {
    @Environment(AppState.self) private var state
    let next: () -> Void

    var body: some View {
        StepScaffold(eyebrow: "All set",
                     title: "Your vibe: Chill explorer 🌊",
                     subtitle: "You like getting out there, in small groups. We'll pick plans that fit, and give you ice-breakers so walking in feels easy.",
                     buttonTitle: "Show me what's on",
                     onContinue: next) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Avatar(person: state.me, size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(state.name).display(22).foregroundStyle(Color.ink)
                        VerifiedBadge()
                    }
                }
                FlowLayout(spacing: 8) {
                    ForEach(state.me.interests) { Chip(label: $0.label, emoji: $0.emoji, compact: true) }
                    ForEach(state.me.languages) { Chip(label: $0.code, emoji: $0.flag, compact: true) }
                }
            }
            .padding(20)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        }
    }
}
