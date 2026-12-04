import SwiftUI

struct PlaceView: View {
    let placeId: String
    @Environment(AppState.self) private var app
    @State private var reel: ReelStart?

    var body: some View {
        let p = SampleData.place(placeId)
        let v = app.verdict(placeId)
        let saved = app.isSaved(placeId)
        ScrollView {
            VStack(spacing: 0) {
                hero(p, v)
                VStack(spacing: 16) {
                    scoreCard(v)
                    statsGrid(p)
                    bestLeast(v)
                    if p.kind == .stay { nearHotel(p) } else { hotelsNearby(p) }
                    RatingsByType(placeId: placeId)
                    SectionTitle(title: "Videos", subtitle: "From \(app.whoShort(v)) · newest first")
                        .padding(.top, 6)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                        ForEach(v.list) { r in
                            Button { reel = ReelStart(list: v.list, start: r.id) } label: { VideoTile(review: r) }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Video by \(r.author), \(r.rating) stars")
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Button { app.openPost(placeId: placeId) } label: {
                        PrimaryLabel(text: "Been here? Post your video", icon: "video.badge.plus")
                    }
                    .buttonStyle(.glass)
                    Text("No paid reviews on OnSite. Every reviewer gets $15 off their next OnSite booking, the same at any rating. Clips in this prototype are sample stock footage.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 24)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.bg)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(saved ? "Saved" : "Save", systemImage: saved ? "bookmark.fill" : "bookmark") { app.toggleSave(placeId) }
                    .sensoryFeedback(.impact(weight: .light), trigger: saved)
                Button("Share", systemImage: "square.and.arrow.up") { app.sharing = placeId }
            }
        }
        .safeAreaInset(edge: .bottom) { bookBar(p) }
        .fullScreenCover(item: $reel) { r in ReelSheet(start: r) }
    }

    private func bookBar(_ p: Place) -> some View {
        BottomBar {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(p.priceShort).font(.title3.weight(.heavy))
                        if p.cost > 0 { Text(p.unit).font(.caption).foregroundStyle(.secondary) }
                    }
                    Text("\(app.dates.label) · \(Fmt.count(app.guests, "guest", "guests"))").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let b = app.isBooked(placeId) {
                    Button { app.push(.booked(b.id)) } label: { Label("Booked · View trip", systemImage: "checkmark.seal.fill").font(.headline).padding(.vertical, 6) }
                        .buttonStyle(.glass)
                } else {
                    Button { app.push(.book(placeId)) } label: { Text("Book").font(.headline).padding(.horizontal, 22).padding(.vertical, 6) }
                        .buttonStyle(.glassProminent)
                }
            }
        }
    }

    private func hero(_ p: Place, _ v: Verdict) -> some View {
        let latest = v.list.first
        return ZStack(alignment: .bottomLeading) {
            ClipView(scene: p.scene, url: latest?.clipURL ?? p.clipURL, live: true)
                .frame(height: 440)
            LinearGradient(colors: [.black.opacity(0.35), .clear, .clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Label("\(p.kind.label) · \(p.city)", systemImage: p.typeIcon)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .glassEffect(.regular, in: Capsule())
                    if latest?.videoURL == nil { SampleTag() }
                }
                Text(p.name).font(.system(size: 32, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.8)
                if let latest {
                    HStack(spacing: 6) {
                        Avatar(review: latest, size: 22)
                        Text("Latest video by \(latest.handle) · \(Fmt.month(latest.filmed))").font(.subheadline.weight(.semibold))
                    }
                    .opacity(0.95)
                }
            }
            .foregroundStyle(.white)
            .padding(20)
        }
        .frame(height: 440)
        .clipped()
    }

    private func scoreCard(_ v: Verdict) -> some View {
        HStack(spacing: 16) {
            VStack(spacing: 2) {
                Text(v.scoreText).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink)
                StarRow(rating: Int((v.score ?? 0).rounded()), size: 11)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(app.fromLine(v)).font(.subheadline.weight(.bold))
                Text(app.profile == .all ? "Pick a trip type to see scores from people like you." : "Rated by people on a \(app.profile.trip.lowercased()).")
                    .font(.footnote).foregroundStyle(.secondary)
                Button { app.sheet = .tripType } label: { Text("Change trip type").font(.footnote.weight(.bold)) }
            }
            Spacer(minLength: 0)
            Button { app.sheet = .verify(placeId) } label: { Stamp(text: "Verified", color: Theme.verified, size: 11) }
                .buttonStyle(.plain)
                .accessibilityLabel("How videos are checked")
        }
        .padding(16).surface()
    }

    private func statsGrid(_ p: Place) -> some View {
        let best = app.bestFor(placeId)
        let cells: [(String, String, String)] = [
            ("hand.thumbsup.fill", "Liked it", "\(app.likedPercent(placeId))%"),
            (best?.icon ?? "person.2.fill", "Best for", best?.trip ?? "Any trip"),
            ("video.fill", "Real videos", "\(app.reviews(for: placeId, .all).count)"),
            ("creditcard.fill", "You pay", p.price),
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(cells, id: \.1) { c in
                VStack(alignment: .leading, spacing: 4) {
                    Label(c.1, systemImage: c.0).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(c.2).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14).surface(18)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func bestLeast(_ v: Verdict) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            row("hand.thumbsup.fill", Theme.verified, "Best thing", SampleData.best[placeId] ?? "")
            Divider().overlay(Theme.line)
            row("hand.thumbsdown.fill", Theme.warm, "Least favorite thing", SampleData.headsUp[placeId] ?? "")
            if let latest = v.list.first(where: { !$0.tip.isEmpty }) {
                Divider().overlay(Theme.line)
                row("lightbulb.max.fill", Theme.star, "Know before you go", latest.tip, from: latest.handle)
            }
        }
        .padding(16).surface()
    }

    private func row(_ icon: String, _ tint: Color, _ title: String, _ text: String, from: String? = nil) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.body).foregroundStyle(tint)
                .frame(width: 36, height: 36).background(tint.opacity(0.13), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.bold))
                Text(text).font(.subheadline)
                if let from { Text("from \(from)").font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
        }
    }

    private func nearHotel(_ p: Place) -> some View {
        let near = SampleData.near[placeId] ?? []
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Near this hotel", subtitle: "Plan your days around where you sleep")
            ForEach(near, id: \.0) { id, how in
                NearRow(placeId: id, detail: how)
            }
            Button { app.startTrip(placeId) } label: { PrimaryLabel(text: "Start a trip from here", icon: "map.fill") }
                .buttonStyle(.glassProminent)
                .tint(Theme.warm)
        }
    }

    private func hotelsNearby(_ p: Place) -> some View {
        let hotels = SampleData.places.filter { $0.kind == .stay && $0.city == p.city }
        return Group {
            if !hotels.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(title: "Hotels nearby", subtitle: "Scored by \(app.profile == .all ? "all travelers" : app.profile.plural)")
                    ForEach(hotels) { h in
                        let how = SampleData.near[h.id]?.first { $0.0 == placeId }?.1 ?? h.area
                        NearRow(placeId: h.id, detail: how)
                    }
                }
            }
        }
    }
}

