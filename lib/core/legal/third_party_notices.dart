import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Public page with the libVLC build, its source code and the FFmpeg source and rebuild kit.
/// Must match RELEASE_TAG in tool/libvlc_lgpl_setup.py.
const String kLibrarySourceUrl =
    'https://github.com/Jahanzeb2007-beep/zeb-player-info/releases/tag/libvlc-lgpl-3.7.0-zeb1';

/// Registers the notices for the native libraries (FFmpeg, libVLC, libmpv, ...) so they
/// show up in Flutter's standard licence page, with the full licence texts.
/// Call [registerNativeNotices] once at start-up. This is a technical notice, not legal advice.
void registerNativeNotices() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['FFmpeg (libavcodec, libavformat, libavutil, ...)'],
      'This app uses code of FFmpeg (https://ffmpeg.org), licensed under the GNU Lesser General '
      'Public License (see the "GNU LGPL" entries on this page). FFmpeg is built without GPL and '
      'non-free parts. ZEB Player\'s audio decoders link FFmpeg statically inside libffmpegJNI.so; '
      'the exact source and the means to rebuild that library are at:\n$kLibrarySourceUrl\n'
      'ZEB Player\'s own code is not part of FFmpeg.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['libVLC (VideoLAN)'],
      'This app uses libVLC by VideoLAN, built without GPL components and licensed under the GNU '
      'Lesser General Public License, version 3 or later. It is a separate shared library '
      '(libvlc.so). ZEB\'s change: an empty stand-in for the removed RendererDiscoverer class. '
      'Source code, build scripts and the list of linked libraries:\n$kLibrarySourceUrl',
    );
    yield const LicenseEntryWithLineBreaks(
      ['libVLC (VideoLAN)', 'Libraries inside libVLC'],
      'Portions of this software are copyright (c) The FreeType Project (www.freetype.org). '
      'All rights reserved.\n'
      'This software is based in part on the work of the Independent JPEG Group.\n'
      'Every library linked into libVLC is listed in the LICENSE-AUDIT files at:\n'
      '$kLibrarySourceUrl',
    );
    yield const LicenseEntryWithLineBreaks(
      ['libmpv (via media_kit)'],
      'libmpv is used through the media_kit package in its LGPL configuration. '
      'Source code and build scripts: https://mpv.io  and  '
      'https://github.com/media-kit/libmpv-android-video-build',
    );
    yield const LicenseEntryWithLineBreaks(
      ['AndroidX Media3 / ExoPlayer'],
      'Licensed under the Apache License 2.0. https://github.com/androidx/media',
    );
    yield const LicenseEntryWithLineBreaks(
      ['Google ML Kit (face detection)'],
      'Used for the optional camera eye check. Google\'s ML Kit Terms apply: '
      'https://developers.google.com/ml-kit/terms',
    );
  });

  // Full texts, kept as asset files so they are exactly as published.
  const Map<String, List<String>> texts = <String, List<String>>{
    'assets/licenses/LGPL-2.1.txt': <String>['GNU LGPL 2.1'],
    'assets/licenses/LGPL-3.0.txt': <String>['GNU LGPL 3.0'],
    // LGPL 3.0 is written as extra permissions on top of GPL 3.0, so its text goes with it.
    'assets/licenses/GPL-3.0.txt': <String>['GNU LGPL 3.0 (base text: GPL 3.0)'],
    'assets/licenses/SQLCipher.txt': <String>['SQLCipher (Zetetic LLC)'],
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry<String, List<String>> e in texts.entries) {
      yield LicenseEntryWithLineBreaks(
        e.value,
        await rootBundle.loadString(e.key),
      );
    }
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
    subtitle: const Text('Credits for FFmpeg, libVLC, libmpv, Media3 and more'),
    onTap: () =>
        showLicensePage(context: context, applicationName: 'ZEB Player'),
  );
}
