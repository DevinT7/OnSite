import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var app
    private let categories: [(String, String)] = [("Hotel", "bed.double.fill"), ("Restaurant", "fork.knife"),
                                                  ("Excursion", "figure.hiking"), ("Destination", "mountain.2.fill")]

    var body: some View {
        @Bindable var app = app
        let q = app.query.trimmingCharacters(in: .whitespaces).lowercased()
        let filtering = !q.isEmpty || app.category != nil
        let hits = SampleData.places.filter {
            (q.isEmpty || "\($0.name) \($0.city) \($0.type)".lowercased().contains(q)) && (app.category == nil || $0.type == app.category)
        }
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                categoryChips
                if filtering {
                    if hits.isEmpty {
                        ContentUnavailableView.search(text: app.query).padding(.top, 40)
                    } else {
                        SectionTitle(title: Fmt.plural(hits.count, "place"), subtitle: "Scores \(app.profile == .all ? "from everyone" : "from \(app.profile.plural)")")
                        VStack(spacing: 12) { ForEach(hits) { ResultRow(place: $0) } }
                    }
                } else {
                    destinations
                    topRated
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Explore")
        .searchable(text: $app.query, prompt: "Places, cities, hotels…")
        .scrollDismissesKeyboard(.immediately)
    }

    private var categoryChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(categories, id: \.0) { c in
                    let on = app.category == c.0
                    Button { withAnimation(.snappy) { app.category = on ? nil : c.0 } } label: {
                        Label(c.0 + "s", systemImage: c.1).font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .foregroundStyle(on ? .white : .primary)
                            .background(on ? AnyShapeStyle(app.accent.color) : AnyShapeStyle(Theme.card), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private var destinations: some View {
        let cities = Dictionary(grouping: SampleData.places, by: \.city).sorted { $0.value.count > $1.value.count }
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Destinations", subtitle: "Filmed on site by real travelers")
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(cities, id: \.key) { city, places in
                        Button { withAnimation(.snappy) { app.query = places[0].cityShort } } label: {
                            ZStack(alignment: .bottomLeading) {
                                ClipView(scene: places[0].scene, url: places[0].clipURL)
                                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(places[0].cityShort).font(.title3.weight(.heavy))
                                    Text("\(places[0].country) · \(Fmt.plural(places.count, "place"))").font(.caption.weight(.semibold)).opacity(0.85)
                                }
                                .foregroundStyle(.white).padding(12)
                            }
                            .frame(width: 150, height: 210)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private var topRated: some View {
        let ranked = SampleData.places.sorted { (app.verdict($0.id).score ?? 0) > (app.verdict($1.id).score ?? 0) }
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Top rated for \(app.profile == .all ? "everyone" : app.profile.plural)",
                         subtitle: "Change who you travel as on the Home feed")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(ranked) { PlaceTile(place: $0) }
            }
        }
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
                                .padding(7).background(app.accent.color, in: Circle()).padding(8)
                        }
                    }
                VStack(alignment: .leading, spacing: 1) {
                    Text(place.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    Text("\(place.cityShort) · \(place.price)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .padding(.horizontal, 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(place.name), \(place.cityShort), rated \(v.scoreText)")
    }
}

private struct ResultRow: View {
    let place: Place
    @Environment(AppState.self) private var app
    var body: some View {
        let v = app.verdict(place.id)
        Button { app.open(place.id) } label: {
            HStack(spacing: 14) {
                ClipView(scene: place.scene, url: place.clipURL)
                    .frame(width: 72, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    Text(place.name).font(.headline).lineLimit(2)
                    Label("\(place.type) · \(place.city)", systemImage: place.typeIcon).font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        StarRow(rating: Int((v.score ?? 0).rounded()), size: 10)
                        Text(v.scoreText).font(.caption.weight(.bold))
                        Text("· \(Fmt.plural(v.count, "video"))").font(.caption).foregroundStyle(.secondary)
                    }
                    Text(place.price).font(.caption.weight(.semibold)).foregroundStyle(app.accent.color)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(10).surface(20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
