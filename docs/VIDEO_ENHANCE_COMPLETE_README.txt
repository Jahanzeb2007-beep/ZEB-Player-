ZEB PLAYER — COMPLETE VIDEO ENHANCE PATCH (P1–P4)

This ZIP contains the full project merged with the previously delivered Smart Sharpen (P1), Video Denoise (P2), Video Debanding (P3), and the final Gamma & Color Temperature / per-video profiles / Before-After comparison (P4).

Install: Extract this ZIP as the project folder, or replace your current project with this merged project. Do not copy only the new P4 directory: player_engine.dart and player_screen.dart are integrated versions containing all four features.

Menu features:
- Advanced Smart Sharpen
- Video Denoise
- Video Debanding
- Gamma & Color Temperature

Supported playback engine: media_kit/libmpv only for live filters. Media3, libVLC and native engines show unsupported status instead of pretending filters are active.

Profiles: Gamma/temperature settings are stored locally per video URI. Other three filter settings retain their existing shared preferences behavior.

Filter order: Denoise -> Deband -> Gamma/Color Balance -> Sharpen.
Before/After turns all ZEB-owned picture filters off temporarily, then restores them when switched back.

IMPORTANT: This ZIP has not been built or tested on a physical Android device in this environment. Run `flutter pub get`, `flutter analyze`, then build and test on device. In particular verify your packaged mpv build supports FFmpeg lavfi `eq` and `colorbalance` filters.
