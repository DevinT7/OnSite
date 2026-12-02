import SwiftUI

struct FeedView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            ZStack(alignment: .top) {
                Color.black
                if app.feed.isEmpty {
                    ContentUnavailableView("No videos yet", systemImage: "video.slash",
                                           description: Text("No \(app.profile.plural) have posted yet. Try Everyone."))
                        .foregroundStyle(.white)
                } else {
                    ReelPager(reviews: app.feed, position: $app.feedPosition, insets: insets)
                }
                topBar.padding(.top, insets.top)
            }
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(app.tab == .feed && app.feedPath.isEmpty ? .dark : nil)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            ScrollView(.horizontal) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(Profile.allCases) { p in
                            let on = app.profile == p
                            Button {
                                withAnimation(.snappy) { app.setProfile(p) }
                            } label: {
                                Label(p.label, systemImage: p.icon)
                                    .labelStyle(.titleAndIcon)
                                    .font(.footnote.weight(on ? .bold : .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(on ? .regular.tint(app.accent.color).interactive() : .regular.interactive(), in: Capsule())
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.leading, 16).padding(.trailing, 64).padding(.vertical, 4)
                }
            }
            .scrollIndicators(.hidden)
            .sensoryFeedback(.selection, trigger: app.profile)
        }
        .overlay(alignment: .trailing) {
            Menu {
                Section("Accent") {
                    Picker("Accent", selection: Bindable(app).accent) {
                        ForEach(AccentChoice.allCases) { Text($0.label).tag($0) }
                    }
                }
                Button("Reset demo", systemImage: "arrow.counterclockwise", role: .destructive) { app.reset() }
            } label: {
                Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .padding(.trailing, 12)
            .background(alignment: .trailing) {
                LinearGradient(colors: [.clear, .black.opacity(0.35)], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 90).allowsHitTesting(false)
            }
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
            if showsPlace {
                Button { app.open(p.id) } label: {
                    HStack(spacing: 6) {
                        Image(systemName: p.typeIcon).font(.system(size: 12, weight: .bold))
                        Text(p.name).font(.subheadline.weight(.bold)).lineLimit(1)
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).opacity(0.7)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Capsule())
                .accessibilityHint("Opens place page")
            }
            HStack(spacing: 6) {
                Text(review.handle).font(.headline)
                VerifiedBadge(size: 15)
                Text(review.profile.label).font(.caption.weight(.bold))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(.white.opacity(0.2), in: Capsule())
            }
            HStack(spacing: 6) {
                StarRow(rating: review.rating, size: 11)
                Text("· \(v.scoreText) avg from \(app.whoShort(v)) · \(p.price)")
                    .font(.footnote.weight(.medium)).opacity(0.9).lineLimit(1)
            }
            Button { withAnimation(.snappy) { expanded.toggle() } } label: {
                (Text(expanded ? review.caption : s.first) + Text(expanded ? "  less" : "  more").fontWeight(.bold).foregroundColor(.white.opacity(0.75)))
                    .font(.subheadline).multilineTextAlignment(.leading).lineLimit(expanded ? nil : 2)
            }
            .buttonStyle(.plain)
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
            Label("Filmed on site · \(review.dist) m away · \(Fmt.month(review.filmed))", systemImage: "location.fill")
                .font(.caption.weight(.medium)).opacity(0.8)
        }
        .shadow(color: .black.opacity(0.3), radius: 6, y: 1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rail(_ p: Place, _ v: Verdict, _ saved: Bool) -> some View {
        VStack(spacing: 16) {
            Avatar(review: review, size: 46)
                .padding(.bottom, 4)
            railButton(icon: "star.fill", text: v.scoreText, tint: Theme.star, label: "Rated \(v.scoreText) by \(app.whoShort(v))") { if showsPlace { app.open(p.id) } }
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
