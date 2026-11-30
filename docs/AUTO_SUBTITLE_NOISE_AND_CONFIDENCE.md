# ZEB Player — ASR Noise Reduction and Transcript Quality Filter

This overlay adds two conservative processing stages to the existing multilingual Whisper/sherpa-onnx subtitle pipeline.

## Noise reduction

`AutoSubtitleAudioEnhancer` processes the temporary 16 kHz mono PCM samples used only for recognition. It applies:

- an 85 Hz high-pass stage to reduce DC/low-frequency rumble;
- a 7.2 kHz low-pass stage to reduce high-frequency hiss;
- a 20 ms adaptive level gate based on the quietest 20% of frames, with a non-zero attenuation floor and smoothed attack/release;
- bounded gain normalization before ASR.

This is lightweight signal conditioning, **not neural noise cancellation or source separation**. It can attenuate quiet consonants in very noisy material. Compare original vs enhanced audio on representative clips before release.

## Confidence filtering

The installed `sherpa_onnx` result path in this project reads `getResult(stream).text`; it does not expose calibrated word-level probabilities in the current implementation. Therefore this patch adds a conservative **segment-level heuristic quality filter**, using speech-frame ratio, a rough level contrast estimate, transcript length, and repetition checks. Its 0..1 score is a heuristic quality indicator, **not a probability that words are correct**. It cannot selectively remove individual uncertain words.

The filter may reject real short utterances or retain plausible-looking errors. Review generated captions and tune thresholds with Urdu, Bengali, English and noisy sample videos. No system can guarantee superiority to MX Player without a controlled benchmark.

## Apply

Extract this ZIP at the project root after applying the existing `ZEB-Player-Final-Remaining-Auto-Subtitle-Code.zip` patch. It replaces:

- `lib/features/player/auto_subtitle_generator.dart`

and adds:

- `lib/features/player/auto_subtitle_audio_enhancer.dart`
- `test/auto_subtitle_audio_enhancer_test.dart`

Then run:

```bash
python3 tool/prepare_android.py
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --target-platform android-arm,android-arm64
```

The patch does not add a native dependency or require FFmpeg. It changes only the audio samples sent to ASR, not the sound played to the user.
