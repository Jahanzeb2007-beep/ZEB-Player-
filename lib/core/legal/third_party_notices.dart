import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Registers the notices for the native libraries (FFmpeg, libVLC, libmpv, ...) so they
/// show up in Flutter's standard licence page. LGPL needs these credits inside the app.
/// Call [registerNativeNotices] once at start-up. This is a technical notice, not legal advice.
void registerNativeNotices() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['FFmpeg (libavcodec, libavformat, libavutil, ...)'],
        'FFmpeg is licensed under the GNU Lesser General Public License, version 2.1 or later (LGPL-2.1+).\n'
        'ZEB Player uses an LGPL-only build of FFmpeg (no GPL, no non-free parts), linked as separate '
        'shared libraries (.so files) that you can replace. Source code and licence text: https://ffmpeg.org\n'
        'ZEB Player\'s own code is not part of FFmpeg.');
    yield const LicenseEntryWithLineBreaks(['libVLC (VideoLAN)'],
        'libVLC is licensed under the GNU Lesser General Public License, version 2.1 or later.\n'
        'It is used as a separate shared library. Source code and licence text: https://www.videolan.org');
    yield const LicenseEntryWithLineBreaks(['libmpv (via media_kit)'],
        'libmpv is used through the media_kit package in its LGPL configuration. '
        'Source code and licence text: https://mpv.io  and  https://github.com/media-kit/media-kit');
    yield const LicenseEntryWithLineBreaks(['Whisper tiny (OpenAI) via sherpa-onnx'],
        'The offline subtitle speech model is OpenAI Whisper tiny (MIT License), converted to ONNX by the '
        'sherpa-onnx project (Apache License 2.0). It runs fully on the phone. '
        'https://github.com/openai/whisper  and  https://github.com/k2-fsa/sherpa-onnx');
    yield const LicenseEntryWithLineBreaks(['AndroidX Media3 / ExoPlayer'],
        'Licensed under the Apache License 2.0. https://github.com/androidx/media');
  });
}

/// Settings tile that opens the licence page.
class LicensesTile extends StatelessWidget {
  const LicensesTile({super.key});
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.gavel_outlined),
        title: const Text('Open source licenses'),
        subtitle: const Text('Credits for FFmpeg, libVLC, libmpv, Whisper, Media3 and more'),
        onTap: () => showLicensePage(context: context, applicationName: 'ZEB Player'),
      );
}
