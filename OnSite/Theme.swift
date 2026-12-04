import SwiftUI
import AVFoundation

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// Cream travel-journal palette. Change these to switch the look.
enum Theme {
    static let verified = Color(hex: 0x2E7D5B)
    static let star = Color(hex: 0xE0A526)
    static let bg = Color(hex: 0xF7F1E1)        // cream page
    static let card = Color(hex: 0xFFFDF7)      // paper
    static let line = Color(hex: 0xE2D6BD)      // kraft
    static let ink = Color(hex: 0x1F3A93)       // royal blue
    static let warm = Color(hex: 0xC2552C)      // terracotta
    static let fill = Color(hex: 0xEFE6D0)      // pressed paper
    static let muted = Color.secondary
}

extension EnvironmentValues {
    @Entry var accent: Color = AccentChoice.royal.color
}

// MARK: - Small shared pieces

struct Avatar: View {
    let review: Review
    var size: CGFloat = 40
    var body: some View {
        Text(review.initials)
            .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(review.avatarColor.gradient, in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: size > 36 ? 2 : 1))
    }
}

struct StarRow: View {
    let rating: Int
    var size: CGFloat = 12
    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(i <= rating ? Theme.star : Color.secondary.opacity(0.5))
            }
        }
        .accessibilityElement().accessibilityLabel("\(rating) out of 5 stars")
    }
}

struct VerifiedBadge: View {
    var size: CGFloat = 14
    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: size))
            .foregroundStyle(.white, Theme.verified)
            .accessibilityLabel("Location checked")
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.weight(.bold))
            if let subtitle { Text(subtitle).font(.subheadline).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ScorePill: View {
    let score: String
    var dark = true
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.star)
            Text(score).font(.system(size: 13, weight: .bold, design: .rounded))
        }
        .foregroundStyle(dark ? .white : .primary)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(dark ? AnyShapeStyle(.black.opacity(0.45)) : AnyShapeStyle(.thinMaterial), in: Capsule())
    }
}

/// Card surface used across light screens.
extension View {
    func surface(_ radius: CGFloat = 22) -> some View {
        background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    /// Solid ink when on, paper with a kraft border when off.
    func chip(_ on: Bool) -> some View {
        self.foregroundStyle(on ? Color.white : Color.primary)
            .background(on ? AnyShapeStyle(Theme.ink) : AnyShapeStyle(Theme.card), in: Capsule())
            .overlay(Capsule().stroke(on ? Color.clear : Theme.line, lineWidth: 1))
    }
}

/// Passport-style stamp, used for VERIFIED and booking confirmations.
struct Stamp: View {
    let text: String
    var color: Color = Theme.warm
    var size: CGFloat = 12
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: size, weight: .heavy, design: .rounded)).tracking(1.6)
            .foregroundStyle(color)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(color, lineWidth: 2))
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).stroke(color.opacity(0.5), lineWidth: 0.8).padding(3))
            .rotationEffect(.degrees(-5))
    }
}

/// Small honest label on stock footage.
struct SampleTag: View {
    var body: some View {
        Text("Sample clip").font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(.black.opacity(0.35), in: Capsule())
    }
}

struct PrimaryLabel: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        Group {
            if let icon { Label(text, systemImage: icon) } else { Text(text) }
        }
        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
    }
}

/// Floating bottom bar for primary actions.
struct BottomBar<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(Theme.bg.opacity(0.96).ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

// MARK: - Scenes (fallback art when no clip)

struct SceneBackground: View {
    let kind: SceneKind
    var body: some View {
        LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }
    private var colors: [Color] {
        switch kind {
        case .beach: [Color(hex: 0x9FC8E2), Color(hex: 0x4BA6C4), Color(hex: 0xD9BF94)]
        case .cenote: [Color(hex: 0x2E3B2F), Color(hex: 0x1E8C9A), Color(hex: 0x1B2A2C)]
        case .city: [Color(hex: 0xA9C7E3), Color(hex: 0xC9744E)]
        case .restaurant: [Color(hex: 0x5A3A26), Color(hex: 0x3B2619)]
        case .night: [Color(hex: 0x2A1D1F), Color(hex: 0x241A18)]
        case .mountain: [Color(hex: 0x8DB6D6), Color(hex: 0x4F6976), Color(hex: 0x2E6573)]
        case .forest: [Color(hex: 0x84AE5E), Color(hex: 0x3D6330)]
        }
    }
}

// MARK: - Video

/// Looping, muted video. Plays only while `isPlaying` is true.
struct LoopingVideo: UIViewRepresentable {
    let url: URL
    var isPlaying: Bool

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        var looper: AVPlayerLooper?
        var url: URL?
    }

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        v.playerLayer.videoGravity = .resizeAspectFill
        v.backgroundColor = .clear
        configure(v)
        return v
    }

    private func configure(_ v: PlayerView) {
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        v.looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        v.playerLayer.player = player
        v.url = url
    }

    func updateUIView(_ v: PlayerView, context: Context) {
        if v.url != url { configure(v) }
        if isPlaying { v.playerLayer.player?.play() } else { v.playerLayer.player?.pause() }
    }

    static func dismantleUIView(_ v: PlayerView, coordinator: ()) {
        v.playerLayer.player?.pause()
        v.looper = nil
        v.playerLayer.player = nil
    }
}

/// First-frame thumbnails, generated once and cached.
@MainActor
final class Thumbs {
    static let shared = Thumbs()
    private var cache: [URL: UIImage] = [:]
    func image(for url: URL) async -> UIImage? {
        if let i = cache[url] { return i }
        let gen = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 540, height: 960)
        guard let cg = try? await gen.image(at: CMTime(seconds: 1, preferredTimescale: 600)).image else { return nil }
        let img = UIImage(cgImage: cg)
        cache[url] = img
        return img
    }
}

/// Clip still (or live video) with a scene fallback.
struct ClipView: View {
    let scene: SceneKind
    let url: URL?
    var live = false
    var playing = true
    @State private var still: UIImage?

    var body: some View {
        SceneBackground(kind: scene)
            .overlay {
                if let still { Image(uiImage: still).resizable().scaledToFill() }
            }
            .overlay {
                if live, let url { LoopingVideo(url: url, isPlaying: playing) }
            }
        .clipped()
        .contentShape(Rectangle())
        .task(id: url) { if let url { still = await Thumbs.shared.image(for: url) } }
        .accessibilityHidden(true)
    }
}
