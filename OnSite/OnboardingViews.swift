import SwiftUI

// MARK: - Welcome

struct WelcomeView: View {
    @Environment(AppState.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    private let reel = ["foodwalk", "sensoji", "fuji", "tsuki"]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black
                let p = SampleData.place(reel[index])
                ClipView(scene: p.scene, url: p.clips.last ?? p.clipURL, live: true)
                    .id(index)
                    .transition(.opacity)
                LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.2), .black.opacity(0.85)],
                               startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("OnSite").font(.system(size: 22, weight: .heavy, design: .rounded))
                        Spacer()
                        SampleTag()
                    }
                    .padding(.top, geo.safeAreaInsets.top + 12)
                    Spacer()
                    Text("Trust at first site.")
                        .font(.system(size: 44, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.7)
                    Text("Filmed by people who've actually been there.")
                        .font(.title3.weight(.medium)).opacity(0.9).padding(.top, 8)
                    VStack(spacing: 12) {
                        Button { withAnimation(.smooth(duration: 0.4)) { app.phase = .setup } } label: {
                            PrimaryLabel(text: "Get started")
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Theme.warm)
                        Button("Just explore") { app.justExplore() }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .padding(.top, 28)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.bottom, geo.safeAreaInsets.bottom + 8)
            }
            .ignoresSafeArea()
        }
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(4))
                withAnimation(.easeInOut(duration: 1)) { index = (index + 1) % reel.count }
            }
        }
    }
}

// MARK: - Setup (3 steps)

struct SetupView: View {
    @Environment(AppState.self) private var app
    @State private var step = 0
    @State private var cityQuery = ""

