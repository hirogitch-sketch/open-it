# OPEN IT

**Modern Offline Music Player (Flutter · Android First · Bilingual EN/MY)**
**OPEN IT — အော့ဖ်လိုင်း တေးဂီတဖွင့်စက်**

- **Package ID:** `com.openit.player` · **Version:** `1.1.0 (Build 8)`
- **Developer:** Hirogitch (`hirogitch@gmail.com` · `t.me/Nezume774`)
- **Theme:** Modern Blue & Dark (default **Electric Blue**) + User-Customizable Theme Engine (presets, custom accent color picker, AMOLED black mode, gradient intensity)
- **Languages:** English (`en`) & Burmese (`my` / မြန်မာ) — instant in-app switching, 100% offline
- **Architecture:** Feature-first Flutter + Riverpod + SQLite (`sqflite`) + SharedPreferences

## Phase Status

- [x] **Phase 0 — Setup & Foundations:** App shell, modern blue & dark custom theme engine, EN/MY localization, SQLite schema, data models, unit tests, GitHub Actions APK CI
- [x] **Phase 1 — Core Local Library & Player (MVP):** Folder scanning, manual file import, metadata/artwork extraction (`audio_metadata_reader`), real `just_audio` playback + `audio_session` focus/unplug handling, drag-reorderable queue, live mini-player, full-screen Now Playing screen, offline EN/MY search, Songs/Albums/Artists/Folders views
- [x] **Phase 2 — Playlists, Library, Search & Bilingual Polish:** Full SQLite playlist CRUD, custom cover images, drag-to-reorder tracks, Add-to-Playlist modal, sorting (`Date Added`, `Title`, `Artist`, `Album`, `Duration`, `Most Played`), Home `Your Playlists` & `Most Played` sections, playlist search filter, custom Hue/Hex color picker in Theme Studio
- [x] **Phase 3 — Background Playback & OS Media Controls:** `audio_service` foreground service (`mediaPlayback`), lock-screen & notification controls, Bluetooth/headset `MediaButtonReceiver`, call interruption/ducking & headphone-unplug auto-pause, `PlaybackSessionStore` resume-on-launch persistence
- [x] **Phase 4 — Synced Lyrics (`.lrc`) & Sleep Timer:** Sidecar `.lrc`/`.txt` auto-discovery, manual import, embedded lyrics fallback, SQLite caching, synced scrolling lyrics with tap-to-seek and ±0.5s timing offset tweak, Burmese UTF-8 support, sleep timer (`15/30/45/60m` + end of song) with 10s fade-out
- [x] **Phase 5 — Equalizer & Crossfade:** `AndroidEqualizer` multi-band EQ via `just_audio` `AudioPipeline`, 7 built-in presets + custom gains persisted offline, fade transitions (0–12s), playback speed (0.5x–2.0x)
- [x] **Phase 6 — Backup, QA & Release (`v1.0.0+7`):** Offline JSON backup/restore for playlists, liked songs, and settings; complete unit tests (`theme`, `l10n`, `formatters`, `playlist_sort`, `session_store`, `lrc_parser`, `eq_preset`, `backup_service`); GitHub Actions Android APK workflow ready

## Build & Run

### Option A: Cloud Build (GitHub Actions — Recommended from Termux)
1. Push this repo to GitHub (`main` branch).
2. Open the **Actions** tab → **Build Android APK (OPEN IT)**.
3. Download `open-it-debug-apk` or `open-it-release-apk` from the workflow artifacts.

### Option B: Local Build (PC with Flutter 3.27+)
```bash
flutter create --org com.openit --project-name open_it --platforms=android,ios /tmp/open_it_skel
cp -rn /tmp/open_it_skel/android/. android/
cp -rn /tmp/open_it_skel/ios/. ios/
cp -f android_overrides/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```
