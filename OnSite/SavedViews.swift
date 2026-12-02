import SwiftUI

struct SavedView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        Group {
            if app.shortlist.isEmpty {
                ContentUnavailableView {
                    Label("Nothing saved yet", systemImage: "bookmark")
                } description: {
                    Text("Tap Save on any video, or double-tap it. Save two places to compare them side by side.")
                } actions: {
                    Button("Browse the feed") { app.tab = .feed }.buttonStyle(.glassProminent)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(app.picked.count == 2 ? "Ready to compare." : "Select two places to compare · \(app.picked.count) of 2")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .contentTransition(.numericText())
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
                            ForEach(app.shortlist, id: \.self) { SavedTile(placeId: $0) }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 24)
                }
                .safeAreaInset(edge: .bottom) {
                    if app.picked.count == 2 {
                        Button { app.savedPath.append(.compare(app.picked[0], app.picked[1])) } label: {
                            Label("Compare side by side", systemImage: "rectangle.split.2x1.fill").font(.headline)
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .buttonStyle(.glassProminent)
                        .padding(.horizontal, 16).padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.snappy, value: app.picked)
            }
        }
        .background(Theme.bg)
        .navigationTitle("Saved")
    }
}

private struct SavedTile: View {
    let placeId: String
    @Environment(AppState.self) private var app
    var body: some View {
        let p = SampleData.place(placeId)
        let v = app.verdict(placeId)
        let on = app.picked.contains(placeId)
        VStack(alignment: .leading, spacing: 8) {
            Button { app.open(placeId) } label: {
                ClipView(scene: p.scene, url: p.clipURL)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(on ? app.accent.color : .clear, lineWidth: 3))
                    .overlay(alignment: .bottomLeading) { ScorePill(score: v.scoreText).padding(10) }
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) {
                Button { withAnimation(.snappy) { app.togglePick(placeId) } } label: {
                    Image(systemName: on ? "checkmark" : "plus").font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white).frame(width: 34, height: 34)
                        .glassEffect(on ? .regular.tint(app.accent.color).interactive() : .regular.interactive(), in: Circle())
                }
                .padding(8)
                .accessibilityLabel("\(on ? "Unselect" : "Select") \(p.name) for compare")
                .sensoryFeedback(.selection, trigger: on)
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(p.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    Text("\(p.cityShort) · \(p.price)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                Menu {
                    Button("Open", systemImage: "arrow.up.right") { app.open(placeId) }
                    Button("Share", systemImage: "square.and.arrow.up") { app.sharing = placeId }
                    Button("Remove", systemImage: "trash", role: .destructive) { withAnimation { app.toggleSave(placeId) } }
                } label: {
                    Image(systemName: "ellipsis").font(.subheadline.weight(.bold)).foregroundStyle(.secondary).frame(width: 28, height: 28)
                }
                .accessibilityLabel("More for \(p.name)")
            }
            .padding(.horizontal, 2)
        }
        .contextMenu {
            Button("Remove from Saved", systemImage: "trash", role: .destructive) { withAnimation { app.toggleSave(placeId) } }
        }
    }
}

struct CompareView: View {
    let a: String, b: String
    @Environment(AppState.self) private var app

