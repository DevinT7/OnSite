import SwiftUI

// MARK: - Shared booking pieces

private struct DatesGuestsCard: View {
    @Environment(AppState.self) private var app
    var body: some View {
        @Bindable var app = app
        VStack(alignment: .leading, spacing: 14) {
            Text("When").font(.subheadline.weight(.bold))
            HStack(spacing: 8) {
                ForEach(SampleData.dates, id: \.self) { d in
                    let on = app.dates == d
                    Button { withAnimation(.snappy) { app.dates = d } } label: {
                        Text(d.label).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44).chip(on)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            Divider().overlay(Theme.line)
            Stepper(value: $app.guests, in: 1...8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Guests").font(.subheadline.weight(.bold))
                    Text(Fmt.count(app.guests, "guest", "guests")).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16).surface()
        .sensoryFeedback(.selection, trigger: app.dates)
    }
}

private struct PriceCard: View {
    let lines: [BookingLine]
    let guests: Int
    var body: some View {
        let total = lines.map(\.amount).reduce(0, +)
        VStack(alignment: .leading, spacing: 12) {
            ForEach(lines) { l in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(SampleData.place(l.placeId).name).font(.subheadline.weight(.semibold))
                        Text(l.qty).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(Fmt.money(l.amount)).font(.subheadline.monospacedDigit())
                }
            }
            Divider().overlay(Theme.line)
            HStack(alignment: .firstTextBaseline) {
                Text("Total").font(.headline)
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(Fmt.money(total)).font(.title2.weight(.heavy)).monospacedDigit()
                    if guests > 1 {
                        Text("\(Fmt.money(Int((Double(total) / Double(guests)).rounded()))) per person").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Label(Pricing.split(total: total, guests: guests), systemImage: "person.2.wave.2.fill")
                .font(.footnote).foregroundStyle(Theme.ink)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.ink.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(16).surface()
    }
}

private struct PayInfo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "creditcard.fill").foregroundStyle(Theme.ink).frame(width: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Payment").font(.subheadline.weight(.bold))
                    Text("Demo only, no charge").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 12) {
                Image(systemName: "arrow.uturn.backward.circle.fill").foregroundStyle(Theme.verified).frame(width: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Free cancellation until Mar 1").font(.subheadline.weight(.bold))
                    Text("After that, the first night or activity is non-refundable.").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).surface()
    }
}

// MARK: - Book one place

struct BookView: View {
    let placeId: String
    @Environment(AppState.self) private var app

    var body: some View {
        let p = SampleData.place(placeId)
        let line = BookingLine(placeId: placeId, qty: Pricing.qty(p, guests: app.guests), amount: Pricing.total(p, guests: app.guests))
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    ClipView(scene: p.scene, url: p.clipURL).frame(width: 70, height: 86)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(p.name).font(.headline)
                        Text("\(p.kind.label) · \(p.city)").font(.subheadline).foregroundStyle(.secondary)
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill").font(.caption).foregroundStyle(Theme.star)
                            Text("\(app.verdict(placeId).scoreText) · \(app.fromLine(app.verdict(placeId)))").font(.caption)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(14).surface()
                DatesGuestsCard()
                PriceCard(lines: [line], guests: app.guests)
                PayInfo()
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Confirm and book")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                Button { app.book(placeId) } label: { PrimaryLabel(text: "Confirm booking · \(Fmt.money(line.amount))") }
                    .buttonStyle(.glassProminent)
            }
        }
    }
}

// MARK: - Booking pass

struct BookedView: View {
    let bookingId: String
    @Environment(AppState.self) private var app
    @State private var appeared = false
    private let words = ["", "Not sure", "Leaning yes", "Fairly sure", "Confident", "Very sure"]

