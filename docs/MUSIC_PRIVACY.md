# ZEB Music Module — Privacy & Data Guarantee

## 1. Zero Background Network Calls
- ZEB Music contains **zero ads, zero analytics SDKs, zero crash-reporting uploads, zero online lyrics/artwork scrapers, and zero user accounts**.
- All network-capable actions (Internet Radio URLs, local Wi-Fi Chromecast) pass through `MusicNetworkGateway` (`lib/data/services/music_network_gateway.dart`), which is **OFF by default** and maintains a real in-memory request counter displayed on the **Privacy Proof** screen.
- Because the host app (`com.zeb.player`) declares `android.permission.INTERNET` for user-started network streams, ZEB Music proves behavior via `MusicNetworkGateway` rather than claiming the host APK lacks the permission.

## 2. What Is Stored & Where
All data stays strictly inside the phone's app-private directory (`<app_docs>/zeb_music_state/`) and the host app's local SQLite databases (`LibraryDb` & `UserDb`):
- **Library cache (`library_songs.json` / `MusicTrackMeta`):** Song paths, tags, technical codec info, playability status.
- **Queues (`queues.json` / `MusicQueues`):** Up to 20 named queues and exact playback timestamps for crash recovery.
- **Play logs (`play_logs.json` / `MusicPlayLogs`):** Local mediaKey + timestamp + duration + skipped flag ONLY. **No GPS location, no IP address, no IMEI/device IDs.**
- **Tag History (`tag_history.json` / `TagEditHistory`):** Pre-edit tag snapshots retained for 30 days for Undo, then pruned automatically.
- **EQ Profiles (`eq_profiles.json` / `DeviceEqProfiles`):** Saved band settings keyed by output route / Bluetooth label.

## 3. How Long Data Is Kept & How to Erase It
- Tag history automatically prunes entries older than **30 days**.
- In **Library Tools -> Listening Stats**, tapping **"Erase all my listening data"** immediately wipes `play_logs.json`, play counts, skip counts, and streaks while leaving your audio files untouched.
- Creating a ZIP backup writes only to `<app_docs>/zeb_music_backups/` unless you manually export/share the file.
