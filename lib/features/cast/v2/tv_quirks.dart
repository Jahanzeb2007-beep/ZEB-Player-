import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'cast_v2_models.dart';

class TvQuirkRecord {
  TvQuirkRecord(
      {required this.key,
      this.workingProtocol,
      this.failedCodecs = const [],
      this.subtitleMethod,
      this.lastVolume,
      this.updatedAt});
  final String key;
  TvProtocol? workingProtocol;
  List<String> failedCodecs;
  String? subtitleMethod;
  double? lastVolume;
  DateTime? updatedAt;
  Map<String, Object?> toJson() => {
        'key': key,
        'protocol': workingProtocol?.name,
        'failed': failedCodecs,
        'subtitle': subtitleMethod,
        'volume': lastVolume,
        'updated': updatedAt?.millisecondsSinceEpoch
      };
  static TvQuirkRecord fromJson(Map<String, Object?> j) => TvQuirkRecord(
      key: j['key'] as String,
      workingProtocol:
          TvProtocol.values.where((x) => x.name == j['protocol']).firstOrNull,
      failedCodecs: (j['failed'] as List? ?? []).cast<String>(),
      subtitleMethod: j['subtitle'] as String?,
      lastVolume: (j['volume'] as num?)?.toDouble(),
      updatedAt: j['updated'] is int
          ? DateTime.fromMillisecondsSinceEpoch(j['updated'] as int)
          : null);
}

class TvQuirkStore {
  TvQuirkStore(this.prefs, {this.maxEntries = 64});
  final SharedPreferences prefs;
  final int maxEntries;
  static const key = 'zeb.cast.v2.tv_quirks';
  Future<List<TvQuirkRecord>> all() async {
    try {
      return (jsonDecode(prefs.getString(key) ?? '[]') as List)
          .map(
              (e) => TvQuirkRecord.fromJson((e as Map).cast<String, Object?>()))
          .toList();
    } on Object {
      return [];
    }
  }

  Future<void> save(TvQuirkRecord r) async {
    final a = await all()
      ..removeWhere((x) => x.key == r.key);
    r.updatedAt = DateTime.now();
    a.add(r);
    a.sort((x, y) =>
        (y.updatedAt ?? DateTime(0)).compareTo(x.updatedAt ?? DateTime(0)));
    await prefs.setString(
        key, jsonEncode(a.take(maxEntries).map((x) => x.toJson()).toList()));
  }
}
