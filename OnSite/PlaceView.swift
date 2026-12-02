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
                    if let latest = v.list.first {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "lightbulb.max.fill").font(.title3).foregroundStyle(Theme.star)
                                .frame(width: 40, height: 40).background(Theme.star.opacity(0.15), in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Know before you go").font(.subheadline.weight(.bold))
                                Text(latest.tip).font(.subheadline)
                                Text("from \(latest.handle)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(16).surface()
                    }
                    RatingsByType(placeId: placeId)
                    SectionTitle(title: "Videos", subtitle: "From \(app.whoShort(v)) · newest first")
                        .padding(.top, 6)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                        ForEach(Array(v.list.enumerated()), id: \.element.id) { i, r in
                            Button { reel = ReelStart(list: v.list, start: r.id) } label: { VideoTile(review: r) }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Video by \(r.author), \(r.rating) stars")
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Label("No paid reviews on OnSite. Creators confirm they weren't paid or comped when they post.", systemImage: "checkmark.shield.fill")
                        .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 24)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.bg)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Share", systemImage: "square.and.arrow.up") { app.sharing = placeId }
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button { app.toggleSave(placeId) } label: {
                    Label(saved ? "Saved" : "Save to shortlist", systemImage: saved ? "bookmark.fill" : "bookmark")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .sensoryFeedback(.impact(weight: .light), trigger: saved)
                Button { app.openPost(placeId: placeId) } label: {
                    Label("Review", systemImage: "video.badge.plus").font(.headline).padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, 16).padding(.bottom, 8)
        }
        .fullScreenCover(item: $reel) { r in ReelSheet(start: r) }
    }

    private func hero(_ p: Place, _ v: Verdict) -> some View {
        ZStack(alignment: .bottomLeading) {
            ClipView(scene: p.scene, url: v.list.first?.clipURL ?? p.clipURL, live: true)
                .frame(height: 440)
            LinearGradient(colors: [.black.opacity(0.35), .clear, .clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 8) {
                Label("\(p.type) · \(p.city)", systemImage: p.typeIcon)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .glassEffect(.regular, in: Capsule())
                Text(p.name).font(.system(size: 32, weight: .heavy, design: .default)).lineLimit(2).minimumScaleFactor(0.8)
                Text(p.price).font(.subheadline.weight(.semibold)).opacity(0.9)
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
                Text(v.scoreText).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(app.accent.color)
                StarRow(rating: Int((v.score ?? 0).rounded()), size: 11)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(v.who.prefix(1).uppercased() + v.who.dropFirst()).font(.subheadline.weight(.bold))
                Label(Fmt.plural(v.count, "verified video"), systemImage: "checkmark.seal.fill")
                    .font(.footnote).foregroundStyle(Theme.verified)
                if let latest = v.list.first {
                    Text("Latest \(Fmt.month(latest.filmed))").font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16).surface()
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
            Text("Ratings by traveler type").font(.subheadline.weight(.bold))
            ForEach(Profile.travelerTypes) { t in
                let a = AppState.avg(app.reviews(for: placeId, t))
                let mine = app.profile == t
                HStack(spacing: 10) {
                    Image(systemName: t.icon).font(.footnote).frame(width: 20).foregroundStyle(mine ? app.accent.color : .secondary)
                    Text(t.label).font(.subheadline.weight(mine ? .bold : .regular)).frame(width: 70, alignment: .leading)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.tertiarySystemFill))
                            Capsule().fill(mine ? app.accent.color : Color.primary.opacity(0.7))
                                .frame(width: g.size.width * CGFloat((a ?? 0) / 5))
                        }
                    }
                    .frame(height: 8)
                    Text(a.map { String(format: "%.1f", $0) } ?? "—").font(.subheadline.monospacedDigit().weight(.semibold))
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
        .preferredColorScheme(.dark)
    }
}
