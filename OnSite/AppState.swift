import SwiftUI
import Observation

enum AccentChoice: String, CaseIterable, Identifiable {
    case royal, terracotta, ultramarine
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .royal: Theme.ink
        case .terracotta: Theme.warm
        case .ultramarine: Color(hex: 0x3D5AFE)
        }
    }
}

struct ToastModel: Identifiable, Equatable {
    let id = UUID()
    let message: String
    var icon: String = "checkmark.circle.fill"
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil
    static func == (a: ToastModel, b: ToastModel) -> Bool { a.id == b.id }
}

struct PostDraft {
    var placeId: String? = nil
    var profile: Profile = .friends
    var rating = 0
    var best = ""
    var least = ""
    var caption = ""
    var notPaid = false
    var videoURL: URL? = nil
    var error = ""
}

/// Onboarding answers.
struct Prefs {
    var vibes: [Vibe] = []
    var places: [String] = []
    var minPrice: Double = 30
    var maxPrice: Double = 400
    var group: Profile? = nil
    var friendKind: String? = nil
    static let pMin: Double = 30, pMax: Double = 400
}

@MainActor @Observable
final class AppState {
    var phase: Phase = .intro
    var prefs = Prefs()
    var profile: Profile = .all
    var tab: AppTab = .feed
    var feedPath: [Route] = []
    var searchPath: [Route] = []
    var tripsPath: [Route] = []
    var savedPath: [Route] = []
    var shortlist: [String] = []
    var picked: [String] = []
    var confidence: [String: Int] = [:]
    var query = ""
    var kind: Kind? = nil
    var dest: String? = nil
    var dates = SampleData.dates[1]
    var guests = 2
    var sort: SortOrder = .rated
    var bookings: [Booking] = []
    var trip: TripPlan? = nil
    var userReviews: [Review] = []
    var draft = PostDraft()
    var showPost = false
    var sheet: AppSheet?
    var toast: ToastModel?
    var feedPosition: String?
    var hintSeen = false
    var accent: AccentChoice = AccentChoice(rawValue: UserDefaults.standard.string(forKey: "onsite-accent3") ?? "") ?? .royal {
        didSet { UserDefaults.standard.set(accent.rawValue, forKey: "onsite-accent3") }
    }

    var sharing: String? {
        get { if case .share(let id) = sheet { id } else { nil } }
        set { sheet = newValue.map { .share($0) } }
    }

    // MARK: data
    var allReviews: [Review] { SampleData.reviews + userReviews }

    func reviews(for placeId: String, _ profile: Profile) -> [Review] {
        allReviews.filter { $0.placeId == placeId && (profile == .all || $0.profile == profile) }
            .sorted { $0.filmed > $1.filmed }
    }

    static func avg(_ list: [Review]) -> Double? {
        guard !list.isEmpty else { return nil }
        return (Double(list.map(\.rating).reduce(0, +)) / Double(list.count) * 10).rounded() / 10
    }

    /// The product's core rule: score from your trip type, else from everyone.
    func verdict(_ placeId: String) -> Verdict {
        let mine = reviews(for: placeId, profile)
        let everyone = reviews(for: placeId, .all)
        if profile != .all && !mine.isEmpty {
            return Verdict(score: Self.avg(mine), who: "from \(profile.plural) like you", count: mine.count, total: everyone.count, list: mine, fallback: false)
        }
        return Verdict(score: Self.avg(everyone), who: profile == .all ? "from all travelers" : "from all travelers (no \(profile.plural) yet)",
                       count: everyone.count, total: everyone.count, list: everyone, fallback: profile != .all)
    }

    func whoShort(_ v: Verdict) -> String { v.fallback || profile == .all ? "all travelers" : profile.plural }

    /// "From 3 friend groups, out of 9 videos".
    func fromLine(_ v: Verdict) -> String {
        if v.fallback || profile == .all { return "From all \(Fmt.plural(v.total, "video"))" }
        return "From \(Fmt.count(v.count, profile.singular, profile.plural)), out of \(Fmt.plural(v.total, "video"))"
    }

    /// Share of reviews rated 4 or 5.
    func likedPercent(_ placeId: String) -> Int {
        let all = reviews(for: placeId, .all)
        guard !all.isEmpty else { return 0 }
        return Int((Double(all.filter { $0.rating >= 4 }.count) / Double(all.count) * 100).rounded())
    }

    func bestFor(_ placeId: String) -> Profile? {
        Profile.travelerTypes.compactMap { t -> (Profile, Double)? in
            let l = reviews(for: placeId, t)
            guard l.count >= 1, let a = Self.avg(l) else { return nil }
            return (t, a + Double(l.count) * 0.01)
        }.max { $0.1 < $1.1 }?.0
    }

