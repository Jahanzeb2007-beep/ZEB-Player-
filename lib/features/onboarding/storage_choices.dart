import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'onboarding_text.dart';

/// A removable volume (SD card / USB drive) reported by the phone.
class ExternalVolume {
  const ExternalVolume({
    required this.uuid,
    required this.label,
    required this.path,
  });
  final String uuid, label, path;

  factory ExternalVolume.fromMap(Map<dynamic, dynamic> m) => ExternalVolume(
    uuid: '${m['uuid'] ?? ''}',
    label: '${m['label'] ?? ''}',
    path: '${m['path'] ?? ''}',
  );
}

/// True when [path] lies inside one of [excludedRoots]. Pure function (unit-tested).
bool isInExcludedRoot(String path, Iterable<String> excludedRoots) {
  for (final root in excludedRoots) {
    if (root.isEmpty) continue;
    final r = root.endsWith('/') ? root : '$root/';
    if (path.startsWith(r)) return true;
  }
  return false;
}

/// Remembers what the user answered to "add this SD card to your media library?".
/// Local only (SharedPreferences). "No" really hides that card's videos from the library.
class ExternalStorageChoices {
  static const _sys = MethodChannel('zeb/system');
  static const _kKnown = 'sd_known';
  static const _kExcluded = 'sd_excluded_paths';

  static Future<List<ExternalVolume>> volumes() async {
    try {
      final rows =
          await _sys.invokeListMethod<Map<dynamic, dynamic>>(
            'externalVolumes',
          ) ??
          <Map<dynamic, dynamic>>[];
      return [for (final r in rows) ExternalVolume.fromMap(r)];
    } on Object catch (_) {
      return const [];
    }
  }

  /// Volumes the user has not been asked about yet.
  static Future<List<ExternalVolume>> unasked() async {
    final p = await SharedPreferences.getInstance();
    final known = p.getStringList(_kKnown) ?? const <String>[];
    return [
      for (final v in await volumes())
        if (!known.contains(v.uuid)) v,
    ];
  }

  static Future<void> record(ExternalVolume v, {required bool include}) async {
    final p = await SharedPreferences.getInstance();
    final known = {...(p.getStringList(_kKnown) ?? const <String>[]), v.uuid};
    await p.setStringList(_kKnown, known.toList());
    final ex = {...(p.getStringList(_kExcluded) ?? const <String>[])};
    if (v.path.isNotEmpty) {
      include ? ex.remove(v.path) : ex.add(v.path);
    }
    await p.setStringList(_kExcluded, ex.toList());
  }

  static Future<List<String>> excludedRoots() async =>
      (await SharedPreferences.getInstance()).getStringList(_kExcluded) ??
      const <String>[];

  /// Asks about every new SD card with a small YES / NO dialog (used after the first run).
  /// Returns true if the user added at least one card.
  static Future<bool> askAboutNew(BuildContext context, String lang) async {
    var added = false;
    for (final v in await unasked()) {
      if (!context.mounted) return added;
      final yes = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: Text(OnboardingText.sdTitle(lang)),
          content: Text(OnboardingText.sdBody(lang, v.label)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(OnboardingText.no(lang)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(OnboardingText.yes(lang)),
            ),
          ],
        ),
      );
      await record(v, include: yes == true);
      if (yes == true) added = true;
    }
    return added;
  }
}
