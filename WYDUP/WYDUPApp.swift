import SwiftUI

@main
struct WYDUPApp: App {
    @State private var state = AppState()

    init() {
        Fonts.registerBundled()
        // We draw our own floating tab bar.
        UITabBar.appearance().isHidden = true
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(state)
                .tint(.ink)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        ZStack {
            if state.onboarded {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlow()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: state.onboarded)
    }
}

struct MainTabView: View {
    @Environment(AppState.self) private var state

    private var barVisible: Bool {
        switch state.tab {
        case .discover: state.discoverPath.isEmpty
        case .people: state.peoplePath.isEmpty
        case .chats: state.chatsPath.isEmpty
        default: true
        }
    }

    var body: some View {
        @Bindable var state = state
        ZStack(alignment: .bottom) {
            TabView(selection: $state.tab) {
                DiscoverView().tag(Tab.discover)
                if state.isOrganiser {
                    // Organisers never get People or teen chats.
                    MyEventsView().tag(Tab.myEvents)
                    CreatePlanView().tag(Tab.create)
                } else {
                    PeopleView().tag(Tab.people)
                    ChatsView().tag(Tab.chats)
                }
                ProfileView().tag(Tab.me)
            }
            if barVisible {
                FloatingTabBar()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35), value: barVisible)
        .ignoresSafeArea(.keyboard)
    }
}

/// Floating pill tab bar: the selected tab is an outlined pill with its name,
/// and "+" (create a plan) is its own big round button.
struct FloatingTabBar: View {
    @Environment(AppState.self) private var state

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 2) {
                item(.discover, icon: "map.fill", label: "Discover")
                if state.isOrganiser {
                    item(.myEvents, icon: "calendar", label: "My events")
                } else {
                    item(.people, icon: "person.2.fill", label: "People")
                    item(.chats, icon: "bubble.left.and.bubble.right.fill", label: "Chats")
                }
                item(.me, icon: "person.crop.circle.fill", label: "Me")
            }
            .padding(5)
            .background(Color.cream, in: Capsule())
            .shadow(color: .black.opacity(0.14), radius: 14, y: 6)

            Spacer(minLength: 0)

            // Only verified organisers and schools can create events.
            if state.isOrganiser {
                Button { withAnimation(.spring(duration: 0.3)) { state.tab = state.tab == .create ? .myEvents : .create } } label: {
                    Image(systemName: state.tab == .create ? "xmark" : "plus")
                        .font(.system(size: 22, weight: .bold))
                }
                .buttonStyle(RoundButtonStyle(color: state.tab == .create ? .ink : .brandRed, size: 58))
                .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
                .accessibilityLabel(Text("Create an event"))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 2)
    }

    private func item(_ t: Tab, icon: String, label: LocalizedStringKey) -> some View {
        let on = state.tab == t
        return Button {
            withAnimation(.spring(duration: 0.3)) {
                if state.tab == t {
                    // Tapping the current tab goes back to its start.
                    switch t {
                    case .discover: state.discoverPath = []
                    case .people: state.peoplePath = []
                    case .chats: state.chatsPath = []
                    default: break
                    }
                }
                state.tab = t
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                if on { Text(label).font(Fonts.text(14, .semibold)).fixedSize() }
            }
            .foregroundStyle(on ? Color.ink : Color.softText)
            .padding(.horizontal, on ? 14 : 12)
            .frame(height: 46)
            .overlay(Capsule().stroke(Color.ink, lineWidth: on ? 1.6 : 0))
            .overlay(alignment: .topTrailing) {
                if t == .chats && state.events.contains(where: { state.joined.contains($0.id) && !$0.isOver }) && !on {
                    Circle().fill(Color.brandRed).frame(width: 9, height: 9).offset(x: -6, y: 9)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

extension View {
    /// Leaves room at the bottom of a tab's start screen for the floating tab bar.
    func tabBarSpace() -> some View {
        safeAreaInset(edge: .bottom) { Color.clear.frame(height: 70) }
    }
}
