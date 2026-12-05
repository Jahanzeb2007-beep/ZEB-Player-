// =============================================================================
// ZEB Music <-> ZEB Player bridge. Thin adapters so the music code can use the
// real main-app classes without any change to them. Nothing here touches the network.
// =============================================================================

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/services/vault_media_service.dart';
import '../features/security/vault_access.dart';
import 'power/power_tuner.dart';
import 'stability/ignored_error.dart';

/// Song identity. Synchronous (the library scanner calls it thousands of times), stable
/// across rescans, and independent of main's content-hash key (which reads file bytes).
class MusicMediaKey {
  MusicMediaKey._();

  static String forFile(String pathOrUri, {int? sizeBytes}) {
    final normalized = pathOrUri.trim();
    final payload = sizeBytes != null ? '$normalized|$sizeBytes' : normalized;
    return sha256.convert(utf8.encode(payload)).toString().substring(0, 24);
  }
}

/// Phone state as the music engine router needs it, built from main's [PowerTuner].
class PowerSnapshot {
  const PowerSnapshot({
    this.totalRamMb = 4096,
    this.batteryPct = 80,
    this.charging = false,
    this.batterySaver = false,
    this.thermalThrottling = false,
  });

  final int totalRamMb;
  final int batteryPct;
  final bool charging;
  final bool batterySaver;
  final bool thermalThrottling;

  bool get isLowRam => totalRamMb <= 2048;

  /// Heavy work is paused only for real trouble: hot phone or very low battery (and very little RAM).
  /// Battery Saver ON by itself does NOT turn anything off.
  bool get isHot => thermalThrottling;
  bool get isVeryLowBattery => !charging && batteryPct <= 15;
  bool get isConstrained => isLowRam || isHot || isVeryLowBattery;
}

class MusicPower {
  MusicPower._();

  static Future<PowerSnapshot> refresh() async {
    try {
      await PowerTuner.refresh();
    } on Object catch (caught) {
      ignoredError('music_host.refresh', caught);
    }
    final s = PowerTuner.lastState;
    return PowerSnapshot(
      totalRamMb: s.totalRamMb ?? 4096,
      batteryPct: s.batteryPct,
      charging: s.charging,
      batterySaver: s.powerSave,
      thermalThrottling: s.thermal >= 3,
    );
  }
}

/// Things the music tab needs from the rest of the app.
class MusicHost {
  MusicHost._();

  /// Music Child Lock: while ON, nothing can be deleted, tag-edited, hidden in the vault or
  /// changed by accident; songs can only be played. Remembered across app restarts.
  static final ValueNotifier<bool> childLockNotifier = ValueNotifier<bool>(
    false,
  );
  static bool get childLock => childLockNotifier.value;

  static Future<void> loadChildLock() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      childLockNotifier.value = p.getBool('zeb_music_child_lock') ?? false;
    } on Object catch (caught) {
      ignoredError('music_host.loadChildLock', caught);
    }
  }

  static Future<void> setChildLock(bool on) async {
    childLockNotifier.value = on;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setBool('zeb_music_child_lock', on);
    } on Object catch (caught) {
      ignoredError('music_host.setChildLock', caught);
    }
  }

  /// Set by the music tab so the PIN screen can open on top of it.
  static BuildContext? context;

  /// Moves one song into the PIN vault (PIN / fingerprint first, then AES-256-GCM copy).
  /// Returns false when the owner leaves the PIN screen or the vault refuses.
  static Future<bool> moveToVault({
    required String uri,
    required String name,
  }) async {
    if (childLock) return false; // locked songs cannot be moved
    final ctx = context;
    if (ctx == null || !ctx.mounted) return false;
    try {
      final db = await VaultAccess.unlock(ctx);
      if (db == null) return false;
      await VaultMediaService().hide(db, uri: uri, name: name, type: 'audio');
      return true;
    } on Object catch (_) {
      return false;
    }
  }
}
