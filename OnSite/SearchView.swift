import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        let q = app.query.trimmingCharacters(in: .whitespaces).lowercased()
        let hits = SampleData.places.filter { "\($0.name) \($0.city) \($0.kind.label)".lowercased().contains(q) }
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if !q.isEmpty {
                    if hits.isEmpty {
                        ContentUnavailableView.search(text: app.query).padding(.top, 40)
                    } else {
                        SectionTitle(title: Fmt.plural(hits.count, "place"), subtitle: "Scores from \(app.profile == .all ? "all travelers" : app.profile.plural)")
                        VStack(spacing: 10) { ForEach(hits) { NearRow(placeId: $0.id, detail: $0.cityShort) } }
                    }
                } else {
                    SearchCard()
                    destinations
                    topRated
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Explore")
        .searchable(text: $app.query, prompt: "Places, cities, hotels")
        .scrollDismissesKeyboard(.immediately)
    }

    private var destinations: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Destinations", subtitle: "Filmed by people who went")
            ScrollView(.horizontal) {
                HStack(spacing: 16) {
                    ForEach(Array(SampleData.cities.enumerated()), id: \.element) { i, c in
                        let p = SampleData.cover(c)
                        Button { app.dest = c; app.push(.results) } label: {
                            Polaroid(place: p, caption: c, sub: Fmt.plural(SampleData.places(in: c).count, "place"))
                                .rotationEffect(.degrees(i.isMultiple(of: 2) ? -2 : 2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(c), \(p.country)")
                    }
                }
                .padding(.vertical, 8).padding(.horizontal, 4)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private var topRated: some View {
        let ranked = SampleData.places.sorted { (app.verdict($0.id).score ?? 0) > (app.verdict($1.id).score ?? 0) }
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Top rated right now", subtitle: "For a \(app.profile.trip.lowercased())")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 14) {
                ForEach(ranked.prefix(8)) { PlaceTile(place: $0) }
            }
        }
    }
}

/// Where, When, Guests, Trip.
struct SearchCard: View {
    @Environment(AppState.self) private var app
    var body: some View {
        VStack(spacing: 0) {
            row("mappin.and.ellipse", "Where", app.dest ?? "Anywhere") { app.sheet = .destination }
            Divider().overlay(Theme.line).padding(.leading, 52)
            row("calendar", "When", "\(app.dates.label), 7 nights") { app.sheet = .dates }
            Divider().overlay(Theme.line).padding(.leading, 52)
            row("person.2.fill", "Guests", Fmt.count(app.guests, "guest", "guests")) { app.sheet = .guests }
            Divider().overlay(Theme.line).padding(.leading, 52)
            row(app.profile.icon, "Trip", app.profile.trip) { app.sheet = .tripType }
            Button { app.push(.results) } label: { PrimaryLabel(text: "Search", icon: "magnifyingglass") }
                .buttonStyle(.glassProminent)
                .padding(14)
        }
        .surface()
    }

    private func row(_ icon: String, _ k: String, _ v: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(Theme.ink).frame(width: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(k).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(v).font(.headline)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

struct Polaroid: View {
    let place: Place
    let caption: String
    let sub: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ClipView(scene: place.scene, url: place.clipURL)
                .frame(width: 132, height: 150)
                .clipShape(Rectangle())
            VStack(alignment: .leading, spacing: 0) {
                Text(caption).font(.system(size: 17, weight: .heavy))
                Text(sub).font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2).padding(.bottom, 4)
        }
        .padding(8)
        .background(Theme.card)
        .overlay(Rectangle().stroke(Theme.line))
        .shadow(color: Color(hex: 0x5A4A2A).opacity(0.18), radius: 6, y: 3)
    }
}

struct PlaceTile: View {
    let place: Place
    @Environment(AppState.self) private var app
    var body: some View {
        let v = app.verdict(place.id)
        Button { app.open(place.id) } label: {
            VStack(alignment: .leading, spacing: 8) {
                ClipView(scene: place.scene, url: place.clipURL)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(alignment: .topLeading) { ScorePill(score: v.scoreText).padding(8) }
                    .overlay(alignment: .topTrailing) {
                        if app.isSaved(place.id) {
                            Image(systemName: "bookmark.fill").font(.caption.weight(.bold)).foregroundStyle(.white)
                                .padding(7).background(Theme.ink, in: Circle()).padding(8)
                        }
                    }
                VStack(alignment: .leading, spacing: 1) {
                    Text(place.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    Text("\(place.kind.label) · \(place.cityShort)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    Text(place.price).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                }
                .padding(.horizontal, 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(place.name), \(place.cityShort), rated \(v.scoreText)")
    }
}

struct ResultsView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        let base = SampleData.places.filter { app.dest == nil || $0.cityShort == app.dest }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 10) {
                    Image(systemName: app.profile.icon).foregroundStyle(Theme.ink)
                    Text("Scores for a \(app.profile.trip.lowercased())").font(.subheadline.weight(.semibold))
                    Spacer()
                    Button("Change") { app.sheet = .tripType }.font(.subheadline.weight(.bold))
                }
                .padding(14).surface(16)
                ForEach(Kind.allCases) { k in
                    let list = sorted(base.filter { $0.kind == k })
                    if !list.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: k.plural, subtitle: k == .stay ? "Price per night" : "Price per person")
                            ForEach(list) { p in NearRow(placeId: p.id, detail: p.area) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle(app.dest ?? "Everywhere")
        .navigationSubtitle("\(app.dates.label) · \(Fmt.count(app.guests, "guest", "guests"))")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort", selection: Bindable(app).sort) {
                        ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0) }
                    }
                } label: { Label("Sort", systemImage: "arrow.up.arrow.down") }
            }
        }
    }

    private func sorted(_ l: [Place]) -> [Place] {
        switch app.sort {
        case .rated: l.sorted { (app.verdict($0.id).score ?? 0) > (app.verdict($1.id).score ?? 0) }
        case .low: l.sorted { $0.cost < $1.cost }
        case .videos: l.sorted { app.verdict($0.id).total > app.verdict($1.id).total }
        }
    }
}
