import 'cast_v2_models.dart';
import 'tv_session.dart';

class ProtocolSelector {
  ProtocolSelector(this.factories);
  final List<TvSessionFactory> factories;
  Future<TvResult<TvSession>> connect(
    TvDevice d, {
    List<TvProtocol> order = const [
      TvProtocol.cast,
      TvProtocol.dlna,
      TvProtocol.roku,
      TvProtocol.browserLink,
    ],
  }) async {
    final errors = <String>[];
    for (final p in order) {
      final f = factories.where((x) => x.protocol == p).firstOrNull;
      if (f == null) continue;
      try {
        final c = await f.create(d).timeout(const Duration(seconds: 8));
        if (!c.isSuccess || c.value == null) {
          errors.add(c.error.toString());
          continue;
        }
        final r = await c.value!.connect().timeout(const Duration(seconds: 8));
        if (r.isSuccess) return c;
        errors.add(r.error.toString());
        await c.value!.dispose();
      } on Object catch (e) {
        errors.add('$p: $e');
      }
    }
    return TvResult.failure(
      TvError(
        'no_protocol',
        errors.isEmpty ? 'No protocol factory registered' : errors.join('; '),
      ),
    );
  }
}