    // MARK: feed
    func inBudget(_ p: Place) -> Bool {
        guard p.kind == .stay else { return Double(p.cost) <= prefs.maxPrice || prefs.maxPrice >= Prefs.pMax }
        return Double(p.cost) >= prefs.minPrice - 10 && (Double(p.cost) <= prefs.maxPrice + 15 || prefs.maxPrice >= Prefs.pMax)
    }

    func feedScore(_ r: Review) -> Double {
        let p = r.place
        var s = Double(r.rating) * 0.3
        if prefs.places.contains(p.cityShort) { s += 4 }
        s += Double(p.vibes.filter { prefs.vibes.contains($0) }.count) * 2
        if inBudget(p) { s += 1 } else { s -= 2 }
        if profile != .all && r.profile == profile { s += 2 }
        if r.isMine { s += 20 }
        return s
    }

    /// Why this clip is in your feed.
    func reason(_ r: Review) -> String {
        let p = r.place
        if prefs.places.contains(p.cityShort) { return "On your list · \(p.cityShort)" }
        if let v = p.vibes.first(where: { prefs.vibes.contains($0) }) { return "You're into \(v.label.lowercased())" }
        if profile != .all && r.profile == profile { return "From a \(profile.trip.lowercased())" }
        return "Top rated in \(p.cityShort)"
    }

