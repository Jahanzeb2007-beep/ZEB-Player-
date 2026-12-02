# What runs by itself in the background (no user action)

Decision of the owner: the advanced features are ON and work silently; the user only sees the normal
music player. This is what that means in code:

| Feature | Behaviour |
|---|---|
| Acoustic DNA (BPM, energy, mood) | Computed automatically ~4 s after a song starts, for that song and the next 3 queued songs (only the playing song when Battery saver / low RAM / hot / low battery). Never changes sound, queue order or engine. |
| Lossless spectrum check | Run automatically for the playing song. |
| Waveform | Extracted for every song that plays (bar count adapts to the hardware tier). |
| HyperCore settings + hardware tier | Default ON (contour 45, sub-harmonic 35, vocal pocket 25, soft-knee limiter ON, adaptive zero-jank UI ON); configured into the native library on start. |
| Crossfade | Default ON, 4 s; skips consecutive songs of the same album; degrades to gapless by itself on low RAM / Battery saver. |
| Headphone auto-pause | ON. Auto-resume on reconnect is now ON too, and only resumes a song the app itself paused. |
| Android Auto / widgets / lock screen / Bluetooth buttons | Library snapshot is synced after every scan; MediaSession is always active. Widgets appear when the user adds them from the launcher. |
| Library rescan | Automatic when Android's MediaStore changes. |
| Battery saver | Never switches a feature off; only makes it lighter. |

## Deliberately NOT forced on (they would hurt the user)
* Sound-changing switches stay off until the user wants them: mono, swap channels, denoise, trim
  silence, night auto-level, reverb, pitch shift. Turning them on for everybody would change every song.
* **ReplayGain auto-scan stays user-started.** Any non-zero ReplayGain makes `AudioFx.active` true,
  which sends the song to the software engine (ffmpeg/mpv) instead of Media3 hardware decoding. Doing that
  silently for the whole library would cost battery. Tags already in the files are still used.
* **Internet radio keeps its opt-in switch.** ZEB Player promises "internet only for streams you start
  yourself". A stream only opens when the user pastes a URL, but the switch is the privacy proof.
  To force it on, change `_internetRadioOptIn` in `music_network_gateway.dart` (one line).
