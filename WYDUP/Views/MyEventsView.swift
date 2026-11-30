import SwiftUI

/// Organiser dashboard: your published events with simple numbers.
/// Organisers see counts only, never the teens' names or profiles.
struct MyEventsView: View {
    @Environment(AppState.self) private var state
    @State private var editing: Event?

    var body: some View {
        NavigationStack {
            ScrollView {
                let mine = state.myEvents
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.seal.fill")
                                Text(state.orgName).lineLimit(1)
                            }
                            .font(Fonts.text(14, .semibold))
                            .foregroundStyle(Color.softText)
                            Headline(lines: ["My", "events"], size: 56)
                        }
                        Spacer()
                    }
                    .padding(.top, 8)

                    IDCheckBanner()
                    stats(mine)

                    if mine.isEmpty {
                        VStack(spacing: 14) {
                            Mascot(shape: .star, color: .lemon, pose: .wave)
                                .frame(width: 150, height: 150)
                            Text("No events yet").poster(32)
                            Text("Post your first event. It shows up on the map and in teens' Picked for you.")
                                .font(Fonts.text(15))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.softText)
                            Button("Create an event") { state.tab = .create }
                                .buttonStyle(PrimaryButtonStyle())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 32))
                    }

                    ForEach(mine) { e in
                        VStack(spacing: 8) {
                            Button {
                                state.tab = .discover
                                state.discoverPath = [.event(e.id)]
                            } label: {
                                OrgEventRow(event: e)
                            }
                            .buttonStyle(.plain)
                            HStack(spacing: 8) {
                                Button { editing = e } label: {
                                    Label("Edit", systemImage: "pencil")
                                        .font(Fonts.text(14, .semibold))
                                        .foregroundStyle(Color.cream)
                                        .padding(.horizontal, 16).padding(.vertical, 9)
                                        .background(Color.ink, in: Capsule())
                                }
                                Button {
                                    state.tab = .discover
                                    state.discoverPath = [.event(e.id)]
                                } label: {
                                    Label("View as teen sees it", systemImage: "eye")
                                        .font(Fonts.text(14, .semibold))
                                        .foregroundStyle(Color.ink)
                                        .padding(.horizontal, 16).padding(.vertical, 9)
                                        .background(Color.card, in: Capsule())
                                }
                                Spacer()
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Organiser rules").poster(24)
                        rule("lock.shield.fill", "You see how many teens are going, never who.")
                        rule("bubble.left.and.exclamationmark.bubble.right", "No private messages with teens.")
                        rule("mappin.and.ellipse", "Events only at public venues.")
                        rule("person.badge.clock", "Age range is shown and enforced by parental controls.")
                    }
                    .padding(18)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 26))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.canvas.ignoresSafeArea())
            .tabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $editing) { e in CreatePlanView(editing: e) }
        }
    }

    private func stats(_ mine: [Event]) -> some View {
        HStack(spacing: 0) {
            stat("\(mine.count)", "Events")
            Rectangle().fill(Color.line).frame(width: 1, height: 56)
            stat("\(mine.reduce(0) { $0 + $1.upcoming.count })", "Sessions")
            Rectangle().fill(Color.line).frame(width: 1, height: 56)
            stat("\(mine.reduce(0) { $0 + state.goingCount($1) })", "Going")
        }
        .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }

    private func stat(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(Fonts.text(12, .medium)).foregroundStyle(Color.softText)
            Text(value).bigNumber(44).foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 10)
    }

    private func rule(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: icon)
            .font(Fonts.text(14, .medium))
            .foregroundStyle(Color.ink)
    }
}

private struct OrgEventRow: View {
    @Environment(AppState.self) private var state
    let event: Event

    var body: some View {
        HStack(spacing: 14) {
            InterestMascot(interest: event.interest, color: .cream, animated: false, showGround: false)
                .padding(6)
                .frame(width: 64, height: 64)
                .background(Color.ink.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title).poster(24).foregroundStyle(Color.ink).lineLimit(1)
                Text("\(event.whenText) · \(event.place.name)")
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(Color.ink.opacity(0.7))
                    .lineLimit(1)
                Text("\(event.ageText) · \(event.priceText)\(event.moreDates > 0 ? " · +\(event.moreDates) dates" : "")")
                    .font(Fonts.text(12, .semibold))
                    .foregroundStyle(Color.ink.opacity(0.7))
            }
            Spacer(minLength: 0)
            VStack(spacing: -4) {
                Text("\(state.goingCount(event))").bigNumber(34)
                Text("/\(event.maxGroup)").font(Fonts.text(11, .medium)).foregroundStyle(Color.ink.opacity(0.6))
            }
            .foregroundStyle(Color.ink)
        }
        .padding(16)
        .background(event.interest.color, in: RoundedRectangle(cornerRadius: 28))
    }
}

/// Reminder shown to organisers who skipped the ID check at sign-up.
struct IDCheckBanner: View {
    @Environment(AppState.self) private var state

    var body: some View {
        if state.isOrganiser && state.orgIDStatus != .verified {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "person.text.rectangle")
                    .font(.system(size: 22, weight: .semibold))
                VStack(alignment: .leading, spacing: 6) {
                    Text("ID check pending").font(Fonts.text(16, .bold))
                    Text("You skipped the ID check. It will be required before your events go public.")
                        .font(Fonts.text(13))
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Verify my ID") {
                        withAnimation { state.orgIDStatus = .verified }
                    }
                    .font(Fonts.text(14, .semibold))
                    .foregroundStyle(Color.cream)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Color.ink, in: Capsule())
                    .padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(Color.ink)
            .padding(16)
            .background(Color.lemon, in: RoundedRectangle(cornerRadius: 24))
        }
    }
}
