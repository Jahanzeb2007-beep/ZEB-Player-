import 'cast_v2_models.dart';

abstract class TvSession {
  TvProtocol get protocol;
  TvDevice get device;
  Set<TvCapability> get capabilities;
  Future<TvResult<void>> connect();
  Future<TvResult<void>> play();
  Future<TvResult<void>> pause();
  Future<TvResult<void>> stop();
  Future<TvResult<void>> seek(Duration position);
  Future<TvResult<void>> setVolume(double volume);
  Future<TvResult<void>> setMuted(bool muted);
  Future<TvResult<TvPosition>> getPosition();
  Future<void> dispose();
}

abstract class TvSessionFactory {
  TvProtocol get protocol;
  Future<TvResult<TvSession>> create(TvDevice device);
}
