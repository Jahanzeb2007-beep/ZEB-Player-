# ZEB Player — Gamma, Color Temperature & A/B Comparison (P4)

This patch adds the remaining color controls to the existing P1–P3 video enhancement work.

## Included
- Gamma adjustment (0.50–2.00, default 1.00).
- Approximate warm/cool color temperature (2500K–7500K, default 6500K).
- Live ON/OFF while playback continues.
- A separate locally stored profile for each video URI (up to 200 profiles).
- Before/After switch: temporarily removes all ZEB-owned video filters, then restores the current settings.
- One player menu entry: **Gamma & Color Temperature**.

## Engine support
The implementation uses the existing media_kit/libmpv `vf` pipeline and FFmpeg `lavfi` filters. The existing engine capability flag is false by default and true only for `_MediaKit`; Media3, libVLC, and native engines report unsupported and the panel disables controls.

## Filter order
Denoise → Deband → Gamma/Color Balance → Smart Sharpen.

## Notes / limitations
- Color temperature is an approximate RGB balance tint, not an ICC display calibration.
- Before/After comparison bypasses all ZEB-owned video filters; it does not alter subtitle, audio, or decoder settings.
- Profiles are local to this app installation and keyed by the video URI. If Android changes a document URI, it is treated as a different video profile.
- This is not AI upscaling or HDR reconstruction.
- Build and device runtime testing are still required. Verify mpv build includes FFmpeg `eq` and `colorbalance` lavfi filters.
