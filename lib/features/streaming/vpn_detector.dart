import 'dart:io';

/// Best-effort VPN check: Android shows an active VPN as a network interface named tun0,
/// ppp0, wg0, ipsec0 ... It is only a hint, used to make the link safety check stricter.
/// The app itself works exactly the same with or without a VPN.
class VpnDetector {
  VpnDetector._();

  static const _prefixes = [
    'tun',
    'tap',
    'ppp',
    'wg',
    'ipsec',
    'utun',
    'vpn',
    'nordlynx',
  ];

  static Future<bool> isActive() async {
    try {
      final all = await NetworkInterface.list(
        includeLoopback: false,
        includeLinkLocal: false,
      );
      return all.any((i) {
        final n = i.name.toLowerCase();
        return _prefixes.any(n.startsWith);
      });
    } on Object catch (_) {
      return false;
    }
  }
}
