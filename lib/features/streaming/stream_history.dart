import 'package:shared_preferences/shared_preferences.dart';

/// Recent links, kept only on this phone.
class StreamHistory {
  StreamHistory._();
  static const _key = 'stream.history.v1';
  static const maxItems = 30;

  static Future<List<String>> load() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList(_key) ?? const [];
  }

  static Future<void> add(String url) async {
    final p = await SharedPreferences.getInstance();
    final list = (p.getStringList(_key) ?? <String>[])
        .where((e) => e != url)
        .toList();
    list.insert(0, url);
    await p.setStringList(_key, list.take(maxItems).toList());
  }

  static Future<void> remove(String url) async {
    final p = await SharedPreferences.getInstance();
    final list = (p.getStringList(_key) ?? <String>[])
        .where((e) => e != url)
        .toList();
    await p.setStringList(_key, list);
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
