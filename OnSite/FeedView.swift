import SwiftUI

struct FeedView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            ZStack(alignment: .top) {
                Color.black
                let list = app.feed
                if list.isEmpty {
                    ContentUnavailableView("No videos yet", systemImage: "video.slash",
                                           description: Text("Nothing here yet. Try All."))
                        .foregroundStyle(.white)
                } else {
                    ReelPager(reviews: list, position: $app.feedPosition, insets: insets)
                        .environment(\.colorScheme, .dark)
                }
                topBar.padding(.top, insets.top)
                    .environment(\.colorScheme, .dark)
                if !app.hintSeen && !list.isEmpty {
                    CoachBubble().frame(maxHeight: .infinity).padding(.horizontal, 40)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            ScrollView(.horizontal) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        Button { app.sheet = .tripType } label: {
                            HStack(spacing: 5) {
                                Image(systemName: app.profile.icon).font(.system(size: 12, weight: .bold))
                                Text(app.profile == .all ? "Any trip" : app.profile.label).font(.footnote.weight(.bold))
                                Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy)).opacity(0.8)
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.tint(Theme.warm.opacity(0.85)).interactive(), in: Capsule())
                        .accessibilityLabel("Trip type, \(app.profile.trip)")
                        ForEach([Kind?.none] + Kind.allCases.map { Optional($0) }, id: \.self) { k in
                            let on = app.kind == k
                            Button {
                                withAnimation(.snappy) { app.kind = k; app.feedPosition = app.feed.first?.id }
                            } label: {
                                Text(k?.plural ?? "All")
                                    .font(.footnote.weight(on ? .bold : .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 9)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(on ? .regular.tint(Theme.ink.opacity(0.85)).interactive() : .regular.interactive(), in: Capsule())
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.leading, 16).padding(.trailing, 8).padding(.vertical, 4)
                }
            }
            .scrollIndicators(.hidden)
            .sensoryFeedback(.selection, trigger: app.kind)
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.88), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            Menu {
                Section("Accent") {
                    Picker("Accent", selection: Bindable(app).accent) {
                        ForEach(AccentChoice.allCases) { Text($0.label).tag($0) }
                    }
                }
                Button("Edit feed preferences", systemImage: "slider.horizontal.below.square.filled.and.square") { app.editPrefs() }
                Button("Reset demo", systemImage: "arrow.counterclockwise", role: .destructive) { app.reset() }
            } label: {
                Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .padding(.trailing, 12)
            .accessibilityLabel("Demo settings")
        }
    }
}

/// Vertical, full-screen, one-clip-per-page pager.
struct ReelPager: View {
    let reviews: [Review]
    @Binding var position: String?
    let insets: EdgeInsets
    var showsPlace = true

    var body: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(reviews) { r in
                    ClipCard(review: r, active: (position ?? reviews.first?.id) == r.id, insets: insets, showsPlace: showsPlace)
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id(r.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $position)
        .scrollIndicators(.hidden)
        .ignoresSafeArea()
        .background(.black)
    }
}

struct ClipCard: View {
    let review: Review
    let active: Bool
    let insets: EdgeInsets
    var showsPlace = true
    @Environment(AppState.self) private var app
    @State private var expanded = false
    @State private var burst = false

    var body: some View {
        let p = review.place
        let v = app.verdict(p.id)
        let s = Fmt.split(review.caption)
        let saved = app.isSaved(p.id)
        ZStack(alignment: .bottom) {
            ClipView(scene: p.scene, url: review.clipURL, live: true, playing: active)
                .onTapGesture(count: 2) { doubleTapSave(p.id) }
            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom).frame(height: 180)
                Spacer()
                LinearGradient(colors: [.clear, .black.opacity(expanded ? 0.85 : 0.7)], startPoint: .top, endPoint: .bottom)
                    .frame(height: expanded ? 520 : 380)
            }
            .allowsHitTesting(false)

            if burst {
                Image(systemName: "bookmark.fill").font(.system(size: 96)).foregroundStyle(.white, app.accent.color)
                    .shadow(radius: 20).transition(.scale(scale: 0.3).combined(with: .opacity))
                    .frame(maxHeight: .infinity)
            }

