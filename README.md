# OnSite

**Travel reviews you can trust, because they were filmed on site.**
OnSite is a TikTok-style iOS app where travelers post short videos of hotels, restaurants and excursions. Each video is checked against where and when it was filmed, and scores are shown *for travelers like you* (families, budget, solo, couples).

> Prototype for Team 5, Texas Product Catalyst. All places and reviewers are fictional, the on-site check is simulated, and the clips are free stock footage from [Pexels](https://www.pexels.com/license/), not filmed by these reviewers.

## Run it

Requirements: **Xcode 26+**, **iOS 26+** (simulator or device), [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
xcodegen generate
```

```bash
open OnSite.xcodeproj
```

Pick an iOS 26 simulator (e.g. iPhone 17 Pro) and press Run. To run on a phone, set your team under *Signing & Capabilities*.

Command-line build:

```bash
xcodebuild -project OnSite.xcodeproj -scheme OnSite -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath build build
```

## What's in the demo

| Screen | What it does |
| --- | --- |
| **Home feed** | Full-screen vertical video pager. Glass chips filter by traveler type. Right rail: score, Save, Share, place disc. Double-tap to save. "more" expands caption and "Know before you go" tip. |
| **Place page** | Hero video, score from people like you, tip card, ratings by traveler type, 3-column video grid that opens a swipeable full-screen player. Save / Review buttons. |
| **Explore** (search tab) | Category chips, destination carousel, "Top rated for you" grid, live search results. |
| **Post** | Pick a clip from Photos (or use a sample), tag the place, traveler type, star rating, review, tip, "not paid" toggle. "Check & post" runs a simulated verification, then the review appears on the place page and feed. |
| **Saved** | Shortlist grid. Select two to compare side by side, then choose one and record confidence (1–5). |
| **Share** | Group-chat message preview plus the real iOS share sheet. |

Demo settings (accent color, **Reset demo**) are behind the slider button on the top right of the feed. All state is in memory; relaunching resets everything except the accent.

## Project layout

```
project.yml            XcodeGen spec (source of truth for the Xcode project)
OnSite/
  OnSiteApp.swift      App entry, RootView (TabView + routes), toast, share sheet
  AppState.swift       @Observable app state: filters, navigation paths, shortlist, posting
  Models.swift         Profile, Place, Review, Verdict, Route, AppTab, formatting helpers
  SampleData.swift     The 8 places and 44 sample reviews
  Theme.swift          Colors, shared components (Avatar, StarRow, ScorePill…), video player, thumbnails
  FeedView.swift       Home feed, ReelPager, ClipCard
  PlaceView.swift      Place page, VideoTile, ReelSheet
  SearchView.swift     Explore tab
  PostView.swift       Post flow, place picker, verification overlay
  SavedViews.swift     Saved, Compare, Decided
  Clips/               Bundled stock clips: <placeId>.mp4 and <placeId>-2.mp4
```

## Working on it with an AI agent

See [CLAUDE.md](CLAUDE.md) for architecture notes, conventions and gotchas written for coding agents (Claude Code and similar). Point your agent at it first.
