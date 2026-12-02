# CLAUDE.md — guide for coding agents

Read this before changing OnSite. Human-facing overview is in [README.md](README.md).

## What this is

A SwiftUI demo app (iOS 26+, Swift 5 mode, no third-party packages) used for product demos. All data is local sample data; there is no backend. Priorities: **looks premium, every button works, nothing crashes during a live demo.**

## Build and run

- The Xcode project is **generated**. Edit `project.yml`, never `OnSite.xcodeproj/project.pbxproj` by hand. After adding/removing/renaming files run `xcodegen generate`.
- Build: `xcodebuild -project OnSite.xcodeproj -scheme OnSite -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath build build`
- Run on an **iOS 26+ simulator** (e.g. iPhone 17 Pro). Older runtimes won't launch it (Liquid Glass APIs).
- `build/` is git-ignored. Always build after changes and fix all errors before finishing.

## Architecture

- **One state object**: `AppState` (`@MainActor @Observable`) injected with `.environment(app)`; views read it with `@Environment(AppState.self) private var app`. Put business logic here, not in views.
- **Navigation**: native `TabView` with the iOS 18+ `Tab` API (gets the Liquid Glass tab bar for free). Each tab has its own `NavigationStack` bound to `feedPath` / `searchPath` / `savedPath`. Push with `app.open(placeId)` or `app.push(route)`; it picks the current tab's stack. Destinations are declared once in `View.routes()` in `OnSiteApp.swift`. To add a screen: add a `Route` case, handle it in `routes()`.
- **Post tab** is a fake tab: selecting it calls `app.openPost()` which presents `PostView` as a full-screen cover. Our tab enum is `AppTab` (named to avoid clashing with SwiftUI's `Tab`).
- **Overlays**: share sheet via `app.sharing = placeId`; toasts via `app.show(ToastModel(...))` (optional action button).
- **Scores**: always go through `app.verdict(placeId)`. It returns the average from the current traveler type, falling back to everyone when that type has no reviews. Keep this rule; it's the product's core idea.

## Data

- `SampleData.swift`: `places` (8) and `rows` → `reviews`. Review tuple order: place id, profile, author, rating, caption, tip, filmed date (ISO `yyyy-MM-dd`), metres from venue, verified visits. Captions: first sentence is the summary shown collapsed (`Fmt.split`).
- User-posted reviews live in `app.userReviews` (in memory; Reset demo clears all state).
- **Clips**: `OnSite/Clips/<placeId>.mp4` and `<placeId>-2.mp4`, bundled as a folder reference. `Place.clips` finds them; `Review.clipURL` alternates between them. To add a place: add a `Place`, reviews, and clips with the matching id. Missing clips fall back to a gradient (`SceneBackground`). Keep clips portrait (540×960 is plenty) and under ~10 MB.

## UI conventions

- Liquid Glass: `.glassEffect(.regular.interactive(), in: Capsule())` for floating controls over video, `.buttonStyle(.glassProminent)` for primary actions, `.buttonStyle(.glass)` for secondary. Group nearby glass with `GlassEffectContainer`.
- Light screens use `Theme.bg` background and `.surface()` cards (22pt continuous corners). Use semantic colors (`.primary`, `.secondary`, `Color(.tertiarySystemFill)`) so dark mode works.
- Accent: read `app.accent.color` (or `.tint`). Stars use `Theme.star`, verified uses `Theme.verified`.
- Video: use `ClipView(scene:url:live:playing:)`. `live: false` shows a cached first-frame still (cheap, use in grids/lists); `live: true` plays a muted looping `AVQueuePlayer`. In pagers, only the visible page should have `playing: true`.
- Images/thumbnails inside fixed frames must not drive layout: `ClipView` puts them in `.overlay` for that reason. Keep that pattern or full-bleed views overflow the screen width.
- Full-bleed screens (feed, reels) read safe-area insets from a `GeometryReader` and then `.ignoresSafeArea()`; pad bottom content by `insets.bottom` so it clears the floating tab bar.
- Every icon-only button needs `.accessibilityLabel`. Selected toggles get `.accessibilityAddTraits(.isSelected)`. Add `.sensoryFeedback` for saves/selections.

## Gotchas

- `.preferredColorScheme` set in `FeedView` switches the whole window to dark while the feed is showing; sheets/covers opened from it inherit dark.
- `ScrollView` paging uses `.scrollPosition(id:)` with review ids; changing the traveler filter resets `feedPosition`.
- Don't commit `build/`, DerivedData or `xcuserdata` (already ignored).
- Sample content must stay clearly fictional; keep the Pexels attribution in the README if clips change.

## Before you finish a change

1. `xcodegen generate` if files changed.
2. Build with zero errors.
3. Launch on an iOS 26 simulator and click through the screen you touched (feed → place → save → Saved → compare → choose; Post → check & post).
4. Update this file if you change architecture or conventions.