/// Compact row used for nearby places, results and saved lists.
struct NearRow: View {
    let placeId: String
    let detail: String
    var trailing: AnyView? = nil
    @Environment(AppState.self) private var app
    var body: some View {
        let p = SampleData.place(placeId)
        let v = app.verdict(placeId)
        HStack(spacing: 12) {
            Button { app.open(placeId) } label: {
                HStack(spacing: 12) {
                    ClipView(scene: p.scene, url: p.clipURL)
                        .frame(width: 64, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(p.name).font(.subheadline.weight(.bold)).lineLimit(2)
                        Text("\(p.kind.label) · \(detail)").font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill").font(.system(size: 10)).foregroundStyle(Theme.star)
                            Text(v.scoreText).font(.caption.weight(.bold))
                            Text("· \(p.price)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let trailing { trailing } else {
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
        }
        .padding(10).surface(18)
    }
}

struct VideoTile: View {
    let review: Review
    var body: some View {
        ClipView(scene: review.place.scene, url: review.clipURL)
            .aspectRatio(9 / 14, contentMode: .fill)
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: 4) {
                    Avatar(review: review, size: 20)
                    Spacer(minLength: 0)
                    ScorePill(score: "\(review.rating)")
                }
                .padding(6)
            }
            .overlay(alignment: .topTrailing) {
                Image(systemName: "play.fill").font(.caption).foregroundStyle(.white).padding(7).shadow(radius: 3)
            }
            .clipped()
            .contentShape(Rectangle())
    }
}

private struct RatingsByType: View {
    let placeId: String
    @Environment(AppState.self) private var app
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ratings by trip type").font(.subheadline.weight(.bold))
            ForEach(Profile.travelerTypes) { t in
                let a = AppState.avg(app.reviews(for: placeId, t))
                let mine = app.profile == t
                HStack(spacing: 10) {
                    Image(systemName: t.icon).font(.footnote).frame(width: 20).foregroundStyle(mine ? Theme.ink : Color.secondary)
                    Text(t.label).font(.subheadline.weight(mine ? .bold : .regular)).frame(width: 70, alignment: .leading)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.fill)
                            Capsule().fill(mine ? Theme.ink : Color.primary.opacity(0.55))
                                .frame(width: g.size.width * CGFloat((a ?? 0) / 5))
                        }
                    }
                    .frame(height: 8)
                    Text(a.map { String(format: "%.1f", $0) } ?? "-").font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(a == nil ? .secondary : .primary).frame(width: 30, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(t.label): \(a.map { String(format: "%.1f", $0) } ?? "no ratings yet")")
            }
        }
        .padding(16).surface()
    }
}

struct ReelStart: Identifiable { let list: [Review]; let start: String; var id: String { start } }

/// Full-screen swipeable player for a place's videos.
struct ReelSheet: View {
    let start: ReelStart
    @State private var position: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                ReelPager(reviews: start.list, position: $position, insets: geo.safeAreaInsets, showsPlace: false)
                    .environment(\.colorScheme, .dark)
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42).glassEffect(.regular.interactive(), in: Circle())
                }
                .accessibilityLabel("Close")
                .padding(.leading, 16).padding(.top, geo.safeAreaInsets.top + 4)
            }
            .ignoresSafeArea()
        }
        .onAppear { position = start.start }
        .environment(\.colorScheme, .dark)
    }
}
