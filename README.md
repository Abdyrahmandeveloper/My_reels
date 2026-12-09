# My Reels

A local-first **Reels/TikTok-style player for the videos already on your phone**.
My Reels reads your device gallery, turns every album into a folder, and plays
the clips full-screen with a fast vertical feed — no upload, no account, no
network. Likes, saves, tags, folders and watch history stay on the device.

![Flutter](https://img.shields.io/badge/Flutter-3.41.4-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.11.1-0175C2?logo=dart)
![Platform](https://img.shields.io/badge/Android-API%2021%2B-3DDC84?logo=android)
![License](https://img.shields.io/badge/license-MIT%20OR%20Apache--2.0-blue)

---

## Highlights

- **Vertical Reels feed** — one clip per page with a fast spring snap,
  letterboxed so the whole frame is always visible (nothing is cropped or
  zoomed), instant pause/resume on tap and press-and-hold for 2× speed.
- **Landscape player** — rotate to landscape for letterboxed playback with
  YouTube-style double-tap seeking (10 s back / forward).
- **Folder stories** — Instagram-style stories built from the newest clips of
  every album, with per-folder progress and a “next folder” swipe.
- **Preloaded playback** — the next two clips (and the previous one) are
  initialized ahead of time, so swiping never lands on a black frame.
- **One player at a time** — every play request goes through a playback
  coordinator: leaving the Reels tab, pushing a full-screen route or opening a
  different screen stops the current clip immediately, so audio never keeps
  playing behind another screen.
- **Tags that actually work** — add `#hashtags` to a clip from the Reels
  metadata row, then find that clip by typing the tag (with or without `#`).
- **Recent searches** — the last eight queries are kept on device and shown as
  one-tap chips on the Search tab.
- **Smart collections** — auto-generated groups such as *Long videos*,
  *Vertical videos*, *This week* and *Never watched*.
- **Saved clips** with scopes: all saved + liked, bookmarked only, liked only.
  Tapping a card opens that scope as a reel, “Play All” plays it, and tapping
  the Reels tab always returns to the full library feed.
- **Storage cleanup** — biggest clips, duplicates and clips not watched in 30
  days, with safe removal from My Reels and optional deletion from the device.
- **Everything persists** — likes, saves, tags, renames, hidden clips, mute
  state, feed folder selection and settings survive an app restart.

## Tech stack

| Layer | Choice |
| --- | --- |
| UI | Flutter (Material 3), custom Reel Vault design tokens |
| State | Riverpod 2 (`Notifier` / `NotifierProvider`) |
| Device gallery | `photo_manager` |
| Playback | `video_player` |
| Persistence | `shared_preferences` behind a synchronous `LocalStore` |
| Sharing | `share_plus` |
| Icons/fonts | Material Symbols, Alatsi, Instrument Sans, Spline Sans Mono |

## Screens

| Tab | What it does |
| --- | --- |
| **Reels** | The main vertical feed, folder/collection filter in the header |
| **Home** | Story rail, “My Reels” cards and folder shortcuts |
| **Search** | Grid of clips with folder filters, tag search and recent searches |
| **Saved** | Saved/liked scopes with “Play All” and reel-opening cards |
| **Folders** | Album grid, smart collections, folder profiles |

Additional full-screen surfaces: folder profile, story viewer, landscape reel
player, activity feed, storage cleanup and settings.

## Getting started

### Requirements

- Flutter **3.41.4** (stable) with Dart **3.11.1**
- JDK **17** and Android SDK **36** (compile SDK / build tools) with NDK
  `27.0.12077973` for Android builds
- A physical Android device is recommended; the desktop build falls back to a
  bundled demo library

### Run

```bash
flutter pub get
flutter run                # debug build on the attached device
flutter run --release      # release build with real gallery access
```

On first launch the app asks for video access only (`READ_MEDIA_VIDEO`, or
`READ_EXTERNAL_STORAGE` on Android 12 and older). Grant it, and the gallery is
scanned into folders. On desktop/tests the demo library in `assets/images/` is
used instead, so the UI can be explored without a device.

### Live preview on this computer (no device needed)

The UI can be rendered on this machine at phone size and captured as PNGs, which
is how the layout is checked without an emulator:

```bash
./tool/preview.sh            # writes build/preview/01_reels_feed.png etc.
```

`test/preview_test.dart` pumps `MyReelsApp` in a 430×884 viewport, loads the
bundled fonts, drives a single tap (so the paused badge shows the resume glyph)
and captures the Reels, Home and Saved screens. Open the PNGs in any viewer or
the Preview panel to inspect the layout. Video playback itself still needs a
device/emulator (the desktop build shows posters only).

### Android emulator on this machine

```bash
# Install once (needs ~2 GB free and a working network):
sdkmanager "platform-tools" "emulator" \
  "system-images;android-34;google_apis;x86_64"
avdmanager create avd -n myreels -k "system-images;android-34;google_apis;x86_64"
flutter emulators --launch myreels
flutter run
```

Notes:
- This machine's default DNS rewrites `repo.maven.apache.org` and
  `plugins.gradle.org` to `127.0.0.1`, so Gradle cannot resolve them. Point
  Maven Central / the plugin portal at a mirror (e.g. `maven.aliyun.com`) via
  `~/.gradle/init.d/*.gradle`, or fix DNS, before building on Android.
- `flutter.ndkVersion` is `28.2.13676358`; the SDK's `28.2.13676358` and
  `27.3.13750724` directories are empty here. Install a complete NDK (or pin
  `ndkVersion` in `android/app/build.gradle.kts` to an installed one) before
  the native build can run.

### Build a release APK

```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

> Release builds are currently signed with the debug key so the APK can be
> sideloaded. Add a keystore and `key.properties` before publishing to Google
> Play.

## Gestures

**Reels feed**

| Gesture | Action |
| --- | --- |
| Tap | Pause instantly (resume badge) / tap again to resume |
| Swipe up / down | Next / previous clip with a stiff spring snap |
| Press and hold the right rail | Play at 2× while held |
| Fullscreen icon | Open the landscape player |

**Landscape player**

| Gesture | Action |
| --- | --- |
| Tap | Show/hide the controls |
| Double tap left half | Rewind 10 seconds (`-10s` badge) |
| Double tap right half | Jump forward 10 seconds (`+10s` badge) |

The seek target is clamped to the clip, so it never skips past the start or
end.

**Story viewer**

| Gesture | Action |
| --- | --- |
| Tap right / left | Next / previous clip |
| Press and hold | Pause the story |
| Swipe right | Skip the rest of the folder, open the **next folder** |
| Swipe left | Open the **previous folder** (does nothing at the first one) |

## Project structure

```
lib/
├── app.dart                  # MaterialApp, theme, tab shell
├── main.dart                 # LocalStore init + ProviderScope
├── core/
│   ├── icons/                # Material Symbols constants
│   ├── navigation/           # tab state + route observer
│   ├── storage/              # LocalStore (SharedPreferences JSON cache)
│   └── widgets/              # sheets, switches, press animations
├── features/
│   ├── library/              # scan, gallery models, player, interactions
│   ├── reels_feed/           # vertical feed, clip page, landscape player
│   ├── story_viewer/         # folder stories + navigation
│   ├── search/               # grid, filters, tag + recent search
│   ├── saved_clips/          # saved scopes
│   ├── folders/              # album grid and folder profiles
│   ├── smart_collections/    # automatic collections
│   ├── storage/              # cleanup tools
│   ├── video_actions/        # share, tag, rename, delete sheets
│   ├── activity/             # like/save/tag history
│   └── settings/             # playback and library settings
├── theme/                    # design tokens and typography
└── test/                     # widget + unit tests
```

## Data & persistence

`LocalStore` wraps `shared_preferences` with an in-memory cache, so notifiers
can read persisted state synchronously in `build()` and every write is also
available immediately. Values are stored as JSON under the `my_reels.` prefix:

| Key | Contents |
| --- | --- |
| `interactions.liked` / `saved` / `muted` / `hidden` | Video id sets |
| `interactions.renamed` | Video id → display name |
| `interactions.tags` | Video id → list of hashtags |
| `library.prefs.*` | Hidden folders and feed folder selection |
| `settings.*` | Start muted, auto-loop, feed order, etc. |
| `watch.history` | Last watched time and play counts |
| `search.recent` | Last eight search queries |

Nothing leaves the device. Removing a clip from My Reels only hides it in the
app; deleting it from storage is a separate, confirmed action in the cleanup
screen.

## Testing & CI

```bash
flutter analyze     # must stay clean
flutter test        # widget test + search/recent-search unit tests
```

GitHub Actions (`.github/workflows/android-apk.yml`) runs analyze, tests and a
release APK build on every push to `main`/`master`, uploads the APK plus a
SHA-256 checksum as an artifact for 14 days, and can also be dispatched
manually from the Actions tab.

## Roadmap

- [ ] Trim / crop / rotate clips before sharing
- [ ] Resume playback where the last session stopped
- [ ] Tag browser screen (all clips for a tag, rename/remove a tag)
- [ ] Folder skipping directly in the Reels feed
- [ ] Turkish localization
- [ ] Unit tests for smart collections, saved scopes and storage cleanup

## License

My Reels is dual licensed. You may use it under either of these licenses:

- **MIT** — see [LICENSE](LICENSE)
- **Apache License 2.0** — see [LICENSE-APACHE](LICENSE-APACHE)

## Credits

Typefaces: Alatsi, Instrument Sans and Spline Sans Mono (Google Fonts).
Icons: Material Symbols. Both are bundled under their respective open
licenses.

---

Built as a private project. Video files remain the property of their owners;
My Reels only indexes and plays what is already on the device.
