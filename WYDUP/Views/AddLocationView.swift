import SwiftUI
import MapKit

/// Lets an organiser add a new public venue: search an address or place,
/// fine-tune the pin on the map, name it, and confirm it's public.
struct AddLocationView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    /// Called with the new place's id.
    let onAdd: (String) -> Void

    @State private var search = SearchModel()
    @State private var query = ""
    @State private var name = ""
    @State private var address = ""
    @State private var coordinate: CLLocationCoordinate2D?
    @State private var camera: MapCameraPosition = .region(Self.riviera)
    @State private var isPublic = false
    @State private var resolving = false
    @FocusState private var searchFocused: Bool

    static let riviera = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 46.445, longitude: 6.88),
        span: MKCoordinateSpan(latitudeDelta: 0.09, longitudeDelta: 0.14))

    private var canAdd: Bool {
        coordinate != nil && name.trimmingCharacters(in: .whitespaces).count >= 3 && isPublic
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Headline(lines: ["Add a", "location"], size: 48)

                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.softText)
                        TextField("Search a place or address", text: $query)
                            .font(Fonts.text(16, .medium))
                            .autocorrectionDisabled()
                            .focused($searchFocused)
                            .onChange(of: query) { search.update(query) }
                        if !query.isEmpty {
                            Button { query = ""; search.results = [] } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Color.softText)
                            }
                        }
                    }
                    .padding(14)
                    .background(Color.card, in: Capsule())

                    if searchFocused && !search.results.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(Array(search.results.prefix(6).enumerated()), id: \.offset) { i, r in
                                if i > 0 { Rectangle().fill(Color.line).frame(height: 1) }
                                Button { pick(r) } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "mappin.circle.fill")
                                            .font(.system(size: 22)).foregroundStyle(Color.brandRed)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(r.title).font(Fonts.text(15, .semibold)).foregroundStyle(Color.ink)
                                            if !r.subtitle.isEmpty {
                                                Text(r.subtitle).font(Fonts.text(13)).foregroundStyle(Color.softText)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 12)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
                    }

                    // Map with a centre pin you can move by dragging the map.
                    ZStack {
                        Map(position: $camera) {
                            ForEach(state.allPlaces) { p in
                                Annotation("", coordinate: p.coordinate) {
                                    Circle().fill(Color.ink.opacity(0.35)).frame(width: 10, height: 10)
                                }
                                .annotationTitles(.hidden)
                            }
                        }
                        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
                        .onMapCameraChange(frequency: .onEnd) { ctx in
                            guard coordinate != nil else { return }
                            coordinate = ctx.region.center
                        }
                        if coordinate != nil {
                            VStack(spacing: -1) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.cream, Color.brandRed)
                                Rectangle().fill(Color.brandRed).frame(width: 3, height: 14)
                            }
                            .offset(y: -26)
                            .allowsHitTesting(false)
                        } else {
                            Text("Search above to place the pin")
                                .font(Fonts.text(14, .semibold))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(Color.cream, in: Capsule())
                                .allowsHitTesting(false)
                        }
                    }
                    .frame(height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    if coordinate != nil {
                        Text("Drag the map to move the pin to the exact meeting spot.")
                            .font(Fonts.text(12, .medium)).foregroundStyle(Color.softText)
                    }

                    // Name + address
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Location name").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                        TextField("e.g. Salle de Subriez", text: $name)
                            .font(.system(size: 24, weight: .black).width(.compressed))
                        Rectangle().fill(Color.ink).frame(height: 2)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Address / meeting point").font(Fonts.text(13, .bold)).foregroundStyle(Color.softText)
                        TextField("Street, number, town", text: $address, axis: .vertical)
                            .lineLimit(1...3)
                            .font(Fonts.text(16))
                            .padding(14)
                            .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
                    }
                    if let c = coordinate {
                        Label("Closest town: \(Town.nearest(lat: c.latitude, lon: c.longitude).label)",
                              systemImage: "building.2")
                            .font(Fonts.text(13, .semibold)).foregroundStyle(Color.ink)
                    }

                    Toggle(isOn: $isPublic) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("This is a public place").font(Fonts.text(15, .bold))
                            Text("Not a home or private address. Teens only ever meet at public venues.")
                                .font(Fonts.text(12)).foregroundStyle(Color.softText)
                        }
                    }
                    .tint(.ink)
                    .padding(16)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 22))

                    Button(action: add) { Text("Add location") }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(!canAdd)
                        .opacity(canAdd ? 1 : 0.35)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.canvas.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .overlay {
                if resolving { ProgressView().padding(20).background(Color.cream, in: RoundedRectangle(cornerRadius: 16)) }
            }
        }
    }

    private func pick(_ r: MKLocalSearchCompletion) {
        searchFocused = false
        resolving = true
        let req = MKLocalSearch.Request(completion: r)
        req.region = Self.riviera
        MKLocalSearch(request: req).start { resp, _ in
            resolving = false
            guard let item = resp?.mapItems.first else { return }
            let c = item.placemark.coordinate
            coordinate = c
            if name.isEmpty { name = item.name ?? r.title }
            address = [r.title, r.subtitle].filter { !$0.isEmpty }.joined(separator: ", ")
            withAnimation(.easeInOut(duration: 0.6)) {
                camera = .region(MKCoordinateRegion(center: c,
                    span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)))
            }
        }
    }

    private func add() {
        guard let c = coordinate else { return }
        let p = state.addPlace(name: name.trimmingCharacters(in: .whitespaces),
                               address: address.isEmpty ? name : address,
                               lat: c.latitude, lon: c.longitude)
        onAdd(p.id)
        dismiss()
    }
}

/// Live address/place suggestions, biased to the Riviera.
@Observable
final class SearchModel: NSObject, MKLocalSearchCompleterDelegate {
    var results: [MKLocalSearchCompletion] = []
    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.region = AddLocationView.riviera
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func update(_ q: String) {
        if q.trimmingCharacters(in: .whitespaces).count < 2 { results = []; return }
        completer.queryFragment = q
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        results = completer.results
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        results = []
    }
}