    var body: some View {
        @Bindable var app = app
        VStack(spacing: 0) {
            header
            ScrollView {
                Group {
                    switch step {
                    case 0: interests
                    case 1: places
                    default: budget
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
                .id(step)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
            .scrollDismissesKeyboard(.immediately)
            BottomBar {
                Button(action: next) {
                    PrimaryLabel(text: nextTitle)
                }
                .buttonStyle(.glassProminent)
                .disabled(step == 0 && app.prefs.vibes.count < 3)
            }
        }
        .background(Theme.bg)
        .sensoryFeedback(.selection, trigger: app.prefs.vibes)
    }

    private var nextTitle: String {
        switch step {
        case 0: app.prefs.vibes.count < 3 ? "Pick \(3 - app.prefs.vibes.count) more" : "Next"
        case 1: app.prefs.places.isEmpty ? "Skip for now" : "Next"
        default: "Build my feed"
        }
    }

    private func next() {
        if step < 2 { withAnimation(.snappy) { step += 1 } } else { app.finishSetup() }
    }

    private var header: some View {
        VStack(spacing: 14) {
            HStack {
                Button {
                    if step == 0 { withAnimation { app.phase = .intro } } else { withAnimation(.snappy) { step -= 1 } }
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Back")
                Spacer()
                Text("Step \(step + 1) of 3").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    Capsule().fill(i <= step ? Theme.ink : Theme.line).frame(height: 4)
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
    }

    private func title(_ t: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(t).font(.system(size: 30, weight: .heavy))
            Text(sub).font(.body).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8).padding(.bottom, 18)
    }

    // Step 1
    private var interests: some View {
        VStack(spacing: 0) {
            title("What are you into?", "Pick at least 3. We'll build your feed around them.")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(Vibe.allCases) { v in
                    let on = app.prefs.vibes.contains(v)
                    let p = SampleData.place(v.photo)
                    Button {
                        withAnimation(.snappy) {
                            if let i = app.prefs.vibes.firstIndex(of: v) { app.prefs.vibes.remove(at: i) } else { app.prefs.vibes.append(v) }
                        }
                    } label: {
                        ClipView(scene: p.scene, url: p.clips.last ?? p.clipURL)
                            .frame(height: 120)
                            .overlay { LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom) }
                            .overlay(alignment: .bottomLeading) {
                                Text(v.label).font(.headline).foregroundStyle(.white).padding(12)
                            }
                            .overlay(alignment: .topTrailing) {
                                Image(systemName: on ? "checkmark" : "plus").font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(.white).frame(width: 30, height: 30)
                                    .glassEffect(on ? .regular.tint(Theme.ink) : .regular, in: Circle())
                                    .padding(8)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(on ? Theme.ink : .clear, lineWidth: 3))
                            .scaleEffect(on ? 0.97 : 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(v.label)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }

    // Step 2
    private var places: some View {
        VStack(spacing: 0) {
            title("Anywhere in mind?", "Pick places on your list, or skip and we'll surprise you.")
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search cities", text: $cityQuery)
                    .submitLabel(.done)
                    .onSubmit(pickTyped)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 14).frame(height: 48).surface(14)
            .padding(.bottom, 20)
            let shown = SampleData.cities.filter { cityQuery.isEmpty || $0.localizedCaseInsensitiveContains(cityQuery) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 18) {
                ForEach(shown, id: \.self) { c in
                    let on = app.prefs.places.contains(c)
                    let p = SampleData.cover(c)
                    Button { toggleCity(c) } label: {
                        VStack(spacing: 8) {
                            ClipView(scene: p.scene, url: p.clipURL)
                                .frame(width: 92, height: 92).clipShape(Circle())
                                .overlay(Circle().stroke(on ? Theme.ink : Theme.line, lineWidth: on ? 3 : 1))
                                .overlay(alignment: .bottomTrailing) {
                                    if on {
                                        Image(systemName: "checkmark.circle.fill").font(.title2)
                                            .foregroundStyle(.white, Theme.ink).background(Circle().fill(.white))
                                    }
                                }
                            Text(c).font(.subheadline.weight(on ? .bold : .semibold))
                            Text(p.country).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: app.prefs.places)
        }
    }

    private func toggleCity(_ c: String) {
        withAnimation(.snappy) {
            if let i = app.prefs.places.firstIndex(of: c) { app.prefs.places.remove(at: i) } else { app.prefs.places.append(c) }
        }
    }

    private func pickTyped() {
        let q = cityQuery.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, let c = SampleData.cities.first(where: { $0.lowercased().hasPrefix(q.lowercased()) }) else { return }
        if !app.prefs.places.contains(c) { toggleCity(c) }
        cityQuery = ""
    }

    // Step 3
    private var budget: some View {
        @Bindable var app = app
        let presets: [(String, Double, Double)] = [("Budget", 30, 120), ("Mid-range", 100, 250), ("Luxury", 250, 400)]
        return VStack(alignment: .leading, spacing: 0) {
            title("Budget and who's coming", "We'll show what fits, and score places by people like you.")
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Price per night").font(.headline)
                    Spacer()
                    Text(rangeText).font(.headline.monospacedDigit()).foregroundStyle(Theme.ink)
                        .contentTransition(.numericText())
                }
                HStack(spacing: 8) {
                    ForEach(presets, id: \.0) { pr in
                        let on = app.prefs.minPrice == pr.1 && app.prefs.maxPrice == pr.2
                        Button {
                            withAnimation(.snappy) { app.prefs.minPrice = pr.1; app.prefs.maxPrice = pr.2 }
                        } label: {
                            Text(pr.0).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 40).chip(on)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                RangeSlider(low: $app.prefs.minPrice, high: $app.prefs.maxPrice, bounds: Prefs.pMin...Prefs.pMax, step: 10)
                    .frame(height: 44)
                HStack { Text("$30"); Spacer(); Text("$400+") }.font(.caption).foregroundStyle(.secondary)
            }
            .padding(16).surface()

            VStack(alignment: .leading, spacing: 14) {
                Text("Who's coming?").font(.headline)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach([Profile.solo, .couple, .friends, .family]) { g in
                        let on = app.prefs.group == g
                        Button { withAnimation(.snappy) { app.prefs.group = g } } label: {
                            Label(g.label, systemImage: g.icon).font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 48).chip(on)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                if app.prefs.group == .friends {
                    Text("What kind of friends?").font(.subheadline.weight(.bold)).padding(.top, 4)
                    FlowChips(items: SampleData.friendKinds, selected: app.prefs.friendKind) { k in
                        withAnimation(.snappy) { app.prefs.friendKind = k }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(16).surface()
            .padding(.top, 14)
            .sensoryFeedback(.selection, trigger: app.prefs.group)
        }
    }

    private var rangeText: String {
        let hi = app.prefs.maxPrice >= Prefs.pMax ? "$400+" : "$\(Int(app.prefs.maxPrice))"
        return "$\(Int(app.prefs.minPrice)) to \(hi)"
    }
}

/// Wrapping row of selectable chips.
struct FlowChips: View {
    let items: [String]
    let selected: String?
    let onTap: (String) -> Void
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(items, id: \.self) { k in
                let on = selected == k
                Button { onTap(k) } label: {
                    Text(k).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 40).chip(on)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// Two-handle slider.
struct RangeSlider: View {
    @Binding var low: Double
    @Binding var high: Double
    let bounds: ClosedRange<Double>
    let step: Double
    private let knob: CGFloat = 28

    var body: some View {
        GeometryReader { g in
            let w = max(1, g.size.width - knob)
            let span = bounds.upperBound - bounds.lowerBound
            let x = { (v: Double) in CGFloat((v - bounds.lowerBound) / span) * w }
            let value = { (px: CGFloat) -> Double in
                let raw = bounds.lowerBound + Double(min(max(0, px - knob / 2), w) / w) * span
                return (raw / step).rounded() * step
            }
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line).frame(height: 6).padding(.horizontal, knob / 2)
                Capsule().fill(Theme.ink).frame(width: max(0, x(high) - x(low)), height: 6).offset(x: x(low) + knob / 2)
                handle.offset(x: x(low))
                    .gesture(DragGesture(coordinateSpace: .named("range")).onChanged { v in
                        low = min(value(v.location.x), high - step)
                    })
                    .accessibilityElement()
                    .accessibilityLabel("Minimum price").accessibilityValue("$\(Int(low))")
                    .accessibilityAdjustableAction { d in low = d == .increment ? min(low + step, high - step) : max(bounds.lowerBound, low - step) }
                handle.offset(x: x(high))
                    .gesture(DragGesture(coordinateSpace: .named("range")).onChanged { v in
                        high = max(value(v.location.x), low + step)
                    })
                    .accessibilityElement()
                    .accessibilityLabel("Maximum price").accessibilityValue(high >= bounds.upperBound ? "$400 plus" : "$\(Int(high))")
                    .accessibilityAdjustableAction { d in high = d == .increment ? min(bounds.upperBound, high + step) : max(low + step, high - step) }
            }
            .frame(height: g.size.height)
            .coordinateSpace(.named("range"))
        }
        .sensoryFeedback(.selection, trigger: low)
        .sensoryFeedback(.selection, trigger: high)
    }

    private var handle: some View {
        Circle().fill(.white).frame(width: knob, height: knob)
            .overlay(Circle().stroke(Theme.ink, lineWidth: 2))
            .shadow(color: .black.opacity(0.15), radius: 3, y: 1)
            .contentShape(Circle().inset(by: -10))
    }
}

// MARK: - Building

struct BuildingView: View {
    @Environment(AppState.self) private var app
    @State private var shown = 0

    var body: some View {
        let lines = echoes
        VStack(alignment: .leading, spacing: 22) {
            Spacer()
            Text("Building your feed").font(.system(size: 30, weight: .heavy))
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(lines.enumerated()), id: \.offset) { i, l in
                    HStack(spacing: 12) {
                        Image(systemName: i < shown ? "checkmark.circle.fill" : "circle.dotted")
                            .font(.title3).foregroundStyle(i < shown ? Theme.ink : Color.secondary)
                            .contentTransition(.symbolEffect(.replace))
                        Text(l).font(.headline).opacity(i < shown ? 1 : 0.4)
                    }
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading).surface()
            Spacer()
            Text("Clips in this prototype are sample stock footage.").font(.footnote).foregroundStyle(.secondary)
        }
        .padding(24)
        .background(Theme.bg)
        .task {
            for i in 1...lines.count {
                try? await Task.sleep(for: .seconds(0.55))
                withAnimation(.snappy) { shown = i }
            }
            try? await Task.sleep(for: .seconds(0.7))
            app.tab = .feed
            withAnimation(.smooth(duration: 0.5)) { app.phase = .main }
        }
    }

    private var echoes: [String] {
        let p = app.prefs
        var out: [String] = []
        if !p.vibes.isEmpty { out.append(p.vibes.map(\.label).joined(separator: ", ")) }
        out.append(p.places.isEmpty ? "Anywhere" : p.places.joined(separator: ", "))
        let hi = p.maxPrice >= Prefs.pMax ? "$400+" : "$\(Int(p.maxPrice))"
        out.append("Up to \(hi) a night")
        if let g = p.group { out.append(g.trip + (p.friendKind.map { " · \($0)" } ?? "")) }
        return out
    }
}
