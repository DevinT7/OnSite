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
    enum Field { case caption, tip }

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
                    Label("Check & post", systemImage: "checkmark.seal.fill").font(.headline)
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
                LinearGradient(colors: [app.accent.color.opacity(0.9), app.accent.color.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            VStack(spacing: 10) {
                Spacer()
                if d.videoURL == nil && place == nil {
                    Image(systemName: "video.badge.plus").font(.system(size: 40, weight: .semibold))
                    Text("Add the clip you filmed").font(.headline)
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
                Text(d.videoURL == nil ? (place == nil ? "Or skip to use a sample clip" : "Sample clip · 0:24") : "Your clip · location & time read from file")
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
                    Image(systemName: "mappin.and.ellipse").font(.title3).foregroundStyle(app.accent.color)
                        .frame(width: 46, height: 46).background(app.accent.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
            Text("You traveled as").font(.subheadline.weight(.bold))
            HStack(spacing: 8) {
                ForEach(Profile.travelerTypes) { t in
                    let on = app.draft.profile == t
                    Button { withAnimation(.snappy) { app.draft.profile = t } } label: {
                        VStack(spacing: 6) {
                            Image(systemName: t.icon).font(.system(size: 20, weight: .semibold))
                            Text(t.label).font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .foregroundStyle(on ? app.accent.color : .primary)
                        .background(on ? app.accent.color.opacity(0.12) : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? app.accent.color : .clear, lineWidth: 1.5))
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
                Text(ratingWords[r]).font(.subheadline.weight(.semibold)).foregroundStyle(app.accent.color)
                    .contentTransition(.numericText())
            }
            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { n in
                    Button { withAnimation(.spring(duration: 0.3, bounce: 0.5)) { app.draft.rating = n } } label: {
                        Image(systemName: n <= r ? "star.fill" : "star")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(n <= r ? Theme.star : Color(.tertiaryLabel))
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
            VStack(alignment: .leading, spacing: 6) {
                Text("What was it like?").font(.subheadline.weight(.bold))
                TextField("Rooms were quiet, the pool was smaller than the photos.", text: d.caption, axis: .vertical)
                    .lineLimit(3...6).focused($focus, equals: .caption)
                Text("\(d.wrappedValue.caption.count)/280").font(.caption2).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Label("Know before you go", systemImage: "lightbulb.fill").font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary, Theme.star)
                Text("The one honest heads-up other travelers look for.").font(.caption).foregroundStyle(.secondary)
                TextField("Breakfast isn't included and costs $22.", text: d.tip, axis: .vertical)
                    .lineLimit(1...3).focused($focus, equals: .tip)
            }
        }
        .padding(16).surface()
    }

    private func honestyCard(_ d: Binding<PostDraft>) -> some View {
        Toggle(isOn: d.notPaid) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("No one paid for this").font(.subheadline.weight(.bold))
                    Text("I wasn't paid or given this trip for free.").font(.caption).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "checkmark.shield.fill").foregroundStyle(Theme.verified)
            }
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
        let steps = ["Reading where the clip was filmed", "Matched to \(place?.name ?? "the place") · 12 m away",
                     "Capture time checked · today", "No paid content confirmed"]
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 44)).foregroundStyle(Theme.verified)
                        .symbolEffect(.bounce, value: step == 4)
                    Spacer()
                }
                Text(step == 4 ? "Verified on site" : "Checking your clip").font(.title2.weight(.bold))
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
                Text("Simulated for this demo. The app reads the clip's location and capture time before it goes live.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .padding(24)
        }
        .transition(.opacity)
    }
}
