import SwiftUI
import Observation

enum AccentChoice: String, CaseIterable, Identifiable {
    case ultramarine, violet, coral
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .ultramarine: Color(hex: 0x3D5AFE)
        case .violet: Color(hex: 0x7C4DFF)
        case .coral: Color(hex: 0xFF5A5F)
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
    var profile: Profile = .budget
    var rating = 0
    var caption = ""
    var tip = ""
    var notPaid = false
    var videoURL: URL? = nil
    var error = ""
}

@MainActor @Observable
final class AppState {
    var profile: Profile = .budget
    var tab: AppTab = .feed
    var feedPath: [Route] = []
    var searchPath: [Route] = []
    var savedPath: [Route] = []
    var shortlist: [String] = []
    var picked: [String] = []
    var confidence: [String: Int] = [:]
    var query = ""
    var category: String? = nil
    var userReviews: [Review] = []
    var draft = PostDraft()
    var showPost = false
    var sharing: String?
    var toast: ToastModel?
    var feedPosition: String?
    var accent: AccentChoice = AccentChoice(rawValue: UserDefaults.standard.string(forKey: "onsite-accent2") ?? "") ?? .ultramarine {
        didSet { UserDefaults.standard.set(accent.rawValue, forKey: "onsite-accent2") }
    }

    // MARK: data
    var allReviews: [Review] { SampleData.reviews + userReviews }

    func reviews(for placeId: String, _ profile: Profile) -> [Review] {
        allReviews.filter { $0.placeId == placeId && (profile == .all || $0.profile == profile) }
            .sorted { $0.filmed > $1.filmed }
    }

    var feed: [Review] {
        allReviews.filter { profile == .all || $0.profile == profile }.sorted { $0.filmed > $1.filmed }
    }

    static func avg(_ list: [Review]) -> Double? {
        guard !list.isEmpty else { return nil }
        return (Double(list.map(\.rating).reduce(0, +)) / Double(list.count) * 10).rounded() / 10
    }

    func verdict(_ placeId: String) -> Verdict {
        let mine = reviews(for: placeId, profile)
        let everyone = reviews(for: placeId, .all)
        if profile != .all && !mine.isEmpty {
            return Verdict(score: Self.avg(mine), who: "from \(profile.plural) like you", count: mine.count, list: mine, fallback: false)
        }
        return Verdict(score: Self.avg(everyone), who: profile == .all ? "from everyone" : "from everyone (no \(profile.plural) yet)",
                       count: everyone.count, list: everyone, fallback: profile != .all)
    }

    func whoShort(_ v: Verdict) -> String { v.fallback || profile == .all ? "everyone" : profile.plural }

    // MARK: navigation
    func push(_ r: Route) {
        switch tab {
        case .feed, .post: feedPath.append(r)
        case .search: searchPath.append(r)
        case .saved: savedPath.append(r)
        }
    }
    func open(_ placeId: String) { push(.place(placeId)) }
    func goHome() { tab = .feed; feedPath = []; savedPath = []; searchPath = [] }

    // MARK: actions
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
        let sameCity = shortlist.filter { SampleData.place($0).city == place.city }
        if sameCity.count >= 2 {
            let pair = Array(sameCity.suffix(2))
            show(ToastModel(message: "\(sameCity.count) places saved in \(place.cityShort)", icon: "bookmark.fill", actionLabel: "Compare") { [weak self] in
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
        if let i = picked.firstIndex(of: id) { picked.remove(at: i) } else {
            picked.append(id)
            if picked.count > 2 { picked.removeFirst() }
        }
    }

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
        feedPosition = feed.first?.id
    }

    func openPost(placeId: String? = nil) {
        if draft.caption.isEmpty && draft.rating == 0 {
            draft.profile = profile == .all ? .budget : profile
        }
        if let placeId { draft.placeId = placeId }
        showPost = true
    }

    /// Returns true when the draft is valid.
    func validateDraft() -> Bool {
        let d = draft
        draft.error = d.placeId == nil ? "Pick the place you filmed."
            : d.rating == 0 ? "Add a star rating so people can compare this place."
            : d.caption.trimmingCharacters(in: .whitespacesAndNewlines).count < 10 ? "Write at least a sentence about what it was like."
            : d.tip.trimmingCharacters(in: .whitespacesAndNewlines).count < 5 ? "Add one thing people should know before they go."
            : !d.notPaid ? "Confirm no one paid you or gave you this for free. OnSite has no paid reviews." : ""
        return draft.error.isEmpty
    }

    func publishDraft() {
        let d = draft
        guard let placeId = d.placeId else { return }
        let r = Review(id: "u\(userReviews.count)", placeId: placeId, profile: d.profile, author: "You",
                       rating: d.rating, caption: d.caption.trimmingCharacters(in: .whitespacesAndNewlines),
                       tip: d.tip.trimmingCharacters(in: .whitespacesAndNewlines), filmed: Fmt.todayISO(), dist: 12, visits: 1,
                       videoURL: d.videoURL)
        userReviews.append(r)
        if profile != .all { profile = d.profile }
        draft = PostDraft()
        showPost = false
        tab = .feed
        feedPath = [.place(placeId)]
        show(ToastModel(message: "Posted. Your video is live.", icon: "checkmark.seal.fill"))
    }

    func reset() {
        profile = .budget; tab = .feed; feedPath = []; searchPath = []; savedPath = []; shortlist = []; picked = []
        confidence = [:]; query = ""; category = nil; userReviews = []; draft = PostDraft(); showPost = false
        sharing = nil; toast = nil; feedPosition = nil
    }
}