            HStack(alignment: .bottom, spacing: 14) {
                meta(p, v, s)
                rail(p, v, saved)
            }
            .padding(.leading, 16).padding(.trailing, 10)
            .padding(.bottom, insets.bottom + 14)
        }
        .foregroundStyle(.white)
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(p.name), review by \(review.author)")
        .onChange(of: active) { _, isActive in if !isActive { expanded = false } }
    }

    private func doubleTapSave(_ id: String) {
        if !app.isSaved(id) { app.toggleSave(id) }
        withAnimation(.spring(duration: 0.3, bounce: 0.5)) { burst = true }
        Task { try? await Task.sleep(for: .seconds(0.7)); withAnimation(.easeOut) { burst = false } }
    }

    private func meta(_ p: Place, _ v: Verdict, _ s: (first: String, rest: String)) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Label(app.reason(review), systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .glassEffect(.regular.tint(Theme.warm.opacity(0.7)), in: Capsule())
                if review.videoURL == nil { SampleTag() }
            }
            HStack(spacing: 6) {
                Text(review.handle).font(.headline)
                VerifiedBadge(size: 15)
                Text("· \(Fmt.count(review.visits, "trip", "trips"))").font(.footnote.weight(.semibold)).opacity(0.85)
                Text(review.profile.label).font(.caption.weight(.bold))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(.white.opacity(0.2), in: Capsule())
            }
            Button { withAnimation(.snappy) { expanded.toggle() } } label: {
                (Text(expanded ? review.caption : s.first) + Text(expanded ? "  less" : "  more").fontWeight(.bold).foregroundColor(.white.opacity(0.75)))
                    .font(.subheadline).multilineTextAlignment(.leading).lineLimit(expanded ? nil : 2)
            }
            .buttonStyle(.plain)
            Label {
                Text("Least favorite: ").fontWeight(.bold) + Text(review.leastLine)
            } icon: {
                Image(systemName: "hand.thumbsdown.fill").foregroundStyle(Theme.star)
            }
            .font(.footnote).lineLimit(expanded ? nil : 1)
            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Know before you go", systemImage: "lightbulb.fill").font(.caption.weight(.bold)).foregroundStyle(Theme.star)
                    Text(review.tip).font(.subheadline)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showsPlace { placeCard(p, v) }
        }
        .shadow(color: .black.opacity(0.3), radius: 6, y: 1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func placeCard(_ p: Place, _ v: Verdict) -> some View {
        Button { app.open(p.id) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    HStack(spacing: 5) {
                        Text("\(p.kind.label) · \(p.cityShort)")
                        Image(systemName: "star.fill").foregroundStyle(Theme.star).font(.system(size: 10))
                        Text("\(v.scoreText) (\(v.count))").fontWeight(.semibold)
                    }
                    .font(.caption).opacity(0.9).lineLimit(1)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(p.priceShort).font(.headline)
                    if p.cost > 0 { Text(p.unit).font(.caption2).opacity(0.85) }
                }
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).opacity(0.7)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityLabel("\(p.name), \(p.kind.label) in \(p.cityShort), rated \(v.scoreText), \(p.price)")
        .accessibilityHint("Opens place page")
        .padding(.top, 2)
    }

    private func rail(_ p: Place, _ v: Verdict, _ saved: Bool) -> some View {
        VStack(spacing: 16) {
            Avatar(review: review, size: 46)
                .padding(.bottom, 4)
            railButton(icon: saved ? "bookmark.fill" : "bookmark", text: saved ? "Saved" : "Save", tint: saved ? app.accent.color : .white,
                       label: saved ? "Remove from Saved" : "Save") { app.toggleSave(p.id) }
                .sensoryFeedback(.impact(weight: .light), trigger: saved)
            railButton(icon: "paperplane.fill", text: "Share", tint: .white, label: "Share to group chat") { app.sharing = p.id }
            Button { if showsPlace { app.open(p.id) } } label: {
                ClipView(scene: p.scene, url: p.clipURL)
                    .frame(width: 40, height: 40).clipShape(Circle())
                    .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 2))
                    .rotationEffect(.degrees(active ? 360 : 0))
                    .animation(active ? .linear(duration: 8).repeatForever(autoreverses: false) : .default, value: active)
            }
            .accessibilityLabel("Open \(p.name)")
        }
    }

    private func railButton(icon: String, text: String, tint: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: 48, height: 48)
                    .glassEffect(.regular.interactive(), in: Circle())
                Text(text).font(.caption2.weight(.bold)).shadow(radius: 3)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// One-time coach mark on the feed.
struct CoachBubble: View {
    @Environment(AppState.self) private var app
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "hand.draw.fill").font(.system(size: 30)).foregroundStyle(Theme.ink)
            Text("Swipe up for the next trip").font(.headline)
            Text("Every clip is from someone who went. Double-tap to save, tap the card to see the place.")
                .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button { withAnimation(.snappy) { app.hintSeen = true } } label: { PrimaryLabel(text: "Got it") }
                .buttonStyle(.glassProminent)
        }
        .padding(20)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Theme.line))
        .shadow(color: .black.opacity(0.25), radius: 20, y: 8)
    }
}
