import SwiftUI

/// Trip type. Every score is read through one of these.
enum Profile: String, CaseIterable, Identifiable, Hashable {
    case all, budget, friends, family, couple, solo
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "Any trip"; case .budget: "Budget"; case .friends: "Friends"
        case .family: "Family"; case .couple: "Couple"; case .solo: "Solo"
        }
    }
    /// "Friends trip", "Any trip".
    var trip: String { self == .all ? "Any trip" : "\(label) trip" }
    var singular: String {
        switch self {
        case .all: "traveler"; case .budget: "budget traveler"; case .friends: "friend group"
        case .family: "family"; case .couple: "couple"; case .solo: "solo traveler"
        }
    }
    var plural: String {
        switch self {
        case .all: "travelers"; case .budget: "budget travelers"; case .friends: "friend groups"
        case .family: "families"; case .couple: "couples"; case .solo: "solo travelers"
        }
    }
    var icon: String {
        switch self {
        case .all: "globe.americas.fill"; case .budget: "dollarsign.circle.fill"; case .friends: "person.3.fill"
        case .family: "figure.2.and.child.holdinghands"; case .couple: "heart.fill"; case .solo: "figure.walk"
        }
    }
    var defaultGuests: Int {
        switch self { case .solo: 1; case .friends, .family: 4; default: 2 }
    }
    static var travelerTypes: [Profile] { allCases.filter { $0 != .all } }
}

enum Kind: String, CaseIterable, Identifiable, Hashable {
    case stay, exp, day
    var id: String { rawValue }
    var label: String { switch self { case .stay: "Hotel"; case .exp: "Experience"; case .day: "Day trip" } }
    var plural: String { switch self { case .stay: "Hotels"; case .exp: "Experiences"; case .day: "Day trips" } }
    var icon: String { switch self { case .stay: "bed.double.fill"; case .exp: "sparkles"; case .day: "bus.fill" } }
}

enum Vibe: String, CaseIterable, Identifiable, Hashable {
    case food, nightlife, culture, beach, nature, adventure, wellness, hidden
    var id: String { rawValue }
    var label: String {
        switch self {
        case .food: "Food"; case .nightlife: "Nightlife"; case .culture: "Culture"; case .beach: "Beaches"
        case .nature: "Nature"; case .adventure: "Adventure"; case .wellness: "Wellness"; case .hidden: "Hidden gems"
        }
    }
    /// Place whose clip is the tile photo.
    var photo: String {
        switch self {
        case .food: "foodwalk"; case .nightlife: "tsuki"; case .culture: "sensoji"; case .beach: "marisol"
        case .nature: "fuji"; case .adventure: "sacha"; case .wellness: "komorebi"; case .hidden: "selva"
        }
    }
}

enum SceneKind: String { case beach, cenote, city, restaurant, night, mountain, forest }

struct Place: Identifiable, Hashable {
    let id: String
    let name: String
    let kind: Kind
    let city: String
    let area: String
    let scene: SceneKind
    /// USD. Per night for hotels, per person otherwise.
    let cost: Int
    let vibes: [Vibe]
    var clipKey: String? = nil

    var type: String { kind.label }
    var cityShort: String { city.components(separatedBy: ",").first ?? city }
    var country: String { city.components(separatedBy: ", ").last ?? "" }
    var typeIcon: String { kind.icon }
    var unit: String { kind == .stay ? "per night" : "per person" }
    var priceShort: String { cost == 0 ? "Free" : Fmt.money(cost) }
    /// "$165 per night", "$75 per person", "Free".
    var price: String { cost == 0 ? "Free" : "\(Fmt.money(cost)) \(unit)" }

    /// Bundled stock clips: OnSite/Clips/<key>.mp4 and <key>-2.mp4.
    var clips: [URL] {
        let k = clipKey ?? id
        return [k, "\(k)-2"].compactMap { Bundle.main.url(forResource: $0, withExtension: "mp4", subdirectory: "Clips") }
    }
    var clipURL: URL? { clips.first }
}

struct Review: Identifiable, Hashable {
    let id: String
    let placeId: String
    let profile: Profile
    let author: String
    let rating: Int
    let caption: String
    let tip: String
    let filmed: String   // ISO yyyy-MM-dd
    let dist: Int        // meters from venue
    let visits: Int      // trips on OnSite
    var videoURL: URL? = nil
    var best: String? = nil
    var least: String? = nil

