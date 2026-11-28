# Part 3 - what is real and what is not

## Auto engine (no engine picker anywhere)
Analyze (MediaExtractor/MediaCodecList) -> ordered engine list -> play -> if the engine
fails to start, or the picture stalls for ~5 s, move silently to the next one. The first
engine that plays 4+ seconds is remembered per video (`auto:<uri>`); engines that failed
are remembered too (`autobad:<uri>`). Settings > Player > Reset clears this.
Audio Studio effects need libmpv, so when they are on, Auto picks FFmpeg/mpv.

## Engines
| Engine | State in this ZIP |
|--------|------------------|
| Media3 (ExoPlayer) | working (from Part 2) |
| libVLC | working (from Part 2) |
| FFmpeg (media_kit, libmpv, hardware decode) | working (from Part 2) |
| mpv profile (media_kit, software decode + gpu-hq) | new, same library as FFmpeg |
| Android MediaPlayer | working (from Part 2) |
| IjkPlayer | wired by reflection; library pulled from Maven in CI; skipped on 16 KB devices |
| Vitamio | wired by reflection; needs your `third_party/vitamio/vitamio.aar` |
| GStreamer | slot only; native module is Part 3b |

## Clip export (Option A)
Media3 Transformer: trim -> 1080x1920 (Fill = crop sides, Fit = bars) -> H.264/AAC.
Loudness measured (BS.1770-style) then gain + soft limiter toward -14 LUFS.
FPS: 60 if source >= 50 FPS, else 30; frames are only dropped, never invented, so a
24/25 FPS film keeps its own rate. The picture is not colour-graded. Saved through the
folder the user picks (no storage permission). MediaRecorder is not used: it records
camera/screen, it cannot trim files. Exact constant 30 FPS for 24 FPS sources needs
FFmpeg; the old ffmpeg-kit was retired, so that is Part 3b.

## Not done yet
Notification media buttons, Dual Subtitles, UI strings in Urdu/Hindi for new screens.
Nothing here was compiled or run in my environment: build it on GitHub and test.