    var body: some View {
        if let b = app.bookings.first(where: { $0.id == bookingId }) {
            ScrollView {
                VStack(spacing: 18) {
                    pass(b)
                    confidence(b)
                    VStack(spacing: 10) {
                        Button { app.sharing = b.lines[0].placeId } label: { PrimaryLabel(text: "Send to group chat", icon: "paperplane.fill") }
                            .buttonStyle(.glassProminent)
                        Button { app.finishBooking() } label: { PrimaryLabel(text: "Done") }
                            .buttonStyle(.glass)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bg)
            .navigationTitle("You're going")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(app.tab != .trips)
            .onAppear { appeared = true }
            .sensoryFeedback(.success, trigger: appeared)
        } else {
            ContentUnavailableView("Booking not found", systemImage: "suitcase")
        }
    }

    private func pass(_ b: Booking) -> some View {
        let first = SampleData.place(b.lines[0].placeId)
        return VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                ClipView(scene: first.scene, url: first.clipURL, live: true).frame(height: 170)
                LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.title).font(.title2.weight(.heavy))
                    Text(first.city).font(.subheadline.weight(.medium)).opacity(0.9)
                }
                .foregroundStyle(.white).padding(16)
            }
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    field("Dates", b.dates.label)
                    Spacer()
                    field("Guests", "\(b.guests)")
                    Spacer()
                    field("Total", Fmt.money(b.total))
                }
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(b.lines) { l in
                        HStack(spacing: 8) {
                            Image(systemName: SampleData.place(l.placeId).typeIcon).font(.caption).foregroundStyle(Theme.ink).frame(width: 18)
                            Text(SampleData.place(l.placeId).name).font(.subheadline)
                            Spacer()
                            Text(Fmt.money(l.amount)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(16)
            Perforation()
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Demo booking code").font(.caption).foregroundStyle(.secondary)
                    Text(b.code).font(.system(.title3, design: .monospaced).weight(.bold)).tracking(2)
                }
                Spacer()
                Stamp(text: "Booked confirmed", color: Theme.verified, size: 12)
                    .scaleEffect(appeared ? 1 : 1.6).opacity(appeared ? 1 : 0)
                    .animation(.spring(duration: 0.45, bounce: 0.4).delay(0.2), value: appeared)
            }
            .padding(16)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.line))
        .shadow(color: Color(hex: 0x5A4A2A).opacity(0.12), radius: 10, y: 4)
        .accessibilityElement(children: .combine)
    }

    private func field(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(.caption).foregroundStyle(.secondary)
            Text(v).font(.headline)
        }
    }

    private func confidence(_ b: Booking) -> some View {
        let c = app.confidence[b.id]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How sure do you feel about this trip?").font(.headline)
                Spacer()
            }
            if let c { Text(words[c]).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink) }
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { n in
                    let on = c == n
                    Button { withAnimation(.snappy) { app.confidence[b.id] = n } } label: {
                        Text("\(n)").font(.title3.weight(.bold)).frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(on ? .white : .primary)
                            .background(on ? Theme.ink : Theme.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(n) of 5, \(words[n])")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: c)
            HStack { Text("Not sure"); Spacer(); Text("Very sure") }.font(.caption).foregroundStyle(.secondary)
        }
        .padding(16).surface()
    }
}

private struct Perforation: View {
    var body: some View {
        HStack(spacing: 0) {
            Circle().fill(Theme.bg).frame(width: 22, height: 22).offset(x: -11)
            Line().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])).foregroundStyle(Theme.line).frame(height: 1)
            Circle().fill(Theme.bg).frame(width: 22, height: 22).offset(x: 11)
        }
        .frame(height: 22)
    }
    private struct Line: Shape {
        func path(in r: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } }
    }
}

// MARK: - Plan a trip around a hotel

