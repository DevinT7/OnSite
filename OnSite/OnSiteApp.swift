import SwiftUI

@main
struct OnSiteApp: App {
    @State private var app = AppState()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(\.accent, app.accent.color)
                .tint(app.accent.color)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ZStack {
            switch app.phase {
            case .intro: WelcomeView().transition(.opacity)
            case .setup: SetupView().transition(.move(edge: .trailing).combined(with: .opacity))
            case .building: BuildingView().transition(.opacity)
            case .main: MainTabs().transition(.opacity)
            }
        }
        .overlay(alignment: .top) {
            if let t = app.toast {
                ToastView(toast: t)
                    .padding(.horizontal, 16).padding(.top, 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

struct MainTabs: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        let selection = Binding<AppTab>(get: { app.tab }, set: { t in
            if t == .post { app.openPost() } else if t == app.tab { popToRoot(t) } else { app.tab = t }
        })
        TabView(selection: selection) {
            Tab("Discover", systemImage: "play.square.stack.fill", value: .feed) {
                NavigationStack(path: $app.feedPath) {
                    FeedView().routes()
                }
            }
            Tab("Saved", systemImage: "bookmark.fill", value: .saved) {
                NavigationStack(path: $app.savedPath) {
                    SavedView().routes()
                }
            }
            .badge(app.shortlist.count)
            Tab("Post", systemImage: "plus.circle.fill", value: .post) {
                Color.clear
            }
            Tab("Trips", systemImage: "suitcase.fill", value: .trips) {
                NavigationStack(path: $app.tripsPath) {
                    TripsView().routes()
                }
            }
            .badge(app.bookings.isEmpty ? 0 : Set(app.bookings.map(\.city)).count)
            Tab(value: .search, role: .search) {
                NavigationStack(path: $app.searchPath) {
                    SearchView().routes()
                }
            }
        }
        .tabBarMinimizeBehavior(.never)
        .fullScreenCover(isPresented: $app.showPost) { PostView() }
        .sheet(item: $app.sheet) { s in AppSheetView(sheet: s) }
    }

    private func popToRoot(_ t: AppTab) {
        switch t {
        case .feed: app.feedPath = []
        case .search: app.searchPath = []
        case .saved: app.savedPath = []
        case .trips: app.tripsPath = []
        case .post: break
        }
    }
}

extension View {
    func routes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .place(let id): PlaceView(placeId: id)
            case .compare(let a, let b): CompareView(a: a, b: b)
            case .book(let id): BookView(placeId: id)
            case .booked(let id): BookedView(bookingId: id)
            case .plan: PlanView()
            case .bookAll: BookAllView()
            case .results: ResultsView()
            }
        }
    }
}

struct ToastView: View {
    let toast: ToastModel
    @Environment(AppState.self) private var app
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(app.accent.color)
            Text(toast.message).font(.subheadline.weight(.semibold)).lineLimit(2)
            Spacer(minLength: 0)
            if let label = toast.actionLabel {
                Button(label) {
                    let action = toast.action
                    withAnimation(.spring(duration: 0.35)) { app.toast = nil }
                    action?()
                }
                .font(.subheadline.weight(.bold))
                .buttonStyle(.glassProminent)
            }
        }
        .padding(.leading, 16).padding(.trailing, toast.actionLabel == nil ? 16 : 6).padding(.vertical, 8)
        .frame(minHeight: 50)
        .glassEffect(.regular, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

struct ShareSheet: View {
    let placeId: String
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let p = SampleData.place(placeId)
        let v = app.verdict(placeId)
        let summary = "★ \(v.scoreText) \(v.who) · \(Fmt.plural(v.total, "real video"))"
        NavigationStack {
            VStack(spacing: 18) {
                HStack(alignment: .bottom, spacing: 8) {
                    Spacer(minLength: 40)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Thoughts on this one?").padding(.horizontal, 4)
                        HStack(spacing: 10) {
                            ClipView(scene: p.scene, url: p.clipURL).frame(width: 54, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name).font(.subheadline.weight(.bold))
                                Text(summary).font(.caption)
                                Text("onsite.app/\(p.id)").font(.caption).opacity(0.8)
                            }
                        }
                        .padding(8)
                        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(app.accent.color.gradient, in: UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 6, topTrailingRadius: 20))
                }
                Text("Preview of what your group chat sees").font(.footnote).foregroundStyle(.secondary)
                Spacer()
                ShareLink(item: URL(string: "https://onsite.app/\(p.id)")!, subject: Text(p.name),
                          message: Text("Thoughts on this one? \(p.name): \(summary)")) {
                    Label("Send to group chat", systemImage: "paperplane.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
            }
            .padding(20)
            .background(Theme.bg)
            .navigationTitle("Share").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done", systemImage: "xmark") { dismiss() } } }
        }
    }
}
