import SwiftUI

enum Profile: String, CaseIterable, Identifiable, Hashable {
    case all, family, budget, solo, couple
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "Everyone"; case .family: "Families"; case .budget: "Budget"
        case .solo: "Solo"; case .couple: "Couples"
        }
    }
    var plural: String {
        switch self {
        case .all: "everyone"; case .family: "families"; case .budget: "budget travelers"
        case .solo: "solo travelers"; case .couple: "couples"
        }
    }
    var icon: String {
        switch self {
        case .all: "globe.americas.fill"; case .family: "figure.2.and.child.holdinghands"
        case .budget: "dollarsign.circle.fill"; case .solo: "figure.walk"; case .couple: "heart.fill"
        }
    }
    static var travelerTypes: [Profile] { allCases.filter { $0 != .all } }
}

enum SceneKind: String { case beach, cenote, city, restaurant, night, mountain, forest }

struct Place: Identifiable, Hashable {
    let id: String
    let name: String
    let type: String
    let city: String
    let scene: SceneKind
    let price: String

    var cityShort: String { city.components(separatedBy: ",").first ?? city }
    var country: String { city.components(separatedBy: ", ").last ?? "" }
    var typeIcon: String {
        switch type {
        case "Hotel": "bed.double.fill"; case "Restaurant": "fork.knife"
        case "Excursion": "figure.hiking"; default: "mountain.2.fill"
        }
    }

    /// Bundled stock clips: OnSite/Clips/<id>.mp4 and <id>-2.mp4.
    var clips: [URL] {
        [id, "\(id)-2"].compactMap { Bundle.main.url(forResource: $0, withExtension: "mp4", subdirectory: "Clips") }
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
    let visits: Int      // verified visits
    var videoURL: URL? = nil

    var place: Place { SampleData.place(placeId) }
    var isMine: Bool { author == "You" }
    var handle: String {
        "@" + author.lowercased().replacingOccurrences(of: "&", with: "and")
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: ".")
    }
    var initials: String {
        author.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
    var avatarColor: Color {
        let palette: [UInt32] = [0xF2994A, 0x2D9CDB, 0x9B51E0, 0x27AE60, 0xEB5757, 0xF2C94C, 0x56CCF2, 0xBB6BD9]
        return Color(hex: palette[abs(author.hashValue) % palette.count])
    }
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
    let list: [Review]
    let fallback: Bool
    var scoreText: String { score.map { String(format: "%.1f", $0) } ?? "–" }
}

enum Route: Hashable {
    case place(String)
    case compare(String, String)
    case chosen(String)
}

enum AppTab: Hashable { case feed, search, post, saved }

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
    static func split(_ text: String) -> (first: String, rest: String) {
        if let r = text.range(of: #"^.*?[.!?](?=\s|$)"#, options: .regularExpression) {
            return (String(text[r]), String(text[r.upperBound...]).trimmingCharacters(in: .whitespaces))
        }
        return (text, "")
    }
}
