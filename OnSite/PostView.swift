import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

/// A picked video copied into the app's temp folder.
struct PickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { SentTransferredFile($0.url) } importing: { received in
            let dest = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: dest)
            return PickedMovie(url: dest)
        }
    }
}

struct PostView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var pick: PhotosPickerItem?
    @State private var loadingClip = false
    @State private var choosingPlace = false
    @State private var checkStep: Int? = nil
    @FocusState private var focus: Field?
    enum Field { case best, least, caption }

    private let ratingWords = ["", "Skip it", "Meh", "It's fine", "Really good", "Loved it"]

    var body: some View {
        @Bindable var app = app
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    mediaCard
                    placeCard
                    travelerCard
                    ratingCard
                    textCard($app.draft)
                    honestyCard($app.draft)
                    if !app.draft.error.isEmpty {
                        Label(app.draft.error, systemImage: "exclamationmark.circle.fill")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("err")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.bg)
            .navigationTitle("New review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: submit) {
                    Label("Check and post", systemImage: "checkmark.seal.fill").font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .padding(.horizontal, 16).padding(.bottom, 8)
                .sensoryFeedback(.error, trigger: app.draft.error) { _, new in !new.isEmpty }
            }
            .sheet(isPresented: $choosingPlace) { PlacePicker(selection: $app.draft.placeId) }
            .overlay { if let checkStep { CheckingOverlay(step: checkStep, place: app.draft.placeId.map(SampleData.place)) } }
        }
        .interactiveDismissDisabled(checkStep != nil)
        .onChange(of: pick) { _, item in
            guard let item else { return }
            loadingClip = true
            Task {
                let movie = try? await item.loadTransferable(type: PickedMovie.self)
                app.draft.videoURL = movie?.url
                loadingClip = false
            }
        }
    }

    private func submit() {
        focus = nil
        guard app.validateDraft() else { return }
        Task {
            for i in 0...3 {
                withAnimation(.spring) { checkStep = i }
                try? await Task.sleep(for: .seconds(0.65))
            }
            withAnimation(.spring) { checkStep = 4 }
            try? await Task.sleep(for: .seconds(0.5))
            app.publishDraft()
            checkStep = nil
        }
    }

    // MARK: cards

    private var mediaCard: some View {
        let d = app.draft
        let place = d.placeId.map(SampleData.place)
        return ZStack {
            if let url = d.videoURL {
                ClipView(scene: place?.scene ?? .beach, url: url, live: true)
            } else if let place {
                ClipView(scene: place.scene, url: place.clipURL, live: true)
            } else {
                Theme.ink
            }
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            VStack(spacing: 10) {
                Spacer()
                if d.videoURL == nil && place == nil {
                    Image(systemName: "video.badge.plus").font(.system(size: 40, weight: .semibold))
                    Text("Pick a clip you filmed there").font(.headline)
                }
                HStack(spacing: 8) {
                    if loadingClip { ProgressView().tint(.white) }
                    PhotosPicker(selection: $pick, matching: .videos) {
                        Label(d.videoURL == nil ? "Choose from library" : "Change clip", systemImage: "photo.on.rectangle")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                    }
                    .glassEffect(.regular.interactive(), in: Capsule())
                }
                Text(d.videoURL == nil ? (place == nil ? "Or skip to use a sample clip" : "Sample clip · 0:24") : "Your clip · location and time read from the file")
                    .font(.caption.weight(.medium)).opacity(0.85)
            }
            .foregroundStyle(.white)
            .padding(16)
        }
        .frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var placeCard: some View {
        Button { choosingPlace = true } label: {
            HStack(spacing: 12) {
                if let id = app.draft.placeId {
                    let p = SampleData.place(id)
                    ClipView(scene: p.scene, url: p.clipURL).frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(p.name).font(.headline)
                        Text(p.city).font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    Image(systemName: "mappin.and.ellipse").font(.title3).foregroundStyle(Theme.ink)
                        .frame(width: 46, height: 46).background(Theme.ink.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Where did you film this?").font(.headline)
                        Text("Tag the place").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(14).surface()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var travelerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What kind of trip was it?").font(.subheadline.weight(.bold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Profile.travelerTypes) { t in
                    let on = app.draft.profile == t
                    Button { withAnimation(.snappy) { app.draft.profile = t } } label: {
                        VStack(spacing: 6) {
                            Image(systemName: t.icon).font(.system(size: 20, weight: .semibold))
                            Text(t.label).font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .foregroundStyle(on ? .white : .primary)
                        .background(on ? Theme.ink : Theme.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .padding(16).surface()
        .sensoryFeedback(.selection, trigger: app.draft.profile)
    }

    private var ratingCard: some View {
        let r = app.draft.rating
        return VStack(spacing: 10) {
            HStack {
                Text("Your rating").font(.subheadline.weight(.bold))
                Spacer()
                Text(ratingWords[r]).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
            }
            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { n in
                    Button { withAnimation(.spring(duration: 0.3, bounce: 0.5)) { app.draft.rating = n } } label: {
                        Image(systemName: n <= r ? "star.fill" : "star")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(n <= r ? Theme.star : Theme.line)
                            .scaleEffect(n == r ? 1.15 : 1)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(n) stars")
                    .accessibilityAddTraits(n == r ? .isSelected : [])
                }
            }
        }
        .padding(16).surface()
        .sensoryFeedback(.selection, trigger: r)
    }

    private func textCard(_ d: Binding<PostDraft>) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            field("hand.thumbsup.fill", Theme.verified, "Best thing", "The onsen bath after a long day.", d.best, .best, 1...2)
            Divider().overlay(Theme.line)
            field("hand.thumbsdown.fill", Theme.warm, "Least favorite thing", "Thin walls. We heard the next room.", d.least, .least, 1...2)
            Text("The honest part. It's what other travelers trust most.").font(.caption).foregroundStyle(.secondary)
            Divider().overlay(Theme.line)
            VStack(alignment: .leading, spacing: 6) {
                Text("What was it like?").font(.subheadline.weight(.bold))
                TextField("Four of us in one room, five minutes from the temple.", text: d.caption, axis: .vertical)
                    .lineLimit(3...6).focused($focus, equals: .caption)
                Text("\(d.wrappedValue.caption.count)/280").font(.caption2).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(16).surface()
    }

    private func field(_ icon: String, _ tint: Color, _ title: String, _ prompt: String, _ text: Binding<String>, _ f: Field, _ lines: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.subheadline.weight(.bold)).foregroundStyle(.primary, tint)
            TextField(prompt, text: text, axis: .vertical).lineLimit(lines).focused($focus, equals: f)
        }
    }

    private func honestyCard(_ d: Binding<PostDraft>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: d.notPaid) {
                Label {
                    Text("No hotel, tour or brand paid me for this").font(.subheadline.weight(.bold))
                } icon: {
                    Image(systemName: "checkmark.shield.fill").foregroundStyle(Theme.verified)
                }
            }
            Label("Every reviewer gets $15 off their next OnSite booking, the same at any rating. We show that on your review.", systemImage: "gift.fill")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16).surface()
    }
}

private struct PlacePicker: View {
    @Binding var selection: String?
    @Environment(\.dismiss) private var dismiss
    @State private var q = ""
    var body: some View {
        NavigationStack {
            List(SampleData.places.filter { q.isEmpty || "\($0.name) \($0.city)".localizedCaseInsensitiveContains(q) }) { p in
                Button { selection = p.id; dismiss() } label: {
                    HStack(spacing: 12) {
                        ClipView(scene: p.scene, url: p.clipURL).frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading) {
                            Text(p.name).font(.headline)
                            Label(p.city, systemImage: p.typeIcon).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if selection == p.id { Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(.tint) }
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search places")
            .navigationTitle("Where was this?").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close", systemImage: "xmark") { dismiss() } } }
        }
    }
}

private struct CheckingOverlay: View {
    let step: Int
    let place: Place?
    var body: some View {
        let steps = ["Reading where the clip was filmed", "Matched to \(place?.name ?? "the place"), 12 m away",
                     "Capture time checked, today", "No paid content confirmed"]
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 44)).foregroundStyle(Theme.verified)
                        .symbolEffect(.bounce, value: step == 4)
                    Spacer()
                }
                Text(step == 4 ? "Looks good" : "Checking your video").font(.title2.weight(.bold))
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        ZStack {
                            if i < step { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.verified) }
                            else if i == step { ProgressView() }
                            else { Image(systemName: "circle").foregroundStyle(.tertiary) }
                        }
                        .font(.title3).frame(width: 26)
                        Text(steps[i]).font(.subheadline.weight(i <= step ? .semibold : .regular))
                            .foregroundStyle(i <= step ? .primary : .secondary)
                    }
                }
                Text("Simulated in this demo. OnSite is built to read a clip's location and capture time before it goes live.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .padding(24)
        }
        .transition(.opacity)
    }
}
