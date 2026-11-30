# Advanced Video (Settings > Advanced)

Five live picture tools, all OFF by default:
Smart Sharpen, Video Enhance, Video Denoise, Video Debanding, Gamma & Color Temperature.

## Flow
1. Settings > **Advanced**.
2. First time: Allow screen. Allow unlocks the tools (stored in `zeb_adv_video_allowed_v1`).
   No Android permission is needed; the filters run inside the player.
3. Advanced screen: one ON/OFF switch per tool, plus a master switch.
4. Player menu > **Advanced Video**: quick switches and a fine-tune button per tool
   (Gamma & Color also has Before/After and a per-video profile).

## Engine handling
The user never sees engine names. Only the media_kit/libmpv engine can run these filters.
On any other engine a tool is skipped silently and playback is unchanged.

## Performance
- Nothing is loaded or applied until Allow is tapped.
- No mpv command is sent while every tool is OFF.
- Rapid slider changes are coalesced into at most one extra filter rebuild.
- Filter order: Denoise > Deband > Enhance > Gamma/Color > Sharpen.

## Known overlap
Video Enhance has its own sharpness slider; with Smart Sharpen also ON the picture is sharpened twice.