    var body: some View {
        let va = app.verdict(a), vb = app.verdict(b)
        let leader: String? = (va.score ?? 0) == (vb.score ?? 0) ? nil : ((va.score ?? 0) > (vb.score ?? 0) ? a : b)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Label("Scores from \(app.profile.plural). Change it on the Home feed.", systemImage: app.profile.icon)
                    .font(.footnote).foregroundStyle(.secondary)
                HStack(alignment: .top, spacing: 12) {
                    column(a, va, leader == a)
                    column(b, vb, leader == b)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Compare")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func column(_ id: String, _ v: Verdict, _ leads: Bool) -> some View {
        let p = SampleData.place(id)
        let latest = v.list.first
        return VStack(alignment: .leading, spacing: 0) {
            ClipView(scene: p.scene, url: latest?.clipURL ?? p.clipURL, live: true)
                .frame(height: 200)
                .overlay(alignment: .topLeading) {
                    if leads {
                        Label("Top pick", systemImage: "crown.fill").font(.caption.weight(.bold)).foregroundStyle(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .glassEffect(.regular.tint(app.accent.color), in: Capsule()).padding(8)
                    }
                }
            VStack(alignment: .leading, spacing: 12) {
                Text(p.name).font(.headline).lineLimit(2, reservesSpace: true)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(v.scoreText).font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(leads ? app.accent.color : .primary)
                    Text("/ 5").font(.subheadline).foregroundStyle(.secondary)
                }
                stat("person.2.fill", v.fallback ? "Everyone" : app.profile.label, Fmt.plural(v.count, "video"))
                stat("calendar", "Most recent", latest.map { Fmt.month($0.filmed) } ?? "–")
                stat("tag.fill", "Price", p.price)
                VStack(alignment: .leading, spacing: 3) {
                    Label("Know before you go", systemImage: "lightbulb.fill").font(.caption.weight(.bold)).foregroundStyle(.primary, Theme.star)
                    Text(latest?.tip ?? "–").font(.footnote)
                }
                Spacer(minLength: 0)
                Button { app.savedPath.append(.chosen(id)) } label: {
                    Text("Choose").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.glassProminent)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .surface()
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(leads ? app.accent.color : .clear, lineWidth: 2))
    }

    private func stat(_ icon: String, _ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(k, systemImage: icon).font(.caption).foregroundStyle(.secondary)
            Text(v).font(.subheadline.weight(.semibold))
        }
    }
}

struct ChosenView: View {
    let placeId: String
    @Environment(AppState.self) private var app
    @State private var appeared = false
    private let words = ["", "Not sure", "Leaning", "Fairly sure", "Confident", "Very sure"]

    var body: some View {
        let p = SampleData.place(placeId)
        let c = app.confidence[placeId]
        ScrollView {
            VStack(spacing: 20) {
                ZStack(alignment: .bottomLeading) {
                    ClipView(scene: p.scene, url: p.clipURL, live: true).frame(height: 280)
                    LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 4) {
                        Label("You chose", systemImage: "checkmark.seal.fill").font(.subheadline.weight(.bold)).foregroundStyle(.white, Theme.verified)
                            .symbolEffect(.bounce, value: appeared)
                        Text(p.name).font(.title.weight(.heavy))
                        Text(p.city).font(.subheadline.weight(.medium)).opacity(0.85)
                    }
                    .foregroundStyle(.white).padding(18)
                }
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("How sure are you?").font(.headline)
                        Spacer()
                        if let c { Text(words[c]).font(.subheadline.weight(.semibold)).foregroundStyle(app.accent.color) }
                    }
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { n in
                            let on = c == n
                            Button { withAnimation(.snappy) { app.confidence[placeId] = n } } label: {
                                Text("\(n)").font(.title3.weight(.bold)).frame(maxWidth: .infinity, minHeight: 50)
                                    .foregroundStyle(on ? .white : .primary)
                                    .background(on ? app.accent.color : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Confidence \(n) of 5, \(words[n])")
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .sensoryFeedback(.selection, trigger: c)
                    HStack { Text("Not sure"); Spacer(); Text("Very sure") }.font(.caption).foregroundStyle(.secondary)
                    if let c {
                        Label("Test mode: recorded for this session. Decided in OnSite, confidence \(c) of 5.", systemImage: "flask.fill")
                            .font(.footnote).foregroundStyle(.secondary)
                            .transition(.opacity)
                    }
                }
                .padding(16).surface()

                VStack(spacing: 10) {
                    Button { app.sharing = placeId } label: {
                        Label("Send to your group chat", systemImage: "paperplane.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    Button { app.goHome() } label: {
                        Text("Back to the feed").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Decided")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { appeared = true }
    }
}