    var feed: [Review] {
        let ranked = allReviews.filter { kind == nil || $0.place.kind == kind }
            .map { ($0, feedScore($0)) }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.filmed > $1.0.filmed }
            .map(\.0)
        // Avoid the same place twice in a row.
        var out: [Review] = [], rest = ranked
        while !rest.isEmpty {
            let i = rest.firstIndex { $0.placeId != out.last?.placeId } ?? 0
            out.append(rest.remove(at: i))
        }
        return out
    }

    // MARK: navigation
    func mutatePath(_ f: (inout [Route]) -> Void) {
        switch tab {
        case .feed, .post: f(&feedPath)
        case .search: f(&searchPath)
        case .trips: f(&tripsPath)
        case .saved: f(&savedPath)
        }
    }
    func push(_ r: Route) { mutatePath { $0.append(r) } }
    func replaceTop(with r: Route) { mutatePath { if !$0.isEmpty { $0.removeLast() }; $0.append(r) } }
    func open(_ placeId: String) { push(.place(placeId)) }
    func goHome() { tab = .feed; feedPath = []; savedPath = []; searchPath = []; tripsPath = [] }

    // MARK: onboarding
    func finishSetup() {
        if let g = prefs.group { profile = g; guests = g.defaultGuests }
        if let first = prefs.places.first { dest = first }
        feedPosition = nil
        withAnimation(.smooth(duration: 0.5)) { phase = .building }
    }
    func justExplore() {
        withAnimation(.smooth(duration: 0.5)) { phase = .main }
    }
    func editPrefs() {
        sheet = nil
        withAnimation(.smooth(duration: 0.4)) { phase = .setup }
    }

    // MARK: saved and compare
    func isSaved(_ id: String) -> Bool { shortlist.contains(id) }

    func toggleSave(_ id: String) {
        if let i = shortlist.firstIndex(of: id) {
            shortlist.remove(at: i)
            picked.removeAll { $0 == id }
            show(ToastModel(message: "Removed from Saved", icon: "bookmark.slash.fill"))
            return
        }
        shortlist.append(id)
        let place = SampleData.place(id)
        let same = shortlist.filter { let o = SampleData.place($0); return o.city == place.city && o.kind == place.kind }
        if same.count >= 2 {
            let pair = Array(same.suffix(2))
            show(ToastModel(message: "2 \(place.kind.plural.lowercased()) saved in \(place.cityShort)", icon: "bookmark.fill", actionLabel: "Compare") { [weak self] in
                guard let self else { return }
                self.picked = pair
                self.tab = .saved
                self.savedPath = [.compare(pair[0], pair[1])]
            })
        } else {
            show(ToastModel(message: "Saved \(place.name)", icon: "bookmark.fill"))
        }
    }

    func togglePick(_ id: String) {
        if let i = picked.firstIndex(of: id) { picked.remove(at: i); return }
        let k = SampleData.place(id).kind
        if let other = picked.first, SampleData.place(other).kind != k {
            picked = [id]
            show(ToastModel(message: "Compare works on two of the same kind", icon: "info.circle.fill"))
            return
        }
        picked.append(id)
        if picked.count > 2 { picked.removeFirst() }
    }

    // MARK: booking
    func isBooked(_ placeId: String) -> Booking? { bookings.last { b in b.lines.contains { $0.placeId == placeId } } }

    private func code() -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return "ONS-" + String((0..<5).map { _ in chars.randomElement()! })
    }

    func book(_ placeId: String) {
        let p = SampleData.place(placeId)
        let b = Booking(id: UUID().uuidString, code: code(),
                        lines: [BookingLine(placeId: placeId, qty: Pricing.qty(p, guests: guests), amount: Pricing.total(p, guests: guests))],
                        dates: dates, guests: guests)
        bookings.append(b)
        replaceTop(with: .booked(b.id))
    }

    func startTrip(_ hotelId: String) {
        if trip?.hotelId != hotelId { trip = TripPlan(hotelId: hotelId) }
        dest = SampleData.place(hotelId).cityShort
        push(.plan)
    }
    func addToTrip(_ id: String) {
        guard trip != nil, !(trip!.items.contains(id)) else { return }
        withAnimation(.snappy) { trip!.items.append(id) }
        show(ToastModel(message: "Added \(SampleData.place(id).name)", icon: "plus.circle.fill"))
    }
    func removeFromTrip(_ id: String) {
        withAnimation(.snappy) { trip?.items.removeAll { $0 == id } }
    }
    var tripLines: [BookingLine] {
        guard let trip else { return [] }
        return ([trip.hotelId] + trip.items).map { id in
            let p = SampleData.place(id)
            return BookingLine(placeId: id, qty: Pricing.qty(p, guests: guests), amount: Pricing.total(p, guests: guests))
        }
    }
    func bookAll() {
        let lines = tripLines
        guard !lines.isEmpty else { return }
        let b = Booking(id: UUID().uuidString, code: code(), lines: lines, dates: dates, guests: guests)
        bookings.append(b)
        trip = nil
        replaceTop(with: .booked(b.id))
    }
    func finishBooking() {
        feedPath = []; searchPath = []; savedPath = []; tripsPath = []
        tab = .trips
    }

    // MARK: toasts
    func show(_ t: ToastModel) {
        withAnimation(.spring(duration: 0.35)) { toast = t }
        let id = t.id
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3.5))
            guard let self, self.toast?.id == id else { return }
            withAnimation(.spring(duration: 0.35)) { self.toast = nil }
        }
    }

    func setProfile(_ p: Profile) {
        guard p != profile else { return }
        profile = p
        guests = p == .all ? guests : p.defaultGuests
        feedPosition = feed.first?.id
    }

    // MARK: posting
    func openPost(placeId: String? = nil) {
        if draft.caption.isEmpty && draft.rating == 0 {
            draft.profile = profile == .all ? .friends : profile
        }
        if let placeId { draft.placeId = placeId }
        showPost = true
    }

    /// Returns true when the draft is valid.
    func validateDraft() -> Bool {
        let d = draft
        let t = { (s: String) in s.trimmingCharacters(in: .whitespacesAndNewlines).count }
        draft.error = d.placeId == nil ? "Pick the place you filmed."
            : d.rating == 0 ? "Add a star rating so people can compare this place."
            : t(d.best) < 3 ? "Add the best thing about it."
            : t(d.least) < 3 ? "Add your least favorite thing. It's what people trust most."
            : t(d.caption) < 10 ? "Write at least a sentence about what it was like."
            : !d.notPaid ? "Confirm no hotel, tour or brand paid you for this." : ""
        return draft.error.isEmpty
    }

    func publishDraft() {
        let d = draft
        guard let placeId = d.placeId else { return }
        let clean = { (s: String) in s.trimmingCharacters(in: .whitespacesAndNewlines) }
        let r = Review(id: "u\(userReviews.count)", placeId: placeId, profile: d.profile, author: "You",
                       rating: d.rating, caption: clean(d.caption), tip: clean(d.least), filmed: Fmt.todayISO(), dist: 12, visits: 1,
                       videoURL: d.videoURL, best: clean(d.best), least: clean(d.least))
        userReviews.append(r)
        if profile != .all { profile = d.profile }
        draft = PostDraft()
        showPost = false
        tab = .feed
        feedPath = [.place(placeId)]
        show(ToastModel(message: "Your review is live", icon: "checkmark.seal.fill"))
    }

    func hasPosted(_ placeId: String) -> Bool { userReviews.contains { $0.placeId == placeId } }

    func reset() {
        phase = .intro; prefs = Prefs(); profile = .all; tab = .feed
        feedPath = []; searchPath = []; tripsPath = []; savedPath = []; shortlist = []; picked = []
        confidence = [:]; query = ""; kind = nil; dest = nil; dates = SampleData.dates[1]; guests = 2; sort = .rated
        bookings = []; trip = nil; userReviews = []; draft = PostDraft(); showPost = false
        sheet = nil; toast = nil; feedPosition = nil; hintSeen = false
    }
}
