import '../cast_models.dart' show CastDevice;
import 'cast_v2_models.dart' show TvDevice, TvProtocol;

/// Small adapter: the app's [CastDevice] (old Cast code) as a [TvDevice] (Cast v2 panel).
/// Kodi has no v2 protocol, so its `protocol` stays null.
TvDevice castDeviceToTv(CastDevice d) => TvDevice(
      id: d.id,
      name: d.name,
      host: d.host.isEmpty ? null : d.host,
      port: d.port,
      protocol: d.browser
          ? TvProtocol.browserLink
          : d.roku
              ? TvProtocol.roku
              : d.dlna
                  ? TvProtocol.dlna
                  : d.kodi
                      ? null
                      : TvProtocol.cast,
    );