struct PlanView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        if let trip = app.trip {
            let hotel = SampleData.place(trip.hotelId)
            let suggestions = (SampleData.near[trip.hotelId] ?? []).filter { !trip.items.contains($0.0) }
            let total = app.tripLines.map(\.amount).reduce(0, +)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    gettingThere(hotel)
                    VStack(spacing: 0) {
                        dayRow(1, hotel, "Check in · \(Fmt.count(7, "night", "nights"))", removable: false)
                        ForEach(Array(trip.items.enumerated()), id: \.element) { i, id in
                            Divider().overlay(Theme.line).padding(.leading, 70)
                            dayRow(i + 2, SampleData.place(id), SampleData.place(id).area, removable: true)
                        }
                    }
                    .surface()
                    if !suggestions.isEmpty {
                        SectionTitle(title: "Suggested near your hotel", subtitle: "Tap + to add a day").padding(.top, 6)
                        ForEach(suggestions, id: \.0) { id, how in
                            NearRow(placeId: id, detail: how, trailing: AnyView(
                                Button { app.addToTrip(id) } label: {
                                    Image(systemName: "plus").font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                }
                                .glassEffect(.regular.tint(Theme.ink).interactive(), in: Circle())
                                .accessibilityLabel("Add \(SampleData.place(id).name)")
                            ))
                        }
                    }
                    DatesGuestsCard().padding(.top, 6)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bg)
            .navigationTitle("\(hotel.cityShort) trip")
            .navigationSubtitle("\(app.dates.label) · \(Fmt.count(app.guests, "guest", "guests"))")
            .safeAreaInset(edge: .bottom) {
                BottomBar {
                    Button { app.push(.bookAll) } label: { PrimaryLabel(text: "Book all · \(Fmt.money(total))") }
                        .buttonStyle(.glassProminent)
                        .contentTransition(.numericText())
                }
            }
        } else {
            ContentUnavailableView {
                Label("No trip in progress", systemImage: "map")
            } description: {
                Text("Open a hotel and tap Start a trip.")
            }
            .background(Theme.bg)
        }
    }

    private func gettingThere(_ hotel: Place) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "airplane").font(.title3).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44).background(Theme.ink.opacity(0.1), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Getting there").font(.subheadline.weight(.bold))
                Text("Fly into \(SampleData.airport[hotel.cityShort] ?? hotel.cityShort)").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Find flights") {
                app.show(ToastModel(message: "Flights are coming soon. Book them yourself for now.", icon: "airplane"))
            }
            .buttonStyle(.glass)
            .font(.subheadline.weight(.semibold))
        }
        .padding(14).surface()
    }

    private func dayRow(_ day: Int, _ p: Place, _ detail: String, removable: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text("Day").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                Text("\(day)").font(.title3.weight(.heavy)).foregroundStyle(Theme.ink)
            }
            .frame(width: 44)
            Button { app.open(p.id) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.dates.day(day - 1)).font(.caption.weight(.semibold)).foregroundStyle(Theme.warm)
                    Text(p.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    Text("\(detail) · \(Pricing.qty(p, guests: app.guests))").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if removable {
                Button { app.removeFromTrip(p.id) } label: {
                    Image(systemName: "minus.circle.fill").font(.title2).foregroundStyle(.secondary).frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove \(p.name)")
            } else {
                Image(systemName: "bed.double.fill").foregroundStyle(Theme.ink).frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

struct BookAllView: View {
    @Environment(AppState.self) private var app
    var body: some View {
        let lines = app.tripLines
        let total = lines.map(\.amount).reduce(0, +)
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "calendar").foregroundStyle(Theme.ink)
                    Text("\(app.dates.label) · \(Fmt.count(app.guests, "guest", "guests"))").font(.subheadline.weight(.semibold))
                    Spacer()
                }
                .padding(14).surface(16)
                PriceCard(lines: lines, guests: app.guests)
                PayInfo()
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Book all")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                Button { app.bookAll() } label: { PrimaryLabel(text: "Confirm all · \(Fmt.money(total))") }
                    .buttonStyle(.glassProminent)
                    .disabled(lines.isEmpty)
            }
        }
    }
}

// MARK: - Trips tab

struct TripsView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        let cities = app.bookings.reduce(into: [String]()) { if !$0.contains($1.city) { $0.append($1.city) } }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Upcoming").font(.title3.weight(.bold))
                if cities.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("No trips booked yet").font(.headline)
                        Text("Book a hotel, or plan a whole trip around one.").font(.subheadline).foregroundStyle(.secondary)
                        Button("Find a place") { app.tab = .search }.buttonStyle(.glassProminent)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading).surface()
                } else {
                    ForEach(cities, id: \.self) { c in tripCard(c, app.bookings.filter { $0.city == c }) }
                }
                Text("Past").font(.title3.weight(.bold)).padding(.top, 8)
                pastCard
                impactCard
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("Trips")
    }

    private func tripCard(_ city: String, _ list: [Booking]) -> some View {
        let lines = list.flatMap(\.lines)
        let first = SampleData.place(lines[0].placeId)
        return Button { app.push(.booked(list.last!.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                ClipView(scene: first.scene, url: first.clipURL)
                    .frame(height: 120)
                    .overlay(alignment: .topTrailing) { Stamp(text: "Booked", color: .white, size: 10).padding(12) }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(city) trip").font(.headline)
                        Spacer()
                        Text(Fmt.money(list.map(\.total).reduce(0, +))).font(.headline.monospacedDigit())
                    }
                    Text("\(list[0].dates.label) · \(Fmt.count(list[0].guests, "guest", "guests"))").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(lines) { l in
                        Label(SampleData.place(l.placeId).name, systemImage: SampleData.place(l.placeId).typeIcon)
                            .font(.subheadline)
                    }
                }
                .padding(14)
            }
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var pastCard: some View {
        let t = SampleData.pastTrip
        let p = SampleData.place(t.placeId)
        let posted = app.hasPosted(t.placeId)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ClipView(scene: p.scene, url: p.clipURL).frame(width: 64, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(p.name).font(.headline)
                    Text("\(p.city) · \(t.dates)").font(.subheadline).foregroundStyle(.secondary)
                    Text(posted ? "Posted. Thanks for helping the next traveler." : "Post by \(t.postBy) for $15 off your next OnSite booking.")
                        .font(.caption.weight(.semibold)).foregroundStyle(posted ? Theme.verified : Theme.warm)
                }
                Spacer(minLength: 0)
            }
            if !posted {
                Button { app.openPost(placeId: t.placeId) } label: { PrimaryLabel(text: "Pick a clip and post", icon: "video.badge.plus") }
                    .buttonStyle(.glassProminent)
            }
        }
        .padding(14).surface()
    }

    private var impactCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.3.sequence.fill").font(.title2).foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52).background(Theme.ink.opacity(0.1), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Your videos helped \(SampleData.helped) travelers decide").font(.headline)
                Text("Sample profile for this demo.").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16).surface()
    }
}

