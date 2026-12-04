import SwiftUI

struct SavedView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        Group {
            if app.shortlist.isEmpty {
                ContentUnavailableView {
                    Label("Nothing saved yet", systemImage: "bookmark")
                } description: {
                    Text("Tap Save on any video, or double-tap it. Save two of the same kind to compare them.")
                } actions: {
                    Button("Browse Discover") { app.tab = .feed }.buttonStyle(.glassProminent)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(app.picked.count == 2 ? "Ready to compare." : "Tap + on two of the same kind to compare · \(app.picked.count) of 2")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .contentTransition(.numericText())
                        ForEach(Kind.allCases) { k in
                            let ids = app.shortlist.filter { SampleData.place($0).kind == k }
                            if !ids.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(k.plural).font(.title3.weight(.bold))
                                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
                                        ForEach(ids, id: \.self) { SavedTile(placeId: $0) }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 24)
                }
                .safeAreaInset(edge: .bottom) {
                    if app.picked.count == 2 {
                        Button { app.savedPath.append(.compare(app.picked[0], app.picked[1])) } label: {
                            PrimaryLabel(text: "Compare side by side", icon: "rectangle.split.2x1.fill")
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
                    .frame(height: 210)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(on ? Theme.ink : .clear, lineWidth: 3))
                    .overlay(alignment: .bottomLeading) { ScorePill(score: v.scoreText).padding(10) }
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) {
                Button { withAnimation(.snappy) { app.togglePick(placeId) } } label: {
                    Image(systemName: on ? "checkmark" : "plus").font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white).frame(width: 36, height: 36)
                        .glassEffect(on ? .regular.tint(Theme.ink).interactive() : .regular.interactive(), in: Circle())
                }
                .padding(6)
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
                    Button("Book", systemImage: "calendar.badge.plus") { app.push(.book(placeId)) }
                    Button("Share", systemImage: "square.and.arrow.up") { app.sharing = placeId }
                    Button("Remove", systemImage: "trash", role: .destructive) { withAnimation { app.toggleSave(placeId) } }
                } label: {
                    Image(systemName: "ellipsis").font(.subheadline.weight(.bold)).foregroundStyle(.secondary).frame(width: 44, height: 44)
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
        let sa = va.score ?? 0, sb = vb.score ?? 0
        let pa = SampleData.place(a), pb = SampleData.place(b)
        let leader: String? = sa == sb ? (pa.cost == pb.cost ? nil : (pa.cost < pb.cost ? a : b)) : (sa > sb ? a : b)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let leader {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "crown.fill").foregroundStyle(Theme.warm)
                        Text(why(leader, leader == a ? b : a)).font(.subheadline.weight(.semibold))
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).surface(16)
                }
                HStack(alignment: .top, spacing: 12) {
                    column(a, va, leader == a)
                    column(b, vb, leader == b)
                }
                Label("Scores for a \(app.profile.trip.lowercased()).", systemImage: app.profile.icon)
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Compare")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// One line on why the top pick wins.
    private func why(_ win: String, _ lose: String) -> String {
        let w = SampleData.place(win), l = SampleData.place(lose)
        let vw = app.verdict(win), vl = app.verdict(lose)
        let who = app.whoShort(vw)
        var line = vw.scoreText == vl.scoreText
            ? "\(w.name) ties on score with \(who)"
            : "\(w.name) is rated higher by \(who) (\(vw.scoreText) vs \(vl.scoreText))"
        let diff = l.cost - w.cost
        if diff > 0 { line += ", and it's \(Fmt.money(diff)) less \(w.unit)." }
        else if diff < 0 { line += ", for \(Fmt.money(-diff)) more \(w.unit)." }
        else { line += "." }
        return line
    }

    private func column(_ id: String, _ v: Verdict, _ leads: Bool) -> some View {
        let p = SampleData.place(id)
        let latest = v.list.first
        return VStack(alignment: .leading, spacing: 0) {
            ClipView(scene: p.scene, url: latest?.clipURL ?? p.clipURL, live: true)
                .frame(height: 190)
                .overlay(alignment: .topLeading) {
                    if leads {
                        Label("Top pick", systemImage: "crown.fill").font(.caption.weight(.bold)).foregroundStyle(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .glassEffect(.regular.tint(Theme.warm), in: Capsule()).padding(8)
                    }
                }
            VStack(alignment: .leading, spacing: 12) {
                Text(p.name).font(.headline).lineLimit(2, reservesSpace: true)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(v.scoreText).font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(leads ? Theme.ink : .primary)
                    Text("/ 5").font(.subheadline).foregroundStyle(.secondary)
                }
                stat("person.2.fill", v.fallback ? "All travelers" : app.profile.plural.capitalized, Fmt.plural(v.count, "video"))
                stat("tag.fill", "You pay", p.price)
                stat("hand.thumbsup.fill", "Best thing", SampleData.best[id] ?? "-")
                stat("hand.thumbsdown.fill", "Least favorite", SampleData.headsUp[id] ?? "-")
                Spacer(minLength: 0)
                let book = Button { app.savedPath.append(.book(id)) } label: {
                    Text("Book").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                if leads { book.buttonStyle(.glassProminent) } else { book.buttonStyle(.glass) }
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(leads ? Theme.ink : Theme.line, lineWidth: leads ? 2 : 1))
    }

    private func stat(_ icon: String, _ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(k, systemImage: icon).font(.caption).foregroundStyle(.secondary)
            Text(v).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
        }
    }
}

