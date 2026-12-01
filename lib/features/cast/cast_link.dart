import 'cast_models.dart';

/// What the Cast controller needs from ONE connection to a TV. Two kinds exist:
///  * [CastSession] - Chromecast / Google TV / "Chromecast built-in" TVs (full features)
///  * [DlnaSession] - DLNA / UPnP TVs and boxes with no Chromecast receiver
abstract class CastLink {
  Stream<CastEvent> get events;
  bool get isOpen;

  /// Opens the connection. Throws [CastException].
  Future<void> connect();

  Future<void> load({
    required String url,
    required String contentType,
    String? title,
    String streamType,
    double startSec,
    String? subtitleUrl,
    String subtitleLang,
    bool subtitleOn,
    CastSubStyle? subtitleStyle,
  });

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
  Future<void> setSubtitles(bool on);
  Future<void> setVolume(double level);
  Future<void> setMuted(bool muted);
  Future<void> close({bool stopApp});
  Future<void> dispose();
}
