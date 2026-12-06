import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/stability/ignored_error.dart';
import '../../engines/player_engine.dart' show Video;

/// Sends a video file to another app (WhatsApp, Bluetooth, Nearby Share, Files ...), like the
/// "Share" of MX Player. Android's own share sheet does the work: the file is handed over
/// directly (nothing is copied, nothing is uploaded by ZEB).
class ShareVideo {
  ShareVideo._();
  static const MethodChannel _sys = MethodChannel('zeb/system');

  static String _tr(BuildContext c, String en, String ur, String hi) {
    final String code = Localizations.localeOf(c).languageCode;
    return code == 'ur' ? ur : (code == 'hi' ? hi : en);
  }

  static String menuLabel(BuildContext c) =>
      _tr(c, 'Share video', 'ویڈیو شیئر کریں', 'वीडियो शेयर करें');

  /// Only files on this phone can be shared (a web link has no file to send).
  static bool canShare(Video v) =>
      v.uri.startsWith('content://') && v.uri.length > 10;

  static Future<void> send(BuildContext context, Video v) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String fail = _tr(
      context,
      'This video cannot be shared.',
      'یہ ویڈیو شیئر نہیں ہو سکتی۔',
      'यह वीडियो शेयर नहीं हो सकता।',
    );
    if (!canShare(v)) {
      messenger.showSnackBar(SnackBar(content: Text(fail)));
      return;
    }
    try {
      final Object? ok = await _sys.invokeMethod<Object>('shareVideo', {
        'uri': v.uri,
        'name': v.name,
      });
      if (ok == false) messenger.showSnackBar(SnackBar(content: Text(fail)));
    } on Object catch (caught) {
      ignoredError('share_video.send', caught);
      messenger.showSnackBar(SnackBar(content: Text(fail)));
    }
  }
}
