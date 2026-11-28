# Part 3B - own FFmpeg engine, DTS / AC3 / E-AC3 / TrueHD

## What was added
| Item | Where |
|------|-------|
| `zebff` engine = Media3 (hardware video) + ZEB's OWN FFmpeg audio decoders | `ZebFfPlayer.kt`, `tool/build_ffmpeg_ext.sh` |
| Decoders built: AAC, MP3, AC3, E-AC3, DTS (dca), TrueHD, MLP, Vorbis, Opus, FLAC, ALAC, AMR-NB/WB, mu-law, A-law | `tool/build_ffmpeg_ext.sh` |
| Auto engine sends DTS / AC3 / E-AC3 / TrueHD films to `zebff` first, then media_kit (FFmpeg), mpv, libVLC | `lib/engines/auto_engine.dart` |
| "Silent film" guard: audio track present but undecodable = engine error, Auto moves on | `ZebFfPlayer.kt` |
| CI: builds the FFmpeg module, staged fallback (without FFmpeg module, then without all extras) | `.github/workflows/android-build.yml` |

## Why not NextLib / NextPlayer
NextLib (the library NextPlayer uses for FFmpeg) and NextPlayer itself are GPL-3.0.
Using them would force ZEB Player's source code to be published. They are NOT used.
ZEB builds FFmpeg itself from source, LGPL only (`--disable-gpl --disable-nonfree`).
The build script stops if the generated FFmpeg config says GPL or non-free is on.

## What is real and what is not
* Video in `zebff` is decoded by the phone's hardware (MediaCodec). If the phone has no
  decoder for a video codec, `zebff` reports an error and Auto moves to libVLC / FFmpeg (media_kit).
* A full FFmpeg VIDEO decoder engine (own C++ player) is NOT in this ZIP. See the owner's decision list.
* media_kit's libmpv already plays DTS/AC3 (it has FFmpeg inside), so those films play even if
  `zebff` fails to build; `zebff` mainly adds the low-battery hardware-video path.
* Nothing here was compiled or run in the author's environment. First build must be checked on GitHub:
  if "Build ZEB FFmpeg decoders" shows a yellow warning, the app is still built without `zebff`.
* Media3 is pinned to 1.8.0 for the FFmpeg module. If the Flutter video plugin pulls a newer
  Media3 at run time and the engine crashes, send the log: the pin can be changed in one place.