    var place: Place { SampleData.place(placeId) }
    var isMine: Bool { author == "You" }
    var handle: String {
        if isMine { return "@you" }
        return "@" + author.lowercased().replacingOccurrences(of: "&", with: "and")
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: ".")
    }
    var initials: String {
        author.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
    var avatarColor: Color {
        let palette: [UInt32] = [0xC2552C, 0x1F3A93, 0x7A5C3E, 0x2E7D5B, 0xB0413E, 0xD69A2D, 0x3F6E9E, 0x8A4F7D]
        let h = author.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return Color(hex: palette[h % palette.count])
    }
    var leastLine: String { least ?? SampleData.headsUp[placeId] ?? tip }
    /// Reviewer's own clip, else one of the place's stock clips.
    var clipURL: URL? {
        if let videoURL { return videoURL }
        let c = place.clips
        guard !c.isEmpty else { return nil }
        let n = Int(id.dropFirst()) ?? 0
        return c[n % c.count]
    }
}

struct Verdict {
    let score: Double?
    let who: String
    let count: Int
    let total: Int
    let list: [Review]
    let fallback: Bool
    var scoreText: String { score.map { String(format: "%.1f", $0) } ?? "-" }
}

struct TripDates: Hashable {
    let start: Int   // March 2027 day
    let nights = 7
    var label: String { "Mar \(start) to \(start + nights)" }
    func day(_ offset: Int) -> String {
        var c = DateComponents(); c.year = 2027; c.month = 3; c.day = start + offset
        let d = Calendar.current.date(from: c) ?? Date()
        let f = DateFormatter(); f.dateFormat = "EEE, MMM d"
        return f.string(from: d)
    }
}

struct BookingLine: Hashable, Identifiable {
    let placeId: String
    let qty: String
    let amount: Int
    var id: String { placeId }
}

struct Booking: Identifiable, Hashable {
    let id: String
    let code: String
    let lines: [BookingLine]
    let dates: TripDates
    let guests: Int
    var total: Int { lines.map(\.amount).reduce(0, +) }
    var city: String { SampleData.place(lines[0].placeId).cityShort }
    var title: String { lines.count == 1 ? SampleData.place(lines[0].placeId).name : "\(city) trip" }
}

struct TripPlan: Hashable {
    let hotelId: String
    var items: [String] = []
}

enum Route: Hashable {
    case place(String)
    case compare(String, String)
    case book(String)
    case booked(String)
    case plan
    case bookAll
    case results
}

enum AppTab: Hashable { case feed, search, post, trips, saved }
enum Phase { case intro, setup, building, main }

enum AppSheet: Identifiable, Hashable {
    case tripType, dates, guests, destination, sort
    case verify(String)
    case share(String)
    var id: String {
        switch self {
        case .verify(let p): "verify-\(p)"
        case .share(let p): "share-\(p)"
        default: "\(self)"
        }
    }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case rated = "Top rated", low = "Price, low to high", videos = "Most videos"
    var id: String { rawValue }
}

enum Fmt {
    static let months = ["Jan", "Feb", "Mar", "Apr", "May", "June", "July", "Aug", "Sept", "Oct", "Nov", "Dec"]
    private static func parts(_ iso: String) -> [Int] { iso.split(separator: "-").compactMap { Int($0) } }
    static func month(_ iso: String) -> String { let p = parts(iso); return "\(months[p[1] - 1]) \(p[0])" }
    static func day(_ iso: String) -> String { let p = parts(iso); return "\(p[2]) \(months[p[1] - 1]) \(p[0])" }
    static func todayISO() -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func plural(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }
    static func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
    static func money(_ n: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .decimal; f.maximumFractionDigits = 0
        return "$" + (f.string(from: NSNumber(value: n)) ?? "\(n)")
    }
    static func split(_ text: String) -> (first: String, rest: String) {
        if let r = text.range(of: #"^.*?[.!?](?=\s|$)"#, options: .regularExpression) {
            return (String(text[r]), String(text[r.upperBound...]).trimmingCharacters(in: .whitespaces))
        }
        return (text, "")
    }
}

enum Pricing {
    static func total(_ p: Place, guests: Int, nights: Int = 7) -> Int {
        p.kind == .stay ? p.cost * nights : p.cost * guests
    }
    static func qty(_ p: Place, guests: Int, nights: Int = 7) -> String {
        p.kind == .stay ? "\(Fmt.money(p.cost)) × \(nights) nights"
            : p.cost == 0 ? "Free" : "\(Fmt.money(p.cost)) × \(Fmt.count(guests, "person", "people"))"
    }
    static func split(total: Int, guests: Int) -> String {
        guard guests > 1 else { return "You pay \(Fmt.money(total)) now." }
        let each = Int((Double(total) / Double(guests)).rounded())
        return "You pay \(Fmt.money(total)) now. We'll request \(Fmt.money(each)) from each of the other \(guests - 1) guests."
    }
}