// MARK: - Sheets

struct AppSheetView: View {
    let sheet: AppSheet
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        switch sheet {
        case .share(let id): ShareSheet(placeId: id).presentationDetents([.medium])
        case .verify(let id): wrap("Built to verify") { verify(id) }.presentationDetents([.medium, .large])
        case .tripType: wrap("Trip type") { tripType }.presentationDetents([.medium, .large])
        case .dates: wrap("When") { datesList }.presentationDetents([.medium])
        case .guests: wrap("Guests") { guests }.presentationDetents([.height(260)])
        case .destination: wrap("Where") { destination }.presentationDetents([.medium, .large])
        case .sort: wrap("Sort") { sortList }.presentationDetents([.medium])
        }
    }

    private func wrap<C: View>(_ title: String, @ViewBuilder _ c: () -> C) -> some View {
        NavigationStack {
            ScrollView { c().padding(16) }
                .background(Theme.bg)
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done", systemImage: "checkmark") { dismiss() } } }
        }
    }

    private func option(_ title: String, _ sub: String?, icon: String?, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let icon { Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(on ? Theme.ink : .secondary).frame(width: 26) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.headline)
                    if let sub { Text(sub).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                if on { Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(Theme.ink) }
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Theme.ink : Theme.line, lineWidth: on ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var tripType: some View {
        VStack(spacing: 10) {
            Text("Scores come from people on the same kind of trip. When nobody like you has posted yet, you see everyone.")
                .font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Profile.allCases) { p in
                option(p.trip, p == .all ? "Scores from all travelers" : "Scores from \(p.plural)", icon: p.icon, on: app.profile == p) {
                    withAnimation(.snappy) { app.setProfile(p) }
                    dismiss()
                }
            }
            .sensoryFeedback(.selection, trigger: app.profile)
            Button { app.editPrefs() } label: { PrimaryLabel(text: "Edit your feed preferences", icon: "slider.horizontal.3") }
                .buttonStyle(.glass).padding(.top, 6)
        }
    }

    private var datesList: some View {
        VStack(spacing: 10) {
            ForEach(SampleData.dates, id: \.self) { d in
                option(d.label + ", 2027", "7 nights", icon: "calendar", on: app.dates == d) { app.dates = d; dismiss() }
            }
        }
    }

    private var guests: some View {
        @Bindable var app = app
        return Stepper(value: $app.guests, in: 1...8) {
            Text(Fmt.count(app.guests, "guest", "guests")).font(.title3.weight(.bold))
        }
        .padding(16).surface()
    }

    private var destination: some View {
        VStack(spacing: 10) {
            option("Anywhere", nil, icon: "globe.americas.fill", on: app.dest == nil) { app.dest = nil; dismiss() }
            ForEach(SampleData.cities, id: \.self) { c in
                option(c, "\(SampleData.cover(c).country) · \(Fmt.plural(SampleData.places(in: c).count, "place"))", icon: "mappin.and.ellipse", on: app.dest == c) {
                    app.dest = c; dismiss()
                }
            }
        }
    }

    private var sortList: some View {
        VStack(spacing: 10) {
            ForEach(SortOrder.allCases) { s in
                option(s.rawValue, nil, icon: nil, on: app.sort == s) { app.sort = s; dismiss() }
            }
        }
    }

    private func verify(_ placeId: String) -> some View {
        let steps: [(String, String, String)] = [
            ("location.fill", "Filmed at the place", "The clip's location has to match the venue."),
            ("clock.fill", "Filmed recently", "We read when it was recorded, not when it was posted."),
            ("suitcase.fill", "A real stay", "Reviews from OnSite bookings are tied to that booking."),
            ("checkmark.shield.fill", "No paid reviews", "Reviewers confirm no hotel, tour or brand paid them."),
        ]
        return VStack(alignment: .leading, spacing: 16) {
            Stamp(text: "Verified", color: Theme.verified, size: 14)
            Text("Every video on \(SampleData.place(placeId).name) is built to pass these checks before it goes live.")
                .font(.subheadline)
            ForEach(steps, id: \.1) { s in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: s.0).foregroundStyle(Theme.verified).frame(width: 34, height: 34)
                        .background(Theme.verified.opacity(0.12), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.1).font(.subheadline.weight(.bold))
                        Text(s.2).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            Text("In this prototype the checks are simulated and the clips are sample stock footage.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}
