// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_database.dart';

// ignore_for_file: type=lint
class $ResumePositionsTable extends ResumePositions
    with TableInfo<$ResumePositionsTable, ResumeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ResumePositionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastWatchAtMeta = const VerificationMeta(
    'lastWatchAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastWatchAt = GeneratedColumn<DateTime>(
    'last_watch_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFinishedMeta = const VerificationMeta(
    'isFinished',
  );
  @override
  late final GeneratedColumn<bool> isFinished = GeneratedColumn<bool>(
    'is_finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_finished" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _playCountMeta = const VerificationMeta(
    'playCount',
  );
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
    'play_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaKey,
    positionMs,
    durationMs,
    lastWatchAt,
    finishedAt,
    isFinished,
    playCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'resume_positions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ResumeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('last_watch_at')) {
      context.handle(
        _lastWatchAtMeta,
        lastWatchAt.isAcceptableOrUnknown(
          data['last_watch_at']!,
          _lastWatchAtMeta,
        ),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('is_finished')) {
      context.handle(
        _isFinishedMeta,
        isFinished.isAcceptableOrUnknown(data['is_finished']!, _isFinishedMeta),
      );
    }
    if (data.containsKey('play_count')) {
      context.handle(
        _playCountMeta,
        playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  ResumeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ResumeRow(
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      lastWatchAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_watch_at'],
      ),
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      isFinished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_finished'],
      )!,
      playCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_count'],
      )!,
    );
  }

  @override
  $ResumePositionsTable createAlias(String alias) {
    return $ResumePositionsTable(attachedDatabase, alias);
  }
}

class ResumeRow extends DataClass implements Insertable<ResumeRow> {
  final String mediaKey;
  final int positionMs;
  final int durationMs;
  final DateTime? lastWatchAt;
  final DateTime? finishedAt;
  final bool isFinished;
  final int playCount;
  const ResumeRow({
    required this.mediaKey,
    required this.positionMs,
    required this.durationMs,
    this.lastWatchAt,
    this.finishedAt,
    required this.isFinished,
    required this.playCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['position_ms'] = Variable<int>(positionMs);
    map['duration_ms'] = Variable<int>(durationMs);
    if (!nullToAbsent || lastWatchAt != null) {
      map['last_watch_at'] = Variable<DateTime>(lastWatchAt);
    }
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['is_finished'] = Variable<bool>(isFinished);
    map['play_count'] = Variable<int>(playCount);
    return map;
  }

  ResumePositionsCompanion toCompanion(bool nullToAbsent) {
    return ResumePositionsCompanion(
      mediaKey: Value(mediaKey),
      positionMs: Value(positionMs),
      durationMs: Value(durationMs),
      lastWatchAt: lastWatchAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWatchAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      isFinished: Value(isFinished),
      playCount: Value(playCount),
    );
  }

  factory ResumeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ResumeRow(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      lastWatchAt: serializer.fromJson<DateTime?>(json['lastWatchAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      isFinished: serializer.fromJson<bool>(json['isFinished']),
      playCount: serializer.fromJson<int>(json['playCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'positionMs': serializer.toJson<int>(positionMs),
      'durationMs': serializer.toJson<int>(durationMs),
      'lastWatchAt': serializer.toJson<DateTime?>(lastWatchAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'isFinished': serializer.toJson<bool>(isFinished),
      'playCount': serializer.toJson<int>(playCount),
    };
  }

  ResumeRow copyWith({
    String? mediaKey,
    int? positionMs,
    int? durationMs,
    Value<DateTime?> lastWatchAt = const Value.absent(),
    Value<DateTime?> finishedAt = const Value.absent(),
    bool? isFinished,
    int? playCount,
  }) => ResumeRow(
    mediaKey: mediaKey ?? this.mediaKey,
    positionMs: positionMs ?? this.positionMs,
    durationMs: durationMs ?? this.durationMs,
    lastWatchAt: lastWatchAt.present ? lastWatchAt.value : this.lastWatchAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    isFinished: isFinished ?? this.isFinished,
    playCount: playCount ?? this.playCount,
  );
  ResumeRow copyWithCompanion(ResumePositionsCompanion data) {
    return ResumeRow(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      lastWatchAt: data.lastWatchAt.present
          ? data.lastWatchAt.value
          : this.lastWatchAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      isFinished: data.isFinished.present
          ? data.isFinished.value
          : this.isFinished,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ResumeRow(')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('lastWatchAt: $lastWatchAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('isFinished: $isFinished, ')
          ..write('playCount: $playCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaKey,
    positionMs,
    durationMs,
    lastWatchAt,
    finishedAt,
    isFinished,
    playCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ResumeRow &&
          other.mediaKey == this.mediaKey &&
          other.positionMs == this.positionMs &&
          other.durationMs == this.durationMs &&
          other.lastWatchAt == this.lastWatchAt &&
          other.finishedAt == this.finishedAt &&
          other.isFinished == this.isFinished &&
          other.playCount == this.playCount);
}

class ResumePositionsCompanion extends UpdateCompanion<ResumeRow> {
  final Value<String> mediaKey;
  final Value<int> positionMs;
  final Value<int> durationMs;
  final Value<DateTime?> lastWatchAt;
  final Value<DateTime?> finishedAt;
  final Value<bool> isFinished;
  final Value<int> playCount;
  final Value<int> rowid;
  const ResumePositionsCompanion({
    this.mediaKey = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.lastWatchAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.playCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ResumePositionsCompanion.insert({
    required String mediaKey,
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.lastWatchAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.playCount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<ResumeRow> custom({
    Expression<String>? mediaKey,
    Expression<int>? positionMs,
    Expression<int>? durationMs,
    Expression<DateTime>? lastWatchAt,
    Expression<DateTime>? finishedAt,
    Expression<bool>? isFinished,
    Expression<int>? playCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (positionMs != null) 'position_ms': positionMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (lastWatchAt != null) 'last_watch_at': lastWatchAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (isFinished != null) 'is_finished': isFinished,
      if (playCount != null) 'play_count': playCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ResumePositionsCompanion copyWith({
    Value<String>? mediaKey,
    Value<int>? positionMs,
    Value<int>? durationMs,
    Value<DateTime?>? lastWatchAt,
    Value<DateTime?>? finishedAt,
    Value<bool>? isFinished,
    Value<int>? playCount,
    Value<int>? rowid,
  }) {
    return ResumePositionsCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      lastWatchAt: lastWatchAt ?? this.lastWatchAt,
      finishedAt: finishedAt ?? this.finishedAt,
      isFinished: isFinished ?? this.isFinished,
      playCount: playCount ?? this.playCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (lastWatchAt.present) {
      map['last_watch_at'] = Variable<DateTime>(lastWatchAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (isFinished.present) {
      map['is_finished'] = Variable<bool>(isFinished.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ResumePositionsCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('lastWatchAt: $lastWatchAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('isFinished: $isFinished, ')
          ..write('playCount: $playCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackHistoryTable extends PlaybackHistory
    with TableInfo<$PlaybackHistoryTable, HistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _engineUsedMeta = const VerificationMeta(
    'engineUsed',
  );
  @override
  late final GeneratedColumn<String> engineUsed = GeneratedColumn<String>(
    'engine_used',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    startedAt,
    endedAt,
    positionMs,
    completed,
    engineUsed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<HistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    }
    if (data.containsKey('engine_used')) {
      context.handle(
        _engineUsedMeta,
        engineUsed.isAcceptableOrUnknown(data['engine_used']!, _engineUsedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
      engineUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine_used'],
      ),
    );
  }

  @override
  $PlaybackHistoryTable createAlias(String alias) {
    return $PlaybackHistoryTable(attachedDatabase, alias);
  }
}

class HistoryRow extends DataClass implements Insertable<HistoryRow> {
  final int id;
  final String mediaKey;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int positionMs;
  final bool completed;
  final String? engineUsed;
  const HistoryRow({
    required this.id,
    required this.mediaKey,
    required this.startedAt,
    this.endedAt,
    required this.positionMs,
    required this.completed,
    this.engineUsed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['position_ms'] = Variable<int>(positionMs);
    map['completed'] = Variable<bool>(completed);
    if (!nullToAbsent || engineUsed != null) {
      map['engine_used'] = Variable<String>(engineUsed);
    }
    return map;
  }

  PlaybackHistoryCompanion toCompanion(bool nullToAbsent) {
    return PlaybackHistoryCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      positionMs: Value(positionMs),
      completed: Value(completed),
      engineUsed: engineUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(engineUsed),
    );
  }

  factory HistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoryRow(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      completed: serializer.fromJson<bool>(json['completed']),
      engineUsed: serializer.fromJson<String?>(json['engineUsed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'positionMs': serializer.toJson<int>(positionMs),
      'completed': serializer.toJson<bool>(completed),
      'engineUsed': serializer.toJson<String?>(engineUsed),
    };
  }

  HistoryRow copyWith({
    int? id,
    String? mediaKey,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    int? positionMs,
    bool? completed,
    Value<String?> engineUsed = const Value.absent(),
  }) => HistoryRow(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    positionMs: positionMs ?? this.positionMs,
    completed: completed ?? this.completed,
    engineUsed: engineUsed.present ? engineUsed.value : this.engineUsed,
  );
  HistoryRow copyWithCompanion(PlaybackHistoryCompanion data) {
    return HistoryRow(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      completed: data.completed.present ? data.completed.value : this.completed,
      engineUsed: data.engineUsed.present
          ? data.engineUsed.value
          : this.engineUsed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoryRow(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('positionMs: $positionMs, ')
          ..write('completed: $completed, ')
          ..write('engineUsed: $engineUsed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaKey,
    startedAt,
    endedAt,
    positionMs,
    completed,
    engineUsed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoryRow &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.positionMs == this.positionMs &&
          other.completed == this.completed &&
          other.engineUsed == this.engineUsed);
}

class PlaybackHistoryCompanion extends UpdateCompanion<HistoryRow> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<int> positionMs;
  final Value<bool> completed;
  final Value<String?> engineUsed;
  const PlaybackHistoryCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.completed = const Value.absent(),
    this.engineUsed = const Value.absent(),
  });
  PlaybackHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.completed = const Value.absent(),
    this.engineUsed = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<HistoryRow> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<int>? positionMs,
    Expression<bool>? completed,
    Expression<String>? engineUsed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (positionMs != null) 'position_ms': positionMs,
      if (completed != null) 'completed': completed,
      if (engineUsed != null) 'engine_used': engineUsed,
    });
  }

  PlaybackHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<int>? positionMs,
    Value<bool>? completed,
    Value<String?>? engineUsed,
  }) {
    return PlaybackHistoryCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      positionMs: positionMs ?? this.positionMs,
      completed: completed ?? this.completed,
      engineUsed: engineUsed ?? this.engineUsed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (engineUsed.present) {
      map['engine_used'] = Variable<String>(engineUsed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackHistoryCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('positionMs: $positionMs, ')
          ..write('completed: $completed, ')
          ..write('engineUsed: $engineUsed')
          ..write(')'))
        .toString();
  }
}

class $WatchedRangesTable extends WatchedRanges
    with TableInfo<$WatchedRangesTable, WatchedRangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WatchedRangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, mediaKey, startMs, endMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'watched_ranges';
  @override
  VerificationContext validateIntegrity(
    Insertable<WatchedRangeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WatchedRangeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WatchedRangeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
    );
  }

  @override
  $WatchedRangesTable createAlias(String alias) {
    return $WatchedRangesTable(attachedDatabase, alias);
  }
}

class WatchedRangeRow extends DataClass implements Insertable<WatchedRangeRow> {
  final int id;
  final String mediaKey;
  final int startMs;
  final int endMs;
  const WatchedRangeRow({
    required this.id,
    required this.mediaKey,
    required this.startMs,
    required this.endMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    return map;
  }

  WatchedRangesCompanion toCompanion(bool nullToAbsent) {
    return WatchedRangesCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      startMs: Value(startMs),
      endMs: Value(endMs),
    );
  }

  factory WatchedRangeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WatchedRangeRow(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
    };
  }

  WatchedRangeRow copyWith({
    int? id,
    String? mediaKey,
    int? startMs,
    int? endMs,
  }) => WatchedRangeRow(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
  );
  WatchedRangeRow copyWithCompanion(WatchedRangesCompanion data) {
    return WatchedRangeRow(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WatchedRangeRow(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, mediaKey, startMs, endMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WatchedRangeRow &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs);
}

class WatchedRangesCompanion extends UpdateCompanion<WatchedRangeRow> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<int> startMs;
  final Value<int> endMs;
  const WatchedRangesCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
  });
  WatchedRangesCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required int startMs,
    required int endMs,
  }) : mediaKey = Value(mediaKey),
       startMs = Value(startMs),
       endMs = Value(endMs);
  static Insertable<WatchedRangeRow> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<int>? startMs,
    Expression<int>? endMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
    });
  }

  WatchedRangesCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<int>? startMs,
    Value<int>? endMs,
  }) {
    return WatchedRangesCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WatchedRangesCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, BookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    positionMs,
    label,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class BookmarkRow extends DataClass implements Insertable<BookmarkRow> {
  final int id;
  final String mediaKey;
  final int positionMs;
  final String? label;
  final DateTime createdAt;
  const BookmarkRow({
    required this.id,
    required this.mediaKey,
    required this.positionMs,
    this.label,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['position_ms'] = Variable<int>(positionMs);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      positionMs: Value(positionMs),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      createdAt: Value(createdAt),
    );
  }

  factory BookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookmarkRow(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      label: serializer.fromJson<String?>(json['label']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'positionMs': serializer.toJson<int>(positionMs),
      'label': serializer.toJson<String?>(label),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BookmarkRow copyWith({
    int? id,
    String? mediaKey,
    int? positionMs,
    Value<String?> label = const Value.absent(),
    DateTime? createdAt,
  }) => BookmarkRow(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    positionMs: positionMs ?? this.positionMs,
    label: label.present ? label.value : this.label,
    createdAt: createdAt ?? this.createdAt,
  );
  BookmarkRow copyWithCompanion(BookmarksCompanion data) {
    return BookmarkRow(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      label: data.label.present ? data.label.value : this.label,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkRow(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('label: $label, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, mediaKey, positionMs, label, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookmarkRow &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.positionMs == this.positionMs &&
          other.label == this.label &&
          other.createdAt == this.createdAt);
}

class BookmarksCompanion extends UpdateCompanion<BookmarkRow> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<int> positionMs;
  final Value<String?> label;
  final Value<DateTime> createdAt;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.label = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required int positionMs,
    this.label = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       positionMs = Value(positionMs);
  static Insertable<BookmarkRow> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<int>? positionMs,
    Expression<String>? label,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (positionMs != null) 'position_ms': positionMs,
      if (label != null) 'label': label,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<int>? positionMs,
    Value<String?>? label,
    Value<DateTime>? createdAt,
  }) {
    return BookmarksCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      positionMs: positionMs ?? this.positionMs,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('label: $label, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $FavoritesTable extends Favorites
    with TableInfo<$FavoritesTable, FavoriteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFolderMeta = const VerificationMeta(
    'isFolder',
  );
  @override
  late final GeneratedColumn<bool> isFolder = GeneratedColumn<bool>(
    'is_folder',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_folder" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [subject, isFolder, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorites';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoriteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('is_folder')) {
      context.handle(
        _isFolderMeta,
        isFolder.isAcceptableOrUnknown(data['is_folder']!, _isFolderMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {subject, isFolder};
  @override
  FavoriteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteRow(
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      isFolder: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_folder'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $FavoritesTable createAlias(String alias) {
    return $FavoritesTable(attachedDatabase, alias);
  }
}

class FavoriteRow extends DataClass implements Insertable<FavoriteRow> {
  /// A media key, or a folder path when [isFolder] is true.
  final String subject;
  final bool isFolder;
  final DateTime addedAt;
  const FavoriteRow({
    required this.subject,
    required this.isFolder,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['subject'] = Variable<String>(subject);
    map['is_folder'] = Variable<bool>(isFolder);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  FavoritesCompanion toCompanion(bool nullToAbsent) {
    return FavoritesCompanion(
      subject: Value(subject),
      isFolder: Value(isFolder),
      addedAt: Value(addedAt),
    );
  }

  factory FavoriteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteRow(
      subject: serializer.fromJson<String>(json['subject']),
      isFolder: serializer.fromJson<bool>(json['isFolder']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'subject': serializer.toJson<String>(subject),
      'isFolder': serializer.toJson<bool>(isFolder),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  FavoriteRow copyWith({String? subject, bool? isFolder, DateTime? addedAt}) =>
      FavoriteRow(
        subject: subject ?? this.subject,
        isFolder: isFolder ?? this.isFolder,
        addedAt: addedAt ?? this.addedAt,
      );
  FavoriteRow copyWithCompanion(FavoritesCompanion data) {
    return FavoriteRow(
      subject: data.subject.present ? data.subject.value : this.subject,
      isFolder: data.isFolder.present ? data.isFolder.value : this.isFolder,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteRow(')
          ..write('subject: $subject, ')
          ..write('isFolder: $isFolder, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(subject, isFolder, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteRow &&
          other.subject == this.subject &&
          other.isFolder == this.isFolder &&
          other.addedAt == this.addedAt);
}

class FavoritesCompanion extends UpdateCompanion<FavoriteRow> {
  final Value<String> subject;
  final Value<bool> isFolder;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const FavoritesCompanion({
    this.subject = const Value.absent(),
    this.isFolder = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoritesCompanion.insert({
    required String subject,
    this.isFolder = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : subject = Value(subject);
  static Insertable<FavoriteRow> custom({
    Expression<String>? subject,
    Expression<bool>? isFolder,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (subject != null) 'subject': subject,
      if (isFolder != null) 'is_folder': isFolder,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoritesCompanion copyWith({
    Value<String>? subject,
    Value<bool>? isFolder,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return FavoritesCompanion(
      subject: subject ?? this.subject,
      isFolder: isFolder ?? this.isFolder,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (isFolder.present) {
      map['is_folder'] = Variable<bool>(isFolder.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoritesCompanion(')
          ..write('subject: $subject, ')
          ..write('isFolder: $isFolder, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaylistsTable extends Playlists
    with TableInfo<$PlaylistsTable, PlaylistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('mixed'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, type, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PlaylistsTable createAlias(String alias) {
    return $PlaylistsTable(attachedDatabase, alias);
  }
}

class PlaylistRow extends DataClass implements Insertable<PlaylistRow> {
  final int id;
  final String name;

  /// 'video', 'audio' or 'mixed'.
  final String type;
  final DateTime createdAt;
  const PlaylistRow({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PlaylistsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      createdAt: Value(createdAt),
    );
  }

  factory PlaylistRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PlaylistRow copyWith({
    int? id,
    String? name,
    String? type,
    DateTime? createdAt,
  }) => PlaylistRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    createdAt: createdAt ?? this.createdAt,
  );
  PlaylistRow copyWithCompanion(PlaylistsCompanion data) {
    return PlaylistRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, type, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.createdAt == this.createdAt);
}

class PlaylistsCompanion extends UpdateCompanion<PlaylistRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> type;
  final Value<DateTime> createdAt;
  const PlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.type = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<PlaylistRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? type,
    Value<DateTime>? createdAt,
  }) {
    return PlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PlaylistItemsTable extends PlaylistItems
    with TableInfo<$PlaylistItemsTable, PlaylistItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta(
    'playlistId',
  );
  @override
  late final GeneratedColumn<int> playlistId = GeneratedColumn<int>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES playlists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathFallbackMeta = const VerificationMeta(
    'pathFallback',
  );
  @override
  late final GeneratedColumn<String> pathFallback = GeneratedColumn<String>(
    'path_fallback',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    playlistId,
    mediaKey,
    pathFallback,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('path_fallback')) {
      context.handle(
        _pathFallbackMeta,
        pathFallback.isAcceptableOrUnknown(
          data['path_fallback']!,
          _pathFallbackMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}playlist_id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      pathFallback: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path_fallback'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $PlaylistItemsTable createAlias(String alias) {
    return $PlaylistItemsTable(attachedDatabase, alias);
  }
}

class PlaylistItemRow extends DataClass implements Insertable<PlaylistItemRow> {
  final int id;
  final int playlistId;
  final String mediaKey;

  /// Used to find the file again if the media key no longer matches.
  final String? pathFallback;
  final int sortOrder;
  const PlaylistItemRow({
    required this.id,
    required this.playlistId,
    required this.mediaKey,
    this.pathFallback,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['playlist_id'] = Variable<int>(playlistId);
    map['media_key'] = Variable<String>(mediaKey);
    if (!nullToAbsent || pathFallback != null) {
      map['path_fallback'] = Variable<String>(pathFallback);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  PlaylistItemsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistItemsCompanion(
      id: Value(id),
      playlistId: Value(playlistId),
      mediaKey: Value(mediaKey),
      pathFallback: pathFallback == null && nullToAbsent
          ? const Value.absent()
          : Value(pathFallback),
      sortOrder: Value(sortOrder),
    );
  }

  factory PlaylistItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistItemRow(
      id: serializer.fromJson<int>(json['id']),
      playlistId: serializer.fromJson<int>(json['playlistId']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      pathFallback: serializer.fromJson<String?>(json['pathFallback']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'playlistId': serializer.toJson<int>(playlistId),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'pathFallback': serializer.toJson<String?>(pathFallback),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  PlaylistItemRow copyWith({
    int? id,
    int? playlistId,
    String? mediaKey,
    Value<String?> pathFallback = const Value.absent(),
    int? sortOrder,
  }) => PlaylistItemRow(
    id: id ?? this.id,
    playlistId: playlistId ?? this.playlistId,
    mediaKey: mediaKey ?? this.mediaKey,
    pathFallback: pathFallback.present ? pathFallback.value : this.pathFallback,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  PlaylistItemRow copyWithCompanion(PlaylistItemsCompanion data) {
    return PlaylistItemRow(
      id: data.id.present ? data.id.value : this.id,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      pathFallback: data.pathFallback.present
          ? data.pathFallback.value
          : this.pathFallback,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemRow(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('pathFallback: $pathFallback, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, playlistId, mediaKey, pathFallback, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistItemRow &&
          other.id == this.id &&
          other.playlistId == this.playlistId &&
          other.mediaKey == this.mediaKey &&
          other.pathFallback == this.pathFallback &&
          other.sortOrder == this.sortOrder);
}

class PlaylistItemsCompanion extends UpdateCompanion<PlaylistItemRow> {
  final Value<int> id;
  final Value<int> playlistId;
  final Value<String> mediaKey;
  final Value<String?> pathFallback;
  final Value<int> sortOrder;
  const PlaylistItemsCompanion({
    this.id = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.pathFallback = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  PlaylistItemsCompanion.insert({
    this.id = const Value.absent(),
    required int playlistId,
    required String mediaKey,
    this.pathFallback = const Value.absent(),
    required int sortOrder,
  }) : playlistId = Value(playlistId),
       mediaKey = Value(mediaKey),
       sortOrder = Value(sortOrder);
  static Insertable<PlaylistItemRow> custom({
    Expression<int>? id,
    Expression<int>? playlistId,
    Expression<String>? mediaKey,
    Expression<String>? pathFallback,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (playlistId != null) 'playlist_id': playlistId,
      if (mediaKey != null) 'media_key': mediaKey,
      if (pathFallback != null) 'path_fallback': pathFallback,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  PlaylistItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? playlistId,
    Value<String>? mediaKey,
    Value<String?>? pathFallback,
    Value<int>? sortOrder,
  }) {
    return PlaylistItemsCompanion(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      mediaKey: mediaKey ?? this.mediaKey,
      pathFallback: pathFallback ?? this.pathFallback,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<int>(playlistId.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (pathFallback.present) {
      map['path_fallback'] = Variable<String>(pathFallback.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemsCompanion(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('pathFallback: $pathFallback, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $SmartPlaylistsTable extends SmartPlaylists
    with TableInfo<$SmartPlaylistsTable, SmartPlaylistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SmartPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ruleJsonMeta = const VerificationMeta(
    'ruleJson',
  );
  @override
  late final GeneratedColumn<String> ruleJson = GeneratedColumn<String>(
    'rule_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, ruleJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'smart_playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<SmartPlaylistRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('rule_json')) {
      context.handle(
        _ruleJsonMeta,
        ruleJson.isAcceptableOrUnknown(data['rule_json']!, _ruleJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_ruleJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SmartPlaylistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SmartPlaylistRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      ruleJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule_json'],
      )!,
    );
  }

  @override
  $SmartPlaylistsTable createAlias(String alias) {
    return $SmartPlaylistsTable(attachedDatabase, alias);
  }
}

class SmartPlaylistRow extends DataClass
    implements Insertable<SmartPlaylistRow> {
  final int id;
  final String name;

  /// JSON, for example {"type":"most_played","limit":50} or {"type":"added_days","days":30}
  /// or {"type":"never_played"}.
  final String ruleJson;
  const SmartPlaylistRow({
    required this.id,
    required this.name,
    required this.ruleJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['rule_json'] = Variable<String>(ruleJson);
    return map;
  }

  SmartPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return SmartPlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      ruleJson: Value(ruleJson),
    );
  }

  factory SmartPlaylistRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SmartPlaylistRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      ruleJson: serializer.fromJson<String>(json['ruleJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'ruleJson': serializer.toJson<String>(ruleJson),
    };
  }

  SmartPlaylistRow copyWith({int? id, String? name, String? ruleJson}) =>
      SmartPlaylistRow(
        id: id ?? this.id,
        name: name ?? this.name,
        ruleJson: ruleJson ?? this.ruleJson,
      );
  SmartPlaylistRow copyWithCompanion(SmartPlaylistsCompanion data) {
    return SmartPlaylistRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      ruleJson: data.ruleJson.present ? data.ruleJson.value : this.ruleJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SmartPlaylistRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ruleJson: $ruleJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, ruleJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SmartPlaylistRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.ruleJson == this.ruleJson);
}

class SmartPlaylistsCompanion extends UpdateCompanion<SmartPlaylistRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> ruleJson;
  const SmartPlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.ruleJson = const Value.absent(),
  });
  SmartPlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String ruleJson,
  }) : name = Value(name),
       ruleJson = Value(ruleJson);
  static Insertable<SmartPlaylistRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? ruleJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (ruleJson != null) 'rule_json': ruleJson,
    });
  }

  SmartPlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? ruleJson,
  }) {
    return SmartPlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      ruleJson: ruleJson ?? this.ruleJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (ruleJson.present) {
      map['rule_json'] = Variable<String>(ruleJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SmartPlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ruleJson: $ruleJson')
          ..write(')'))
        .toString();
  }
}

class $PlaybackQueueTable extends PlaybackQueue
    with TableInfo<$PlaybackQueueTable, QueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [position, mediaKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<QueueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {position};
  @override
  QueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueueRow(
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
    );
  }

  @override
  $PlaybackQueueTable createAlias(String alias) {
    return $PlaybackQueueTable(attachedDatabase, alias);
  }
}

class QueueRow extends DataClass implements Insertable<QueueRow> {
  final int position;
  final String mediaKey;
  const QueueRow({required this.position, required this.mediaKey});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['position'] = Variable<int>(position);
    map['media_key'] = Variable<String>(mediaKey);
    return map;
  }

  PlaybackQueueCompanion toCompanion(bool nullToAbsent) {
    return PlaybackQueueCompanion(
      position: Value(position),
      mediaKey: Value(mediaKey),
    );
  }

  factory QueueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueueRow(
      position: serializer.fromJson<int>(json['position']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'position': serializer.toJson<int>(position),
      'mediaKey': serializer.toJson<String>(mediaKey),
    };
  }

  QueueRow copyWith({int? position, String? mediaKey}) => QueueRow(
    position: position ?? this.position,
    mediaKey: mediaKey ?? this.mediaKey,
  );
  QueueRow copyWithCompanion(PlaybackQueueCompanion data) {
    return QueueRow(
      position: data.position.present ? data.position.value : this.position,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueueRow(')
          ..write('position: $position, ')
          ..write('mediaKey: $mediaKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(position, mediaKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueueRow &&
          other.position == this.position &&
          other.mediaKey == this.mediaKey);
}

class PlaybackQueueCompanion extends UpdateCompanion<QueueRow> {
  final Value<int> position;
  final Value<String> mediaKey;
  const PlaybackQueueCompanion({
    this.position = const Value.absent(),
    this.mediaKey = const Value.absent(),
  });
  PlaybackQueueCompanion.insert({
    this.position = const Value.absent(),
    required String mediaKey,
  }) : mediaKey = Value(mediaKey);
  static Insertable<QueueRow> custom({
    Expression<int>? position,
    Expression<String>? mediaKey,
  }) {
    return RawValuesInsertable({
      if (position != null) 'position': position,
      if (mediaKey != null) 'media_key': mediaKey,
    });
  }

  PlaybackQueueCompanion copyWith({
    Value<int>? position,
    Value<String>? mediaKey,
  }) {
    return PlaybackQueueCompanion(
      position: position ?? this.position,
      mediaKey: mediaKey ?? this.mediaKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackQueueCompanion(')
          ..write('position: $position, ')
          ..write('mediaKey: $mediaKey')
          ..write(')'))
        .toString();
  }
}

class $FileProfilesTable extends FileProfiles
    with TableInfo<$FileProfilesTable, FileProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _audioDelayMsMeta = const VerificationMeta(
    'audioDelayMs',
  );
  @override
  late final GeneratedColumn<int> audioDelayMs = GeneratedColumn<int>(
    'audio_delay_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtitleDelayMsMeta = const VerificationMeta(
    'subtitleDelayMs',
  );
  @override
  late final GeneratedColumn<int> subtitleDelayMs = GeneratedColumn<int>(
    'subtitle_delay_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aspectRatioMeta = const VerificationMeta(
    'aspectRatio',
  );
  @override
  late final GeneratedColumn<String> aspectRatio = GeneratedColumn<String>(
    'aspect_ratio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _equalizerPresetIdMeta = const VerificationMeta(
    'equalizerPresetId',
  );
  @override
  late final GeneratedColumn<int> equalizerPresetId = GeneratedColumn<int>(
    'equalizer_preset_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preferredEngineMeta = const VerificationMeta(
    'preferredEngine',
  );
  @override
  late final GeneratedColumn<String> preferredEngine = GeneratedColumn<String>(
    'preferred_engine',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioTrackPrefMeta = const VerificationMeta(
    'audioTrackPref',
  );
  @override
  late final GeneratedColumn<String> audioTrackPref = GeneratedColumn<String>(
    'audio_track_pref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subtitlePrefMeta = const VerificationMeta(
    'subtitlePref',
  );
  @override
  late final GeneratedColumn<String> subtitlePref = GeneratedColumn<String>(
    'subtitle_pref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<double> volume = GeneratedColumn<double>(
    'volume',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _brightnessMeta = const VerificationMeta(
    'brightness',
  );
  @override
  late final GeneratedColumn<double> brightness = GeneratedColumn<double>(
    'brightness',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    scope,
    key,
    audioDelayMs,
    subtitleDelayMs,
    speed,
    aspectRatio,
    equalizerPresetId,
    preferredEngine,
    audioTrackPref,
    subtitlePref,
    volume,
    brightness,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('audio_delay_ms')) {
      context.handle(
        _audioDelayMsMeta,
        audioDelayMs.isAcceptableOrUnknown(
          data['audio_delay_ms']!,
          _audioDelayMsMeta,
        ),
      );
    }
    if (data.containsKey('subtitle_delay_ms')) {
      context.handle(
        _subtitleDelayMsMeta,
        subtitleDelayMs.isAcceptableOrUnknown(
          data['subtitle_delay_ms']!,
          _subtitleDelayMsMeta,
        ),
      );
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('aspect_ratio')) {
      context.handle(
        _aspectRatioMeta,
        aspectRatio.isAcceptableOrUnknown(
          data['aspect_ratio']!,
          _aspectRatioMeta,
        ),
      );
    }
    if (data.containsKey('equalizer_preset_id')) {
      context.handle(
        _equalizerPresetIdMeta,
        equalizerPresetId.isAcceptableOrUnknown(
          data['equalizer_preset_id']!,
          _equalizerPresetIdMeta,
        ),
      );
    }
    if (data.containsKey('preferred_engine')) {
      context.handle(
        _preferredEngineMeta,
        preferredEngine.isAcceptableOrUnknown(
          data['preferred_engine']!,
          _preferredEngineMeta,
        ),
      );
    }
    if (data.containsKey('audio_track_pref')) {
      context.handle(
        _audioTrackPrefMeta,
        audioTrackPref.isAcceptableOrUnknown(
          data['audio_track_pref']!,
          _audioTrackPrefMeta,
        ),
      );
    }
    if (data.containsKey('subtitle_pref')) {
      context.handle(
        _subtitlePrefMeta,
        subtitlePref.isAcceptableOrUnknown(
          data['subtitle_pref']!,
          _subtitlePrefMeta,
        ),
      );
    }
    if (data.containsKey('volume')) {
      context.handle(
        _volumeMeta,
        volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta),
      );
    }
    if (data.containsKey('brightness')) {
      context.handle(
        _brightnessMeta,
        brightness.isAcceptableOrUnknown(data['brightness']!, _brightnessMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, key};
  @override
  FileProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileProfileRow(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      audioDelayMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}audio_delay_ms'],
      ),
      subtitleDelayMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtitle_delay_ms'],
      ),
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      ),
      aspectRatio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aspect_ratio'],
      ),
      equalizerPresetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}equalizer_preset_id'],
      ),
      preferredEngine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preferred_engine'],
      ),
      audioTrackPref: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_track_pref'],
      ),
      subtitlePref: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle_pref'],
      ),
      volume: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}volume'],
      ),
      brightness: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}brightness'],
      ),
    );
  }

  @override
  $FileProfilesTable createAlias(String alias) {
    return $FileProfilesTable(attachedDatabase, alias);
  }
}

class FileProfileRow extends DataClass implements Insertable<FileProfileRow> {
  /// 'file', 'folder' or 'global'.
  final String scope;

  /// Media key (file), folder path (folder), or '' (global).
  final String key;
  final int? audioDelayMs;
  final int? subtitleDelayMs;
  final double? speed;
  final String? aspectRatio;
  final int? equalizerPresetId;
  final String? preferredEngine;
  final String? audioTrackPref;
  final String? subtitlePref;
  final double? volume;
  final double? brightness;
  const FileProfileRow({
    required this.scope,
    required this.key,
    this.audioDelayMs,
    this.subtitleDelayMs,
    this.speed,
    this.aspectRatio,
    this.equalizerPresetId,
    this.preferredEngine,
    this.audioTrackPref,
    this.subtitlePref,
    this.volume,
    this.brightness,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || audioDelayMs != null) {
      map['audio_delay_ms'] = Variable<int>(audioDelayMs);
    }
    if (!nullToAbsent || subtitleDelayMs != null) {
      map['subtitle_delay_ms'] = Variable<int>(subtitleDelayMs);
    }
    if (!nullToAbsent || speed != null) {
      map['speed'] = Variable<double>(speed);
    }
    if (!nullToAbsent || aspectRatio != null) {
      map['aspect_ratio'] = Variable<String>(aspectRatio);
    }
    if (!nullToAbsent || equalizerPresetId != null) {
      map['equalizer_preset_id'] = Variable<int>(equalizerPresetId);
    }
    if (!nullToAbsent || preferredEngine != null) {
      map['preferred_engine'] = Variable<String>(preferredEngine);
    }
    if (!nullToAbsent || audioTrackPref != null) {
      map['audio_track_pref'] = Variable<String>(audioTrackPref);
    }
    if (!nullToAbsent || subtitlePref != null) {
      map['subtitle_pref'] = Variable<String>(subtitlePref);
    }
    if (!nullToAbsent || volume != null) {
      map['volume'] = Variable<double>(volume);
    }
    if (!nullToAbsent || brightness != null) {
      map['brightness'] = Variable<double>(brightness);
    }
    return map;
  }

  FileProfilesCompanion toCompanion(bool nullToAbsent) {
    return FileProfilesCompanion(
      scope: Value(scope),
      key: Value(key),
      audioDelayMs: audioDelayMs == null && nullToAbsent
          ? const Value.absent()
          : Value(audioDelayMs),
      subtitleDelayMs: subtitleDelayMs == null && nullToAbsent
          ? const Value.absent()
          : Value(subtitleDelayMs),
      speed: speed == null && nullToAbsent
          ? const Value.absent()
          : Value(speed),
      aspectRatio: aspectRatio == null && nullToAbsent
          ? const Value.absent()
          : Value(aspectRatio),
      equalizerPresetId: equalizerPresetId == null && nullToAbsent
          ? const Value.absent()
          : Value(equalizerPresetId),
      preferredEngine: preferredEngine == null && nullToAbsent
          ? const Value.absent()
          : Value(preferredEngine),
      audioTrackPref: audioTrackPref == null && nullToAbsent
          ? const Value.absent()
          : Value(audioTrackPref),
      subtitlePref: subtitlePref == null && nullToAbsent
          ? const Value.absent()
          : Value(subtitlePref),
      volume: volume == null && nullToAbsent
          ? const Value.absent()
          : Value(volume),
      brightness: brightness == null && nullToAbsent
          ? const Value.absent()
          : Value(brightness),
    );
  }

  factory FileProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileProfileRow(
      scope: serializer.fromJson<String>(json['scope']),
      key: serializer.fromJson<String>(json['key']),
      audioDelayMs: serializer.fromJson<int?>(json['audioDelayMs']),
      subtitleDelayMs: serializer.fromJson<int?>(json['subtitleDelayMs']),
      speed: serializer.fromJson<double?>(json['speed']),
      aspectRatio: serializer.fromJson<String?>(json['aspectRatio']),
      equalizerPresetId: serializer.fromJson<int?>(json['equalizerPresetId']),
      preferredEngine: serializer.fromJson<String?>(json['preferredEngine']),
      audioTrackPref: serializer.fromJson<String?>(json['audioTrackPref']),
      subtitlePref: serializer.fromJson<String?>(json['subtitlePref']),
      volume: serializer.fromJson<double?>(json['volume']),
      brightness: serializer.fromJson<double?>(json['brightness']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'key': serializer.toJson<String>(key),
      'audioDelayMs': serializer.toJson<int?>(audioDelayMs),
      'subtitleDelayMs': serializer.toJson<int?>(subtitleDelayMs),
      'speed': serializer.toJson<double?>(speed),
      'aspectRatio': serializer.toJson<String?>(aspectRatio),
      'equalizerPresetId': serializer.toJson<int?>(equalizerPresetId),
      'preferredEngine': serializer.toJson<String?>(preferredEngine),
      'audioTrackPref': serializer.toJson<String?>(audioTrackPref),
      'subtitlePref': serializer.toJson<String?>(subtitlePref),
      'volume': serializer.toJson<double?>(volume),
      'brightness': serializer.toJson<double?>(brightness),
    };
  }

  FileProfileRow copyWith({
    String? scope,
    String? key,
    Value<int?> audioDelayMs = const Value.absent(),
    Value<int?> subtitleDelayMs = const Value.absent(),
    Value<double?> speed = const Value.absent(),
    Value<String?> aspectRatio = const Value.absent(),
    Value<int?> equalizerPresetId = const Value.absent(),
    Value<String?> preferredEngine = const Value.absent(),
    Value<String?> audioTrackPref = const Value.absent(),
    Value<String?> subtitlePref = const Value.absent(),
    Value<double?> volume = const Value.absent(),
    Value<double?> brightness = const Value.absent(),
  }) => FileProfileRow(
    scope: scope ?? this.scope,
    key: key ?? this.key,
    audioDelayMs: audioDelayMs.present ? audioDelayMs.value : this.audioDelayMs,
    subtitleDelayMs: subtitleDelayMs.present
        ? subtitleDelayMs.value
        : this.subtitleDelayMs,
    speed: speed.present ? speed.value : this.speed,
    aspectRatio: aspectRatio.present ? aspectRatio.value : this.aspectRatio,
    equalizerPresetId: equalizerPresetId.present
        ? equalizerPresetId.value
        : this.equalizerPresetId,
    preferredEngine: preferredEngine.present
        ? preferredEngine.value
        : this.preferredEngine,
    audioTrackPref: audioTrackPref.present
        ? audioTrackPref.value
        : this.audioTrackPref,
    subtitlePref: subtitlePref.present ? subtitlePref.value : this.subtitlePref,
    volume: volume.present ? volume.value : this.volume,
    brightness: brightness.present ? brightness.value : this.brightness,
  );
  FileProfileRow copyWithCompanion(FileProfilesCompanion data) {
    return FileProfileRow(
      scope: data.scope.present ? data.scope.value : this.scope,
      key: data.key.present ? data.key.value : this.key,
      audioDelayMs: data.audioDelayMs.present
          ? data.audioDelayMs.value
          : this.audioDelayMs,
      subtitleDelayMs: data.subtitleDelayMs.present
          ? data.subtitleDelayMs.value
          : this.subtitleDelayMs,
      speed: data.speed.present ? data.speed.value : this.speed,
      aspectRatio: data.aspectRatio.present
          ? data.aspectRatio.value
          : this.aspectRatio,
      equalizerPresetId: data.equalizerPresetId.present
          ? data.equalizerPresetId.value
          : this.equalizerPresetId,
      preferredEngine: data.preferredEngine.present
          ? data.preferredEngine.value
          : this.preferredEngine,
      audioTrackPref: data.audioTrackPref.present
          ? data.audioTrackPref.value
          : this.audioTrackPref,
      subtitlePref: data.subtitlePref.present
          ? data.subtitlePref.value
          : this.subtitlePref,
      volume: data.volume.present ? data.volume.value : this.volume,
      brightness: data.brightness.present
          ? data.brightness.value
          : this.brightness,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileProfileRow(')
          ..write('scope: $scope, ')
          ..write('key: $key, ')
          ..write('audioDelayMs: $audioDelayMs, ')
          ..write('subtitleDelayMs: $subtitleDelayMs, ')
          ..write('speed: $speed, ')
          ..write('aspectRatio: $aspectRatio, ')
          ..write('equalizerPresetId: $equalizerPresetId, ')
          ..write('preferredEngine: $preferredEngine, ')
          ..write('audioTrackPref: $audioTrackPref, ')
          ..write('subtitlePref: $subtitlePref, ')
          ..write('volume: $volume, ')
          ..write('brightness: $brightness')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    scope,
    key,
    audioDelayMs,
    subtitleDelayMs,
    speed,
    aspectRatio,
    equalizerPresetId,
    preferredEngine,
    audioTrackPref,
    subtitlePref,
    volume,
    brightness,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileProfileRow &&
          other.scope == this.scope &&
          other.key == this.key &&
          other.audioDelayMs == this.audioDelayMs &&
          other.subtitleDelayMs == this.subtitleDelayMs &&
          other.speed == this.speed &&
          other.aspectRatio == this.aspectRatio &&
          other.equalizerPresetId == this.equalizerPresetId &&
          other.preferredEngine == this.preferredEngine &&
          other.audioTrackPref == this.audioTrackPref &&
          other.subtitlePref == this.subtitlePref &&
          other.volume == this.volume &&
          other.brightness == this.brightness);
}

class FileProfilesCompanion extends UpdateCompanion<FileProfileRow> {
  final Value<String> scope;
  final Value<String> key;
  final Value<int?> audioDelayMs;
  final Value<int?> subtitleDelayMs;
  final Value<double?> speed;
  final Value<String?> aspectRatio;
  final Value<int?> equalizerPresetId;
  final Value<String?> preferredEngine;
  final Value<String?> audioTrackPref;
  final Value<String?> subtitlePref;
  final Value<double?> volume;
  final Value<double?> brightness;
  final Value<int> rowid;
  const FileProfilesCompanion({
    this.scope = const Value.absent(),
    this.key = const Value.absent(),
    this.audioDelayMs = const Value.absent(),
    this.subtitleDelayMs = const Value.absent(),
    this.speed = const Value.absent(),
    this.aspectRatio = const Value.absent(),
    this.equalizerPresetId = const Value.absent(),
    this.preferredEngine = const Value.absent(),
    this.audioTrackPref = const Value.absent(),
    this.subtitlePref = const Value.absent(),
    this.volume = const Value.absent(),
    this.brightness = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileProfilesCompanion.insert({
    required String scope,
    required String key,
    this.audioDelayMs = const Value.absent(),
    this.subtitleDelayMs = const Value.absent(),
    this.speed = const Value.absent(),
    this.aspectRatio = const Value.absent(),
    this.equalizerPresetId = const Value.absent(),
    this.preferredEngine = const Value.absent(),
    this.audioTrackPref = const Value.absent(),
    this.subtitlePref = const Value.absent(),
    this.volume = const Value.absent(),
    this.brightness = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       key = Value(key);
  static Insertable<FileProfileRow> custom({
    Expression<String>? scope,
    Expression<String>? key,
    Expression<int>? audioDelayMs,
    Expression<int>? subtitleDelayMs,
    Expression<double>? speed,
    Expression<String>? aspectRatio,
    Expression<int>? equalizerPresetId,
    Expression<String>? preferredEngine,
    Expression<String>? audioTrackPref,
    Expression<String>? subtitlePref,
    Expression<double>? volume,
    Expression<double>? brightness,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (key != null) 'key': key,
      if (audioDelayMs != null) 'audio_delay_ms': audioDelayMs,
      if (subtitleDelayMs != null) 'subtitle_delay_ms': subtitleDelayMs,
      if (speed != null) 'speed': speed,
      if (aspectRatio != null) 'aspect_ratio': aspectRatio,
      if (equalizerPresetId != null) 'equalizer_preset_id': equalizerPresetId,
      if (preferredEngine != null) 'preferred_engine': preferredEngine,
      if (audioTrackPref != null) 'audio_track_pref': audioTrackPref,
      if (subtitlePref != null) 'subtitle_pref': subtitlePref,
      if (volume != null) 'volume': volume,
      if (brightness != null) 'brightness': brightness,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileProfilesCompanion copyWith({
    Value<String>? scope,
    Value<String>? key,
    Value<int?>? audioDelayMs,
    Value<int?>? subtitleDelayMs,
    Value<double?>? speed,
    Value<String?>? aspectRatio,
    Value<int?>? equalizerPresetId,
    Value<String?>? preferredEngine,
    Value<String?>? audioTrackPref,
    Value<String?>? subtitlePref,
    Value<double?>? volume,
    Value<double?>? brightness,
    Value<int>? rowid,
  }) {
    return FileProfilesCompanion(
      scope: scope ?? this.scope,
      key: key ?? this.key,
      audioDelayMs: audioDelayMs ?? this.audioDelayMs,
      subtitleDelayMs: subtitleDelayMs ?? this.subtitleDelayMs,
      speed: speed ?? this.speed,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      equalizerPresetId: equalizerPresetId ?? this.equalizerPresetId,
      preferredEngine: preferredEngine ?? this.preferredEngine,
      audioTrackPref: audioTrackPref ?? this.audioTrackPref,
      subtitlePref: subtitlePref ?? this.subtitlePref,
      volume: volume ?? this.volume,
      brightness: brightness ?? this.brightness,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (audioDelayMs.present) {
      map['audio_delay_ms'] = Variable<int>(audioDelayMs.value);
    }
    if (subtitleDelayMs.present) {
      map['subtitle_delay_ms'] = Variable<int>(subtitleDelayMs.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (aspectRatio.present) {
      map['aspect_ratio'] = Variable<String>(aspectRatio.value);
    }
    if (equalizerPresetId.present) {
      map['equalizer_preset_id'] = Variable<int>(equalizerPresetId.value);
    }
    if (preferredEngine.present) {
      map['preferred_engine'] = Variable<String>(preferredEngine.value);
    }
    if (audioTrackPref.present) {
      map['audio_track_pref'] = Variable<String>(audioTrackPref.value);
    }
    if (subtitlePref.present) {
      map['subtitle_pref'] = Variable<String>(subtitlePref.value);
    }
    if (volume.present) {
      map['volume'] = Variable<double>(volume.value);
    }
    if (brightness.present) {
      map['brightness'] = Variable<double>(brightness.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileProfilesCompanion(')
          ..write('scope: $scope, ')
          ..write('key: $key, ')
          ..write('audioDelayMs: $audioDelayMs, ')
          ..write('subtitleDelayMs: $subtitleDelayMs, ')
          ..write('speed: $speed, ')
          ..write('aspectRatio: $aspectRatio, ')
          ..write('equalizerPresetId: $equalizerPresetId, ')
          ..write('preferredEngine: $preferredEngine, ')
          ..write('audioTrackPref: $audioTrackPref, ')
          ..write('subtitlePref: $subtitlePref, ')
          ..write('volume: $volume, ')
          ..write('brightness: $brightness, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EqualizerPresetsTable extends EqualizerPresets
    with TableInfo<$EqualizerPresetsTable, EqualizerPresetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EqualizerPresetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandsJsonMeta = const VerificationMeta(
    'bandsJson',
  );
  @override
  late final GeneratedColumn<String> bandsJson = GeneratedColumn<String>(
    'bands_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, bandsJson, isBuiltIn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'equalizer_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<EqualizerPresetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('bands_json')) {
      context.handle(
        _bandsJsonMeta,
        bandsJson.isAcceptableOrUnknown(data['bands_json']!, _bandsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_bandsJsonMeta);
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EqualizerPresetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EqualizerPresetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      bandsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bands_json'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
    );
  }

  @override
  $EqualizerPresetsTable createAlias(String alias) {
    return $EqualizerPresetsTable(attachedDatabase, alias);
  }
}

class EqualizerPresetRow extends DataClass
    implements Insertable<EqualizerPresetRow> {
  final int id;
  final String name;

  /// JSON list of band gains in dB.
  final String bandsJson;
  final bool isBuiltIn;
  const EqualizerPresetRow({
    required this.id,
    required this.name,
    required this.bandsJson,
    required this.isBuiltIn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['bands_json'] = Variable<String>(bandsJson);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    return map;
  }

  EqualizerPresetsCompanion toCompanion(bool nullToAbsent) {
    return EqualizerPresetsCompanion(
      id: Value(id),
      name: Value(name),
      bandsJson: Value(bandsJson),
      isBuiltIn: Value(isBuiltIn),
    );
  }

  factory EqualizerPresetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EqualizerPresetRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      bandsJson: serializer.fromJson<String>(json['bandsJson']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'bandsJson': serializer.toJson<String>(bandsJson),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
    };
  }

  EqualizerPresetRow copyWith({
    int? id,
    String? name,
    String? bandsJson,
    bool? isBuiltIn,
  }) => EqualizerPresetRow(
    id: id ?? this.id,
    name: name ?? this.name,
    bandsJson: bandsJson ?? this.bandsJson,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
  );
  EqualizerPresetRow copyWithCompanion(EqualizerPresetsCompanion data) {
    return EqualizerPresetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      bandsJson: data.bandsJson.present ? data.bandsJson.value : this.bandsJson,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EqualizerPresetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('bandsJson: $bandsJson, ')
          ..write('isBuiltIn: $isBuiltIn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, bandsJson, isBuiltIn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EqualizerPresetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.bandsJson == this.bandsJson &&
          other.isBuiltIn == this.isBuiltIn);
}

class EqualizerPresetsCompanion extends UpdateCompanion<EqualizerPresetRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> bandsJson;
  final Value<bool> isBuiltIn;
  const EqualizerPresetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.bandsJson = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
  });
  EqualizerPresetsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String bandsJson,
    this.isBuiltIn = const Value.absent(),
  }) : name = Value(name),
       bandsJson = Value(bandsJson);
  static Insertable<EqualizerPresetRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? bandsJson,
    Expression<bool>? isBuiltIn,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (bandsJson != null) 'bands_json': bandsJson,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
    });
  }

  EqualizerPresetsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? bandsJson,
    Value<bool>? isBuiltIn,
  }) {
    return EqualizerPresetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      bandsJson: bandsJson ?? this.bandsJson,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (bandsJson.present) {
      map['bands_json'] = Variable<String>(bandsJson.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EqualizerPresetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('bandsJson: $bandsJson, ')
          ..write('isBuiltIn: $isBuiltIn')
          ..write(')'))
        .toString();
  }
}

class $GesturePresetsTable extends GesturePresets
    with TableInfo<$GesturePresetsTable, GesturePresetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GesturePresetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mappingJsonMeta = const VerificationMeta(
    'mappingJson',
  );
  @override
  late final GeneratedColumn<String> mappingJson = GeneratedColumn<String>(
    'mapping_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, mappingJson, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gesture_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<GesturePresetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('mapping_json')) {
      context.handle(
        _mappingJsonMeta,
        mappingJson.isAcceptableOrUnknown(
          data['mapping_json']!,
          _mappingJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mappingJsonMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GesturePresetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GesturePresetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      mappingJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mapping_json'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $GesturePresetsTable createAlias(String alias) {
    return $GesturePresetsTable(attachedDatabase, alias);
  }
}

class GesturePresetRow extends DataClass
    implements Insertable<GesturePresetRow> {
  final int id;
  final String name;
  final String mappingJson;
  final bool isActive;
  const GesturePresetRow({
    required this.id,
    required this.name,
    required this.mappingJson,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['mapping_json'] = Variable<String>(mappingJson);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  GesturePresetsCompanion toCompanion(bool nullToAbsent) {
    return GesturePresetsCompanion(
      id: Value(id),
      name: Value(name),
      mappingJson: Value(mappingJson),
      isActive: Value(isActive),
    );
  }

  factory GesturePresetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GesturePresetRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      mappingJson: serializer.fromJson<String>(json['mappingJson']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'mappingJson': serializer.toJson<String>(mappingJson),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  GesturePresetRow copyWith({
    int? id,
    String? name,
    String? mappingJson,
    bool? isActive,
  }) => GesturePresetRow(
    id: id ?? this.id,
    name: name ?? this.name,
    mappingJson: mappingJson ?? this.mappingJson,
    isActive: isActive ?? this.isActive,
  );
  GesturePresetRow copyWithCompanion(GesturePresetsCompanion data) {
    return GesturePresetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      mappingJson: data.mappingJson.present
          ? data.mappingJson.value
          : this.mappingJson,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GesturePresetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('mappingJson: $mappingJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, mappingJson, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GesturePresetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.mappingJson == this.mappingJson &&
          other.isActive == this.isActive);
}

class GesturePresetsCompanion extends UpdateCompanion<GesturePresetRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> mappingJson;
  final Value<bool> isActive;
  const GesturePresetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.mappingJson = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  GesturePresetsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String mappingJson,
    this.isActive = const Value.absent(),
  }) : name = Value(name),
       mappingJson = Value(mappingJson);
  static Insertable<GesturePresetRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? mappingJson,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (mappingJson != null) 'mapping_json': mappingJson,
      if (isActive != null) 'is_active': isActive,
    });
  }

  GesturePresetsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? mappingJson,
    Value<bool>? isActive,
  }) {
    return GesturePresetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      mappingJson: mappingJson ?? this.mappingJson,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (mappingJson.present) {
      map['mapping_json'] = Variable<String>(mappingJson.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GesturePresetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('mappingJson: $mappingJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $EngineCompatibilityTable extends EngineCompatibility
    with TableInfo<$EngineCompatibilityTable, EngineCompatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EngineCompatibilityTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _subjectKindMeta = const VerificationMeta(
    'subjectKind',
  );
  @override
  late final GeneratedColumn<String> subjectKind = GeneratedColumn<String>(
    'subject_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _engineMeta = const VerificationMeta('engine');
  @override
  late final GeneratedColumn<String> engine = GeneratedColumn<String>(
    'engine',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastTriedAtMeta = const VerificationMeta(
    'lastTriedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastTriedAt = GeneratedColumn<DateTime>(
    'last_tried_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    subjectKind,
    subject,
    engine,
    result,
    errorCode,
    lastTriedAt,
    count,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'engine_compatibility';
  @override
  VerificationContext validateIntegrity(
    Insertable<EngineCompatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('subject_kind')) {
      context.handle(
        _subjectKindMeta,
        subjectKind.isAcceptableOrUnknown(
          data['subject_kind']!,
          _subjectKindMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectKindMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('engine')) {
      context.handle(
        _engineMeta,
        engine.isAcceptableOrUnknown(data['engine']!, _engineMeta),
      );
    } else if (isInserting) {
      context.missing(_engineMeta);
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    } else if (isInserting) {
      context.missing(_resultMeta);
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    if (data.containsKey('last_tried_at')) {
      context.handle(
        _lastTriedAtMeta,
        lastTriedAt.isAcceptableOrUnknown(
          data['last_tried_at']!,
          _lastTriedAtMeta,
        ),
      );
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    subjectKind,
    subject,
    engine,
    result,
  };
  @override
  EngineCompatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EngineCompatRow(
      subjectKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_kind'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      engine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine'],
      )!,
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      )!,
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      lastTriedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_tried_at'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
    );
  }

  @override
  $EngineCompatibilityTable createAlias(String alias) {
    return $EngineCompatibilityTable(attachedDatabase, alias);
  }
}

class EngineCompatRow extends DataClass implements Insertable<EngineCompatRow> {
  /// 'codec' (subject = "videoMime|audioMime|container") or 'file' (subject = media key).
  final String subjectKind;
  final String subject;

  /// 'media3', 'libvlc', 'ffmpeg', 'mpv', 'zebff' or 'system'.
  final String engine;

  /// 'ok' or 'fail'.
  final String result;
  final String? errorCode;
  final DateTime lastTriedAt;
  final int count;
  const EngineCompatRow({
    required this.subjectKind,
    required this.subject,
    required this.engine,
    required this.result,
    this.errorCode,
    required this.lastTriedAt,
    required this.count,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['subject_kind'] = Variable<String>(subjectKind);
    map['subject'] = Variable<String>(subject);
    map['engine'] = Variable<String>(engine);
    map['result'] = Variable<String>(result);
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    map['last_tried_at'] = Variable<DateTime>(lastTriedAt);
    map['count'] = Variable<int>(count);
    return map;
  }

  EngineCompatibilityCompanion toCompanion(bool nullToAbsent) {
    return EngineCompatibilityCompanion(
      subjectKind: Value(subjectKind),
      subject: Value(subject),
      engine: Value(engine),
      result: Value(result),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      lastTriedAt: Value(lastTriedAt),
      count: Value(count),
    );
  }

  factory EngineCompatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EngineCompatRow(
      subjectKind: serializer.fromJson<String>(json['subjectKind']),
      subject: serializer.fromJson<String>(json['subject']),
      engine: serializer.fromJson<String>(json['engine']),
      result: serializer.fromJson<String>(json['result']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      lastTriedAt: serializer.fromJson<DateTime>(json['lastTriedAt']),
      count: serializer.fromJson<int>(json['count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'subjectKind': serializer.toJson<String>(subjectKind),
      'subject': serializer.toJson<String>(subject),
      'engine': serializer.toJson<String>(engine),
      'result': serializer.toJson<String>(result),
      'errorCode': serializer.toJson<String?>(errorCode),
      'lastTriedAt': serializer.toJson<DateTime>(lastTriedAt),
      'count': serializer.toJson<int>(count),
    };
  }

  EngineCompatRow copyWith({
    String? subjectKind,
    String? subject,
    String? engine,
    String? result,
    Value<String?> errorCode = const Value.absent(),
    DateTime? lastTriedAt,
    int? count,
  }) => EngineCompatRow(
    subjectKind: subjectKind ?? this.subjectKind,
    subject: subject ?? this.subject,
    engine: engine ?? this.engine,
    result: result ?? this.result,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    lastTriedAt: lastTriedAt ?? this.lastTriedAt,
    count: count ?? this.count,
  );
  EngineCompatRow copyWithCompanion(EngineCompatibilityCompanion data) {
    return EngineCompatRow(
      subjectKind: data.subjectKind.present
          ? data.subjectKind.value
          : this.subjectKind,
      subject: data.subject.present ? data.subject.value : this.subject,
      engine: data.engine.present ? data.engine.value : this.engine,
      result: data.result.present ? data.result.value : this.result,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      lastTriedAt: data.lastTriedAt.present
          ? data.lastTriedAt.value
          : this.lastTriedAt,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EngineCompatRow(')
          ..write('subjectKind: $subjectKind, ')
          ..write('subject: $subject, ')
          ..write('engine: $engine, ')
          ..write('result: $result, ')
          ..write('errorCode: $errorCode, ')
          ..write('lastTriedAt: $lastTriedAt, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    subjectKind,
    subject,
    engine,
    result,
    errorCode,
    lastTriedAt,
    count,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EngineCompatRow &&
          other.subjectKind == this.subjectKind &&
          other.subject == this.subject &&
          other.engine == this.engine &&
          other.result == this.result &&
          other.errorCode == this.errorCode &&
          other.lastTriedAt == this.lastTriedAt &&
          other.count == this.count);
}

class EngineCompatibilityCompanion extends UpdateCompanion<EngineCompatRow> {
  final Value<String> subjectKind;
  final Value<String> subject;
  final Value<String> engine;
  final Value<String> result;
  final Value<String?> errorCode;
  final Value<DateTime> lastTriedAt;
  final Value<int> count;
  final Value<int> rowid;
  const EngineCompatibilityCompanion({
    this.subjectKind = const Value.absent(),
    this.subject = const Value.absent(),
    this.engine = const Value.absent(),
    this.result = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.lastTriedAt = const Value.absent(),
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EngineCompatibilityCompanion.insert({
    required String subjectKind,
    required String subject,
    required String engine,
    required String result,
    this.errorCode = const Value.absent(),
    this.lastTriedAt = const Value.absent(),
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : subjectKind = Value(subjectKind),
       subject = Value(subject),
       engine = Value(engine),
       result = Value(result);
  static Insertable<EngineCompatRow> custom({
    Expression<String>? subjectKind,
    Expression<String>? subject,
    Expression<String>? engine,
    Expression<String>? result,
    Expression<String>? errorCode,
    Expression<DateTime>? lastTriedAt,
    Expression<int>? count,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (subjectKind != null) 'subject_kind': subjectKind,
      if (subject != null) 'subject': subject,
      if (engine != null) 'engine': engine,
      if (result != null) 'result': result,
      if (errorCode != null) 'error_code': errorCode,
      if (lastTriedAt != null) 'last_tried_at': lastTriedAt,
      if (count != null) 'count': count,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EngineCompatibilityCompanion copyWith({
    Value<String>? subjectKind,
    Value<String>? subject,
    Value<String>? engine,
    Value<String>? result,
    Value<String?>? errorCode,
    Value<DateTime>? lastTriedAt,
    Value<int>? count,
    Value<int>? rowid,
  }) {
    return EngineCompatibilityCompanion(
      subjectKind: subjectKind ?? this.subjectKind,
      subject: subject ?? this.subject,
      engine: engine ?? this.engine,
      result: result ?? this.result,
      errorCode: errorCode ?? this.errorCode,
      lastTriedAt: lastTriedAt ?? this.lastTriedAt,
      count: count ?? this.count,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (subjectKind.present) {
      map['subject_kind'] = Variable<String>(subjectKind.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (engine.present) {
      map['engine'] = Variable<String>(engine.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (lastTriedAt.present) {
      map['last_tried_at'] = Variable<DateTime>(lastTriedAt.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EngineCompatibilityCompanion(')
          ..write('subjectKind: $subjectKind, ')
          ..write('subject: $subject, ')
          ..write('engine: $engine, ')
          ..write('result: $result, ')
          ..write('errorCode: $errorCode, ')
          ..write('lastTriedAt: $lastTriedAt, ')
          ..write('count: $count, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MusicStatsTable extends MusicStats
    with TableInfo<$MusicStatsTable, MusicStatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playCountMeta = const VerificationMeta(
    'playCount',
  );
  @override
  late final GeneratedColumn<int> playCount = GeneratedColumn<int>(
    'play_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _skipCountMeta = const VerificationMeta(
    'skipCount',
  );
  @override
  late final GeneratedColumn<int> skipCount = GeneratedColumn<int>(
    'skip_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
    'last_played_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPositionMsMeta = const VerificationMeta(
    'lastPositionMs',
  );
  @override
  late final GeneratedColumn<int> lastPositionMs = GeneratedColumn<int>(
    'last_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaKey,
    playCount,
    skipCount,
    lastPlayedAt,
    rating,
    lastPositionMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicStatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('play_count')) {
      context.handle(
        _playCountMeta,
        playCount.isAcceptableOrUnknown(data['play_count']!, _playCountMeta),
      );
    }
    if (data.containsKey('skip_count')) {
      context.handle(
        _skipCountMeta,
        skipCount.isAcceptableOrUnknown(data['skip_count']!, _skipCountMeta),
      );
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('last_position_ms')) {
      context.handle(
        _lastPositionMsMeta,
        lastPositionMs.isAcceptableOrUnknown(
          data['last_position_ms']!,
          _lastPositionMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  MusicStatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicStatRow(
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      playCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}play_count'],
      )!,
      skipCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}skip_count'],
      )!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played_at'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      lastPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_position_ms'],
      )!,
    );
  }

  @override
  $MusicStatsTable createAlias(String alias) {
    return $MusicStatsTable(attachedDatabase, alias);
  }
}

class MusicStatRow extends DataClass implements Insertable<MusicStatRow> {
  final String mediaKey;
  final int playCount;
  final int skipCount;
  final DateTime? lastPlayedAt;
  final int? rating;
  final int lastPositionMs;
  const MusicStatRow({
    required this.mediaKey,
    required this.playCount,
    required this.skipCount,
    this.lastPlayedAt,
    this.rating,
    required this.lastPositionMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['play_count'] = Variable<int>(playCount);
    map['skip_count'] = Variable<int>(skipCount);
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    map['last_position_ms'] = Variable<int>(lastPositionMs);
    return map;
  }

  MusicStatsCompanion toCompanion(bool nullToAbsent) {
    return MusicStatsCompanion(
      mediaKey: Value(mediaKey),
      playCount: Value(playCount),
      skipCount: Value(skipCount),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      lastPositionMs: Value(lastPositionMs),
    );
  }

  factory MusicStatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicStatRow(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      playCount: serializer.fromJson<int>(json['playCount']),
      skipCount: serializer.fromJson<int>(json['skipCount']),
      lastPlayedAt: serializer.fromJson<DateTime?>(json['lastPlayedAt']),
      rating: serializer.fromJson<int?>(json['rating']),
      lastPositionMs: serializer.fromJson<int>(json['lastPositionMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'playCount': serializer.toJson<int>(playCount),
      'skipCount': serializer.toJson<int>(skipCount),
      'lastPlayedAt': serializer.toJson<DateTime?>(lastPlayedAt),
      'rating': serializer.toJson<int?>(rating),
      'lastPositionMs': serializer.toJson<int>(lastPositionMs),
    };
  }

  MusicStatRow copyWith({
    String? mediaKey,
    int? playCount,
    int? skipCount,
    Value<DateTime?> lastPlayedAt = const Value.absent(),
    Value<int?> rating = const Value.absent(),
    int? lastPositionMs,
  }) => MusicStatRow(
    mediaKey: mediaKey ?? this.mediaKey,
    playCount: playCount ?? this.playCount,
    skipCount: skipCount ?? this.skipCount,
    lastPlayedAt: lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
    rating: rating.present ? rating.value : this.rating,
    lastPositionMs: lastPositionMs ?? this.lastPositionMs,
  );
  MusicStatRow copyWithCompanion(MusicStatsCompanion data) {
    return MusicStatRow(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      playCount: data.playCount.present ? data.playCount.value : this.playCount,
      skipCount: data.skipCount.present ? data.skipCount.value : this.skipCount,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
      rating: data.rating.present ? data.rating.value : this.rating,
      lastPositionMs: data.lastPositionMs.present
          ? data.lastPositionMs.value
          : this.lastPositionMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicStatRow(')
          ..write('mediaKey: $mediaKey, ')
          ..write('playCount: $playCount, ')
          ..write('skipCount: $skipCount, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('rating: $rating, ')
          ..write('lastPositionMs: $lastPositionMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaKey,
    playCount,
    skipCount,
    lastPlayedAt,
    rating,
    lastPositionMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicStatRow &&
          other.mediaKey == this.mediaKey &&
          other.playCount == this.playCount &&
          other.skipCount == this.skipCount &&
          other.lastPlayedAt == this.lastPlayedAt &&
          other.rating == this.rating &&
          other.lastPositionMs == this.lastPositionMs);
}

class MusicStatsCompanion extends UpdateCompanion<MusicStatRow> {
  final Value<String> mediaKey;
  final Value<int> playCount;
  final Value<int> skipCount;
  final Value<DateTime?> lastPlayedAt;
  final Value<int?> rating;
  final Value<int> lastPositionMs;
  final Value<int> rowid;
  const MusicStatsCompanion({
    this.mediaKey = const Value.absent(),
    this.playCount = const Value.absent(),
    this.skipCount = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.rating = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MusicStatsCompanion.insert({
    required String mediaKey,
    this.playCount = const Value.absent(),
    this.skipCount = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.rating = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<MusicStatRow> custom({
    Expression<String>? mediaKey,
    Expression<int>? playCount,
    Expression<int>? skipCount,
    Expression<DateTime>? lastPlayedAt,
    Expression<int>? rating,
    Expression<int>? lastPositionMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (playCount != null) 'play_count': playCount,
      if (skipCount != null) 'skip_count': skipCount,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
      if (rating != null) 'rating': rating,
      if (lastPositionMs != null) 'last_position_ms': lastPositionMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MusicStatsCompanion copyWith({
    Value<String>? mediaKey,
    Value<int>? playCount,
    Value<int>? skipCount,
    Value<DateTime?>? lastPlayedAt,
    Value<int?>? rating,
    Value<int>? lastPositionMs,
    Value<int>? rowid,
  }) {
    return MusicStatsCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      playCount: playCount ?? this.playCount,
      skipCount: skipCount ?? this.skipCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      rating: rating ?? this.rating,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (playCount.present) {
      map['play_count'] = Variable<int>(playCount.value);
    }
    if (skipCount.present) {
      map['skip_count'] = Variable<int>(skipCount.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (lastPositionMs.present) {
      map['last_position_ms'] = Variable<int>(lastPositionMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicStatsCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('playCount: $playCount, ')
          ..write('skipCount: $skipCount, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('rating: $rating, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyStatsTable extends DailyStats
    with TableInfo<$DailyStatsTable, DailyStatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalWatchMsMeta = const VerificationMeta(
    'totalWatchMs',
  );
  @override
  late final GeneratedColumn<int> totalWatchMs = GeneratedColumn<int>(
    'total_watch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalListenMsMeta = const VerificationMeta(
    'totalListenMs',
  );
  @override
  late final GeneratedColumn<int> totalListenMs = GeneratedColumn<int>(
    'total_listen_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [day, totalWatchMs, totalListenMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyStatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('total_watch_ms')) {
      context.handle(
        _totalWatchMsMeta,
        totalWatchMs.isAcceptableOrUnknown(
          data['total_watch_ms']!,
          _totalWatchMsMeta,
        ),
      );
    }
    if (data.containsKey('total_listen_ms')) {
      context.handle(
        _totalListenMsMeta,
        totalListenMs.isAcceptableOrUnknown(
          data['total_listen_ms']!,
          _totalListenMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  DailyStatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyStatRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      totalWatchMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_watch_ms'],
      )!,
      totalListenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_listen_ms'],
      )!,
    );
  }

  @override
  $DailyStatsTable createAlias(String alias) {
    return $DailyStatsTable(attachedDatabase, alias);
  }
}

class DailyStatRow extends DataClass implements Insertable<DailyStatRow> {
  /// Local date, 'YYYY-MM-DD'.
  final String day;
  final int totalWatchMs;
  final int totalListenMs;
  const DailyStatRow({
    required this.day,
    required this.totalWatchMs,
    required this.totalListenMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['total_watch_ms'] = Variable<int>(totalWatchMs);
    map['total_listen_ms'] = Variable<int>(totalListenMs);
    return map;
  }

  DailyStatsCompanion toCompanion(bool nullToAbsent) {
    return DailyStatsCompanion(
      day: Value(day),
      totalWatchMs: Value(totalWatchMs),
      totalListenMs: Value(totalListenMs),
    );
  }

  factory DailyStatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyStatRow(
      day: serializer.fromJson<String>(json['day']),
      totalWatchMs: serializer.fromJson<int>(json['totalWatchMs']),
      totalListenMs: serializer.fromJson<int>(json['totalListenMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'totalWatchMs': serializer.toJson<int>(totalWatchMs),
      'totalListenMs': serializer.toJson<int>(totalListenMs),
    };
  }

  DailyStatRow copyWith({String? day, int? totalWatchMs, int? totalListenMs}) =>
      DailyStatRow(
        day: day ?? this.day,
        totalWatchMs: totalWatchMs ?? this.totalWatchMs,
        totalListenMs: totalListenMs ?? this.totalListenMs,
      );
  DailyStatRow copyWithCompanion(DailyStatsCompanion data) {
    return DailyStatRow(
      day: data.day.present ? data.day.value : this.day,
      totalWatchMs: data.totalWatchMs.present
          ? data.totalWatchMs.value
          : this.totalWatchMs,
      totalListenMs: data.totalListenMs.present
          ? data.totalListenMs.value
          : this.totalListenMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyStatRow(')
          ..write('day: $day, ')
          ..write('totalWatchMs: $totalWatchMs, ')
          ..write('totalListenMs: $totalListenMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, totalWatchMs, totalListenMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyStatRow &&
          other.day == this.day &&
          other.totalWatchMs == this.totalWatchMs &&
          other.totalListenMs == this.totalListenMs);
}

class DailyStatsCompanion extends UpdateCompanion<DailyStatRow> {
  final Value<String> day;
  final Value<int> totalWatchMs;
  final Value<int> totalListenMs;
  final Value<int> rowid;
  const DailyStatsCompanion({
    this.day = const Value.absent(),
    this.totalWatchMs = const Value.absent(),
    this.totalListenMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyStatsCompanion.insert({
    required String day,
    this.totalWatchMs = const Value.absent(),
    this.totalListenMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day);
  static Insertable<DailyStatRow> custom({
    Expression<String>? day,
    Expression<int>? totalWatchMs,
    Expression<int>? totalListenMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (totalWatchMs != null) 'total_watch_ms': totalWatchMs,
      if (totalListenMs != null) 'total_listen_ms': totalListenMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyStatsCompanion copyWith({
    Value<String>? day,
    Value<int>? totalWatchMs,
    Value<int>? totalListenMs,
    Value<int>? rowid,
  }) {
    return DailyStatsCompanion(
      day: day ?? this.day,
      totalWatchMs: totalWatchMs ?? this.totalWatchMs,
      totalListenMs: totalListenMs ?? this.totalListenMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (totalWatchMs.present) {
      map['total_watch_ms'] = Variable<int>(totalWatchMs.value);
    }
    if (totalListenMs.present) {
      map['total_listen_ms'] = Variable<int>(totalListenMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyStatsCompanion(')
          ..write('day: $day, ')
          ..write('totalWatchMs: $totalWatchMs, ')
          ..write('totalListenMs: $totalListenMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StreamLinksTable extends StreamLinks
    with TableInfo<$StreamLinksTable, StreamLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StreamLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('video'),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
    'last_played_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPositionMsMeta = const VerificationMeta(
    'lastPositionMs',
  );
  @override
  late final GeneratedColumn<int> lastPositionMs = GeneratedColumn<int>(
    'last_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    url,
    title,
    type,
    addedAt,
    lastPlayedAt,
    lastPositionMs,
    isFavorite,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stream_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<StreamLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_position_ms')) {
      context.handle(
        _lastPositionMsMeta,
        lastPositionMs.isAcceptableOrUnknown(
          data['last_position_ms']!,
          _lastPositionMsMeta,
        ),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StreamLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StreamLinkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played_at'],
      ),
      lastPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_position_ms'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
    );
  }

  @override
  $StreamLinksTable createAlias(String alias) {
    return $StreamLinksTable(attachedDatabase, alias);
  }
}

class StreamLinkRow extends DataClass implements Insertable<StreamLinkRow> {
  final int id;
  final String url;
  final String? title;

  /// 'video', 'audio' or 'radio'.
  final String type;
  final DateTime addedAt;
  final DateTime? lastPlayedAt;
  final int lastPositionMs;
  final bool isFavorite;
  const StreamLinkRow({
    required this.id,
    required this.url,
    this.title,
    required this.type,
    required this.addedAt,
    this.lastPlayedAt,
    required this.lastPositionMs,
    required this.isFavorite,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['type'] = Variable<String>(type);
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    }
    map['last_position_ms'] = Variable<int>(lastPositionMs);
    map['is_favorite'] = Variable<bool>(isFavorite);
    return map;
  }

  StreamLinksCompanion toCompanion(bool nullToAbsent) {
    return StreamLinksCompanion(
      id: Value(id),
      url: Value(url),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      type: Value(type),
      addedAt: Value(addedAt),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
      lastPositionMs: Value(lastPositionMs),
      isFavorite: Value(isFavorite),
    );
  }

  factory StreamLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StreamLinkRow(
      id: serializer.fromJson<int>(json['id']),
      url: serializer.fromJson<String>(json['url']),
      title: serializer.fromJson<String?>(json['title']),
      type: serializer.fromJson<String>(json['type']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      lastPlayedAt: serializer.fromJson<DateTime?>(json['lastPlayedAt']),
      lastPositionMs: serializer.fromJson<int>(json['lastPositionMs']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'url': serializer.toJson<String>(url),
      'title': serializer.toJson<String?>(title),
      'type': serializer.toJson<String>(type),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'lastPlayedAt': serializer.toJson<DateTime?>(lastPlayedAt),
      'lastPositionMs': serializer.toJson<int>(lastPositionMs),
      'isFavorite': serializer.toJson<bool>(isFavorite),
    };
  }

  StreamLinkRow copyWith({
    int? id,
    String? url,
    Value<String?> title = const Value.absent(),
    String? type,
    DateTime? addedAt,
    Value<DateTime?> lastPlayedAt = const Value.absent(),
    int? lastPositionMs,
    bool? isFavorite,
  }) => StreamLinkRow(
    id: id ?? this.id,
    url: url ?? this.url,
    title: title.present ? title.value : this.title,
    type: type ?? this.type,
    addedAt: addedAt ?? this.addedAt,
    lastPlayedAt: lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
    lastPositionMs: lastPositionMs ?? this.lastPositionMs,
    isFavorite: isFavorite ?? this.isFavorite,
  );
  StreamLinkRow copyWithCompanion(StreamLinksCompanion data) {
    return StreamLinkRow(
      id: data.id.present ? data.id.value : this.id,
      url: data.url.present ? data.url.value : this.url,
      title: data.title.present ? data.title.value : this.title,
      type: data.type.present ? data.type.value : this.type,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
      lastPositionMs: data.lastPositionMs.present
          ? data.lastPositionMs.value
          : this.lastPositionMs,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StreamLinkRow(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('addedAt: $addedAt, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('isFavorite: $isFavorite')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    url,
    title,
    type,
    addedAt,
    lastPlayedAt,
    lastPositionMs,
    isFavorite,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StreamLinkRow &&
          other.id == this.id &&
          other.url == this.url &&
          other.title == this.title &&
          other.type == this.type &&
          other.addedAt == this.addedAt &&
          other.lastPlayedAt == this.lastPlayedAt &&
          other.lastPositionMs == this.lastPositionMs &&
          other.isFavorite == this.isFavorite);
}

class StreamLinksCompanion extends UpdateCompanion<StreamLinkRow> {
  final Value<int> id;
  final Value<String> url;
  final Value<String?> title;
  final Value<String> type;
  final Value<DateTime> addedAt;
  final Value<DateTime?> lastPlayedAt;
  final Value<int> lastPositionMs;
  final Value<bool> isFavorite;
  const StreamLinksCompanion({
    this.id = const Value.absent(),
    this.url = const Value.absent(),
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.isFavorite = const Value.absent(),
  });
  StreamLinksCompanion.insert({
    this.id = const Value.absent(),
    required String url,
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.isFavorite = const Value.absent(),
  }) : url = Value(url);
  static Insertable<StreamLinkRow> custom({
    Expression<int>? id,
    Expression<String>? url,
    Expression<String>? title,
    Expression<String>? type,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? lastPlayedAt,
    Expression<int>? lastPositionMs,
    Expression<bool>? isFavorite,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (url != null) 'url': url,
      if (title != null) 'title': title,
      if (type != null) 'type': type,
      if (addedAt != null) 'added_at': addedAt,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
      if (lastPositionMs != null) 'last_position_ms': lastPositionMs,
      if (isFavorite != null) 'is_favorite': isFavorite,
    });
  }

  StreamLinksCompanion copyWith({
    Value<int>? id,
    Value<String>? url,
    Value<String?>? title,
    Value<String>? type,
    Value<DateTime>? addedAt,
    Value<DateTime?>? lastPlayedAt,
    Value<int>? lastPositionMs,
    Value<bool>? isFavorite,
  }) {
    return StreamLinksCompanion(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      type: type ?? this.type,
      addedAt: addedAt ?? this.addedAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    if (lastPositionMs.present) {
      map['last_position_ms'] = Variable<int>(lastPositionMs.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StreamLinksCompanion(')
          ..write('id: $id, ')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('addedAt: $addedAt, ')
          ..write('lastPlayedAt: $lastPlayedAt, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('isFavorite: $isFavorite')
          ..write(')'))
        .toString();
  }
}

class $StreamHistoryTable extends StreamHistory
    with TableInfo<$StreamHistoryTable, StreamHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StreamHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _linkIdMeta = const VerificationMeta('linkId');
  @override
  late final GeneratedColumn<int> linkId = GeneratedColumn<int>(
    'link_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES stream_links (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _engineUsedMeta = const VerificationMeta(
    'engineUsed',
  );
  @override
  late final GeneratedColumn<String> engineUsed = GeneratedColumn<String>(
    'engine_used',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    linkId,
    playedAt,
    result,
    engineUsed,
    error,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stream_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<StreamHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('link_id')) {
      context.handle(
        _linkIdMeta,
        linkId.isAcceptableOrUnknown(data['link_id']!, _linkIdMeta),
      );
    } else if (isInserting) {
      context.missing(_linkIdMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    } else if (isInserting) {
      context.missing(_resultMeta);
    }
    if (data.containsKey('engine_used')) {
      context.handle(
        _engineUsedMeta,
        engineUsed.isAcceptableOrUnknown(data['engine_used']!, _engineUsedMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StreamHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StreamHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      linkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}link_id'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}played_at'],
      )!,
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      )!,
      engineUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine_used'],
      ),
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
    );
  }

  @override
  $StreamHistoryTable createAlias(String alias) {
    return $StreamHistoryTable(attachedDatabase, alias);
  }
}

class StreamHistoryRow extends DataClass
    implements Insertable<StreamHistoryRow> {
  final int id;
  final int linkId;
  final DateTime playedAt;
  final String result;
  final String? engineUsed;
  final String? error;
  const StreamHistoryRow({
    required this.id,
    required this.linkId,
    required this.playedAt,
    required this.result,
    this.engineUsed,
    this.error,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['link_id'] = Variable<int>(linkId);
    map['played_at'] = Variable<DateTime>(playedAt);
    map['result'] = Variable<String>(result);
    if (!nullToAbsent || engineUsed != null) {
      map['engine_used'] = Variable<String>(engineUsed);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  StreamHistoryCompanion toCompanion(bool nullToAbsent) {
    return StreamHistoryCompanion(
      id: Value(id),
      linkId: Value(linkId),
      playedAt: Value(playedAt),
      result: Value(result),
      engineUsed: engineUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(engineUsed),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
    );
  }

  factory StreamHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StreamHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      linkId: serializer.fromJson<int>(json['linkId']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      result: serializer.fromJson<String>(json['result']),
      engineUsed: serializer.fromJson<String?>(json['engineUsed']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'linkId': serializer.toJson<int>(linkId),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'result': serializer.toJson<String>(result),
      'engineUsed': serializer.toJson<String?>(engineUsed),
      'error': serializer.toJson<String?>(error),
    };
  }

  StreamHistoryRow copyWith({
    int? id,
    int? linkId,
    DateTime? playedAt,
    String? result,
    Value<String?> engineUsed = const Value.absent(),
    Value<String?> error = const Value.absent(),
  }) => StreamHistoryRow(
    id: id ?? this.id,
    linkId: linkId ?? this.linkId,
    playedAt: playedAt ?? this.playedAt,
    result: result ?? this.result,
    engineUsed: engineUsed.present ? engineUsed.value : this.engineUsed,
    error: error.present ? error.value : this.error,
  );
  StreamHistoryRow copyWithCompanion(StreamHistoryCompanion data) {
    return StreamHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      linkId: data.linkId.present ? data.linkId.value : this.linkId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      result: data.result.present ? data.result.value : this.result,
      engineUsed: data.engineUsed.present
          ? data.engineUsed.value
          : this.engineUsed,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StreamHistoryRow(')
          ..write('id: $id, ')
          ..write('linkId: $linkId, ')
          ..write('playedAt: $playedAt, ')
          ..write('result: $result, ')
          ..write('engineUsed: $engineUsed, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, linkId, playedAt, result, engineUsed, error);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StreamHistoryRow &&
          other.id == this.id &&
          other.linkId == this.linkId &&
          other.playedAt == this.playedAt &&
          other.result == this.result &&
          other.engineUsed == this.engineUsed &&
          other.error == this.error);
}

class StreamHistoryCompanion extends UpdateCompanion<StreamHistoryRow> {
  final Value<int> id;
  final Value<int> linkId;
  final Value<DateTime> playedAt;
  final Value<String> result;
  final Value<String?> engineUsed;
  final Value<String?> error;
  const StreamHistoryCompanion({
    this.id = const Value.absent(),
    this.linkId = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.result = const Value.absent(),
    this.engineUsed = const Value.absent(),
    this.error = const Value.absent(),
  });
  StreamHistoryCompanion.insert({
    this.id = const Value.absent(),
    required int linkId,
    this.playedAt = const Value.absent(),
    required String result,
    this.engineUsed = const Value.absent(),
    this.error = const Value.absent(),
  }) : linkId = Value(linkId),
       result = Value(result);
  static Insertable<StreamHistoryRow> custom({
    Expression<int>? id,
    Expression<int>? linkId,
    Expression<DateTime>? playedAt,
    Expression<String>? result,
    Expression<String>? engineUsed,
    Expression<String>? error,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (linkId != null) 'link_id': linkId,
      if (playedAt != null) 'played_at': playedAt,
      if (result != null) 'result': result,
      if (engineUsed != null) 'engine_used': engineUsed,
      if (error != null) 'error': error,
    });
  }

  StreamHistoryCompanion copyWith({
    Value<int>? id,
    Value<int>? linkId,
    Value<DateTime>? playedAt,
    Value<String>? result,
    Value<String?>? engineUsed,
    Value<String?>? error,
  }) {
    return StreamHistoryCompanion(
      id: id ?? this.id,
      linkId: linkId ?? this.linkId,
      playedAt: playedAt ?? this.playedAt,
      result: result ?? this.result,
      engineUsed: engineUsed ?? this.engineUsed,
      error: error ?? this.error,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (linkId.present) {
      map['link_id'] = Variable<int>(linkId.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (engineUsed.present) {
      map['engine_used'] = Variable<String>(engineUsed.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StreamHistoryCompanion(')
          ..write('id: $id, ')
          ..write('linkId: $linkId, ')
          ..write('playedAt: $playedAt, ')
          ..write('result: $result, ')
          ..write('engineUsed: $engineUsed, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }
}

class $StreamHealthTable extends StreamHealth
    with TableInfo<$StreamHealthTable, StreamHealthRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StreamHealthTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _linkIdMeta = const VerificationMeta('linkId');
  @override
  late final GeneratedColumn<int> linkId = GeneratedColumn<int>(
    'link_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES stream_links (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _successCountMeta = const VerificationMeta(
    'successCount',
  );
  @override
  late final GeneratedColumn<int> successCount = GeneratedColumn<int>(
    'success_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _failCountMeta = const VerificationMeta(
    'failCount',
  );
  @override
  late final GeneratedColumn<int> failCount = GeneratedColumn<int>(
    'fail_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastFailAtMeta = const VerificationMeta(
    'lastFailAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastFailAt = GeneratedColumn<DateTime>(
    'last_fail_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSuccessEngineMeta = const VerificationMeta(
    'lastSuccessEngine',
  );
  @override
  late final GeneratedColumn<String> lastSuccessEngine =
      GeneratedColumn<String>(
        'last_success_engine',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    linkId,
    successCount,
    failCount,
    lastFailAt,
    lastSuccessEngine,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stream_health';
  @override
  VerificationContext validateIntegrity(
    Insertable<StreamHealthRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('link_id')) {
      context.handle(
        _linkIdMeta,
        linkId.isAcceptableOrUnknown(data['link_id']!, _linkIdMeta),
      );
    }
    if (data.containsKey('success_count')) {
      context.handle(
        _successCountMeta,
        successCount.isAcceptableOrUnknown(
          data['success_count']!,
          _successCountMeta,
        ),
      );
    }
    if (data.containsKey('fail_count')) {
      context.handle(
        _failCountMeta,
        failCount.isAcceptableOrUnknown(data['fail_count']!, _failCountMeta),
      );
    }
    if (data.containsKey('last_fail_at')) {
      context.handle(
        _lastFailAtMeta,
        lastFailAt.isAcceptableOrUnknown(
          data['last_fail_at']!,
          _lastFailAtMeta,
        ),
      );
    }
    if (data.containsKey('last_success_engine')) {
      context.handle(
        _lastSuccessEngineMeta,
        lastSuccessEngine.isAcceptableOrUnknown(
          data['last_success_engine']!,
          _lastSuccessEngineMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {linkId};
  @override
  StreamHealthRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StreamHealthRow(
      linkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}link_id'],
      )!,
      successCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}success_count'],
      )!,
      failCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fail_count'],
      )!,
      lastFailAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_fail_at'],
      ),
      lastSuccessEngine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_success_engine'],
      ),
    );
  }

  @override
  $StreamHealthTable createAlias(String alias) {
    return $StreamHealthTable(attachedDatabase, alias);
  }
}

class StreamHealthRow extends DataClass implements Insertable<StreamHealthRow> {
  final int linkId;
  final int successCount;
  final int failCount;
  final DateTime? lastFailAt;
  final String? lastSuccessEngine;
  const StreamHealthRow({
    required this.linkId,
    required this.successCount,
    required this.failCount,
    this.lastFailAt,
    this.lastSuccessEngine,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['link_id'] = Variable<int>(linkId);
    map['success_count'] = Variable<int>(successCount);
    map['fail_count'] = Variable<int>(failCount);
    if (!nullToAbsent || lastFailAt != null) {
      map['last_fail_at'] = Variable<DateTime>(lastFailAt);
    }
    if (!nullToAbsent || lastSuccessEngine != null) {
      map['last_success_engine'] = Variable<String>(lastSuccessEngine);
    }
    return map;
  }

  StreamHealthCompanion toCompanion(bool nullToAbsent) {
    return StreamHealthCompanion(
      linkId: Value(linkId),
      successCount: Value(successCount),
      failCount: Value(failCount),
      lastFailAt: lastFailAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastFailAt),
      lastSuccessEngine: lastSuccessEngine == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessEngine),
    );
  }

  factory StreamHealthRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StreamHealthRow(
      linkId: serializer.fromJson<int>(json['linkId']),
      successCount: serializer.fromJson<int>(json['successCount']),
      failCount: serializer.fromJson<int>(json['failCount']),
      lastFailAt: serializer.fromJson<DateTime?>(json['lastFailAt']),
      lastSuccessEngine: serializer.fromJson<String?>(
        json['lastSuccessEngine'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'linkId': serializer.toJson<int>(linkId),
      'successCount': serializer.toJson<int>(successCount),
      'failCount': serializer.toJson<int>(failCount),
      'lastFailAt': serializer.toJson<DateTime?>(lastFailAt),
      'lastSuccessEngine': serializer.toJson<String?>(lastSuccessEngine),
    };
  }

  StreamHealthRow copyWith({
    int? linkId,
    int? successCount,
    int? failCount,
    Value<DateTime?> lastFailAt = const Value.absent(),
    Value<String?> lastSuccessEngine = const Value.absent(),
  }) => StreamHealthRow(
    linkId: linkId ?? this.linkId,
    successCount: successCount ?? this.successCount,
    failCount: failCount ?? this.failCount,
    lastFailAt: lastFailAt.present ? lastFailAt.value : this.lastFailAt,
    lastSuccessEngine: lastSuccessEngine.present
        ? lastSuccessEngine.value
        : this.lastSuccessEngine,
  );
  StreamHealthRow copyWithCompanion(StreamHealthCompanion data) {
    return StreamHealthRow(
      linkId: data.linkId.present ? data.linkId.value : this.linkId,
      successCount: data.successCount.present
          ? data.successCount.value
          : this.successCount,
      failCount: data.failCount.present ? data.failCount.value : this.failCount,
      lastFailAt: data.lastFailAt.present
          ? data.lastFailAt.value
          : this.lastFailAt,
      lastSuccessEngine: data.lastSuccessEngine.present
          ? data.lastSuccessEngine.value
          : this.lastSuccessEngine,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StreamHealthRow(')
          ..write('linkId: $linkId, ')
          ..write('successCount: $successCount, ')
          ..write('failCount: $failCount, ')
          ..write('lastFailAt: $lastFailAt, ')
          ..write('lastSuccessEngine: $lastSuccessEngine')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    linkId,
    successCount,
    failCount,
    lastFailAt,
    lastSuccessEngine,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StreamHealthRow &&
          other.linkId == this.linkId &&
          other.successCount == this.successCount &&
          other.failCount == this.failCount &&
          other.lastFailAt == this.lastFailAt &&
          other.lastSuccessEngine == this.lastSuccessEngine);
}

class StreamHealthCompanion extends UpdateCompanion<StreamHealthRow> {
  final Value<int> linkId;
  final Value<int> successCount;
  final Value<int> failCount;
  final Value<DateTime?> lastFailAt;
  final Value<String?> lastSuccessEngine;
  const StreamHealthCompanion({
    this.linkId = const Value.absent(),
    this.successCount = const Value.absent(),
    this.failCount = const Value.absent(),
    this.lastFailAt = const Value.absent(),
    this.lastSuccessEngine = const Value.absent(),
  });
  StreamHealthCompanion.insert({
    this.linkId = const Value.absent(),
    this.successCount = const Value.absent(),
    this.failCount = const Value.absent(),
    this.lastFailAt = const Value.absent(),
    this.lastSuccessEngine = const Value.absent(),
  });
  static Insertable<StreamHealthRow> custom({
    Expression<int>? linkId,
    Expression<int>? successCount,
    Expression<int>? failCount,
    Expression<DateTime>? lastFailAt,
    Expression<String>? lastSuccessEngine,
  }) {
    return RawValuesInsertable({
      if (linkId != null) 'link_id': linkId,
      if (successCount != null) 'success_count': successCount,
      if (failCount != null) 'fail_count': failCount,
      if (lastFailAt != null) 'last_fail_at': lastFailAt,
      if (lastSuccessEngine != null) 'last_success_engine': lastSuccessEngine,
    });
  }

  StreamHealthCompanion copyWith({
    Value<int>? linkId,
    Value<int>? successCount,
    Value<int>? failCount,
    Value<DateTime?>? lastFailAt,
    Value<String?>? lastSuccessEngine,
  }) {
    return StreamHealthCompanion(
      linkId: linkId ?? this.linkId,
      successCount: successCount ?? this.successCount,
      failCount: failCount ?? this.failCount,
      lastFailAt: lastFailAt ?? this.lastFailAt,
      lastSuccessEngine: lastSuccessEngine ?? this.lastSuccessEngine,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (linkId.present) {
      map['link_id'] = Variable<int>(linkId.value);
    }
    if (successCount.present) {
      map['success_count'] = Variable<int>(successCount.value);
    }
    if (failCount.present) {
      map['fail_count'] = Variable<int>(failCount.value);
    }
    if (lastFailAt.present) {
      map['last_fail_at'] = Variable<DateTime>(lastFailAt.value);
    }
    if (lastSuccessEngine.present) {
      map['last_success_engine'] = Variable<String>(lastSuccessEngine.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StreamHealthCompanion(')
          ..write('linkId: $linkId, ')
          ..write('successCount: $successCount, ')
          ..write('failCount: $failCount, ')
          ..write('lastFailAt: $lastFailAt, ')
          ..write('lastSuccessEngine: $lastSuccessEngine')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  const AppSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSettingRow copyWith({String? key, String? value}) =>
      AppSettingRow(key: key ?? this.key, value: value ?? this.value);
  AppSettingRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionsTable extends Collections
    with TableInfo<$CollectionsTable, CollectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CollectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CollectionsTable createAlias(String alias) {
    return $CollectionsTable(attachedDatabase, alias);
  }
}

class CollectionRow extends DataClass implements Insertable<CollectionRow> {
  final int id;
  final String name;
  final DateTime createdAt;
  const CollectionRow({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory CollectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CollectionRow copyWith({int? id, String? name, DateTime? createdAt}) =>
      CollectionRow(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
      );
  CollectionRow copyWithCompanion(CollectionsCompanion data) {
    return CollectionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class CollectionsCompanion extends UpdateCompanion<CollectionRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  const CollectionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CollectionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<CollectionRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CollectionsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
  }) {
    return CollectionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CollectionItemsTable extends CollectionItems
    with TableInfo<$CollectionItemsTable, CollectionItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<int> collectionId = GeneratedColumn<int>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES collections (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, collectionId, mediaKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collection_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CollectionItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collection_id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
    );
  }

  @override
  $CollectionItemsTable createAlias(String alias) {
    return $CollectionItemsTable(attachedDatabase, alias);
  }
}

class CollectionItemRow extends DataClass
    implements Insertable<CollectionItemRow> {
  final int id;
  final int collectionId;
  final String mediaKey;
  const CollectionItemRow({
    required this.id,
    required this.collectionId,
    required this.mediaKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['collection_id'] = Variable<int>(collectionId);
    map['media_key'] = Variable<String>(mediaKey);
    return map;
  }

  CollectionItemsCompanion toCompanion(bool nullToAbsent) {
    return CollectionItemsCompanion(
      id: Value(id),
      collectionId: Value(collectionId),
      mediaKey: Value(mediaKey),
    );
  }

  factory CollectionItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionItemRow(
      id: serializer.fromJson<int>(json['id']),
      collectionId: serializer.fromJson<int>(json['collectionId']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'collectionId': serializer.toJson<int>(collectionId),
      'mediaKey': serializer.toJson<String>(mediaKey),
    };
  }

  CollectionItemRow copyWith({int? id, int? collectionId, String? mediaKey}) =>
      CollectionItemRow(
        id: id ?? this.id,
        collectionId: collectionId ?? this.collectionId,
        mediaKey: mediaKey ?? this.mediaKey,
      );
  CollectionItemRow copyWithCompanion(CollectionItemsCompanion data) {
    return CollectionItemRow(
      id: data.id.present ? data.id.value : this.id,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionItemRow(')
          ..write('id: $id, ')
          ..write('collectionId: $collectionId, ')
          ..write('mediaKey: $mediaKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, collectionId, mediaKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionItemRow &&
          other.id == this.id &&
          other.collectionId == this.collectionId &&
          other.mediaKey == this.mediaKey);
}

class CollectionItemsCompanion extends UpdateCompanion<CollectionItemRow> {
  final Value<int> id;
  final Value<int> collectionId;
  final Value<String> mediaKey;
  const CollectionItemsCompanion({
    this.id = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.mediaKey = const Value.absent(),
  });
  CollectionItemsCompanion.insert({
    this.id = const Value.absent(),
    required int collectionId,
    required String mediaKey,
  }) : collectionId = Value(collectionId),
       mediaKey = Value(mediaKey);
  static Insertable<CollectionItemRow> custom({
    Expression<int>? id,
    Expression<int>? collectionId,
    Expression<String>? mediaKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (collectionId != null) 'collection_id': collectionId,
      if (mediaKey != null) 'media_key': mediaKey,
    });
  }

  CollectionItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? collectionId,
    Value<String>? mediaKey,
  }) {
    return CollectionItemsCompanion(
      id: id ?? this.id,
      collectionId: collectionId ?? this.collectionId,
      mediaKey: mediaKey ?? this.mediaKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<int>(collectionId.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionItemsCompanion(')
          ..write('id: $id, ')
          ..write('collectionId: $collectionId, ')
          ..write('mediaKey: $mediaKey')
          ..write(')'))
        .toString();
  }
}

class $UserProfilesTable extends UserProfiles
    with TableInfo<$UserProfilesTable, UserProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settingsJsonMeta = const VerificationMeta(
    'settingsJson',
  );
  @override
  late final GeneratedColumn<String> settingsJson = GeneratedColumn<String>(
    'settings_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, settingsJson, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('settings_json')) {
      context.handle(
        _settingsJsonMeta,
        settingsJson.isAcceptableOrUnknown(
          data['settings_json']!,
          _settingsJsonMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      settingsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settings_json'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $UserProfilesTable createAlias(String alias) {
    return $UserProfilesTable(attachedDatabase, alias);
  }
}

class UserProfileRow extends DataClass implements Insertable<UserProfileRow> {
  final int id;
  final String name;
  final String settingsJson;
  final bool isActive;
  const UserProfileRow({
    required this.id,
    required this.name,
    required this.settingsJson,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['settings_json'] = Variable<String>(settingsJson);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      id: Value(id),
      name: Value(name),
      settingsJson: Value(settingsJson),
      isActive: Value(isActive),
    );
  }

  factory UserProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfileRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      settingsJson: serializer.fromJson<String>(json['settingsJson']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'settingsJson': serializer.toJson<String>(settingsJson),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  UserProfileRow copyWith({
    int? id,
    String? name,
    String? settingsJson,
    bool? isActive,
  }) => UserProfileRow(
    id: id ?? this.id,
    name: name ?? this.name,
    settingsJson: settingsJson ?? this.settingsJson,
    isActive: isActive ?? this.isActive,
  );
  UserProfileRow copyWithCompanion(UserProfilesCompanion data) {
    return UserProfileRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      settingsJson: data.settingsJson.present
          ? data.settingsJson.value
          : this.settingsJson,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfileRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('settingsJson: $settingsJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, settingsJson, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfileRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.settingsJson == this.settingsJson &&
          other.isActive == this.isActive);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfileRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> settingsJson;
  final Value<bool> isActive;
  const UserProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.settingsJson = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.settingsJson = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : name = Value(name);
  static Insertable<UserProfileRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? settingsJson,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (settingsJson != null) 'settings_json': settingsJson,
      if (isActive != null) 'is_active': isActive,
    });
  }

  UserProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? settingsJson,
    Value<bool>? isActive,
  }) {
    return UserProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      settingsJson: settingsJson ?? this.settingsJson,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (settingsJson.present) {
      map['settings_json'] = Variable<String>(settingsJson.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('settingsJson: $settingsJson, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $MusicQueuesTable extends MusicQueues
    with TableInfo<$MusicQueuesTable, MusicQueue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicQueuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceKindMeta = const VerificationMeta(
    'sourceKind',
  );
  @override
  late final GeneratedColumn<String> sourceKind = GeneratedColumn<String>(
    'source_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('custom'),
  );
  static const VerificationMeta _sourceRefMeta = const VerificationMeta(
    'sourceRef',
  );
  @override
  late final GeneratedColumn<String> sourceRef = GeneratedColumn<String>(
    'source_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta(
    'currentIndex',
  );
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _shuffleEnabledMeta = const VerificationMeta(
    'shuffleEnabled',
  );
  @override
  late final GeneratedColumn<bool> shuffleEnabled = GeneratedColumn<bool>(
    'shuffle_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shuffle_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _repeatModeMeta = const VerificationMeta(
    'repeatMode',
  );
  @override
  late final GeneratedColumn<String> repeatMode = GeneratedColumn<String>(
    'repeat_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('off'),
  );
  static const VerificationMeta _stopAfterCurrentMeta = const VerificationMeta(
    'stopAfterCurrent',
  );
  @override
  late final GeneratedColumn<bool> stopAfterCurrent = GeneratedColumn<bool>(
    'stop_after_current',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stop_after_current" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    sourceKind,
    sourceRef,
    currentIndex,
    positionMs,
    shuffleEnabled,
    repeatMode,
    stopAfterCurrent,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_queues';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicQueue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('source_kind')) {
      context.handle(
        _sourceKindMeta,
        sourceKind.isAcceptableOrUnknown(data['source_kind']!, _sourceKindMeta),
      );
    }
    if (data.containsKey('source_ref')) {
      context.handle(
        _sourceRefMeta,
        sourceRef.isAcceptableOrUnknown(data['source_ref']!, _sourceRefMeta),
      );
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(
          data['current_index']!,
          _currentIndexMeta,
        ),
      );
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('shuffle_enabled')) {
      context.handle(
        _shuffleEnabledMeta,
        shuffleEnabled.isAcceptableOrUnknown(
          data['shuffle_enabled']!,
          _shuffleEnabledMeta,
        ),
      );
    }
    if (data.containsKey('repeat_mode')) {
      context.handle(
        _repeatModeMeta,
        repeatMode.isAcceptableOrUnknown(data['repeat_mode']!, _repeatModeMeta),
      );
    }
    if (data.containsKey('stop_after_current')) {
      context.handle(
        _stopAfterCurrentMeta,
        stopAfterCurrent.isAcceptableOrUnknown(
          data['stop_after_current']!,
          _stopAfterCurrentMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MusicQueue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicQueue(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sourceKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_kind'],
      )!,
      sourceRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_ref'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      shuffleEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shuffle_enabled'],
      )!,
      repeatMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repeat_mode'],
      )!,
      stopAfterCurrent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stop_after_current'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MusicQueuesTable createAlias(String alias) {
    return $MusicQueuesTable(attachedDatabase, alias);
  }
}

class MusicQueue extends DataClass implements Insertable<MusicQueue> {
  final String id;
  final String name;
  final String sourceKind;
  final String sourceRef;
  final int currentIndex;
  final int positionMs;
  final bool shuffleEnabled;
  final String repeatMode;
  final bool stopAfterCurrent;
  final int updatedAt;
  const MusicQueue({
    required this.id,
    required this.name,
    required this.sourceKind,
    required this.sourceRef,
    required this.currentIndex,
    required this.positionMs,
    required this.shuffleEnabled,
    required this.repeatMode,
    required this.stopAfterCurrent,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['source_kind'] = Variable<String>(sourceKind);
    map['source_ref'] = Variable<String>(sourceRef);
    map['current_index'] = Variable<int>(currentIndex);
    map['position_ms'] = Variable<int>(positionMs);
    map['shuffle_enabled'] = Variable<bool>(shuffleEnabled);
    map['repeat_mode'] = Variable<String>(repeatMode);
    map['stop_after_current'] = Variable<bool>(stopAfterCurrent);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MusicQueuesCompanion toCompanion(bool nullToAbsent) {
    return MusicQueuesCompanion(
      id: Value(id),
      name: Value(name),
      sourceKind: Value(sourceKind),
      sourceRef: Value(sourceRef),
      currentIndex: Value(currentIndex),
      positionMs: Value(positionMs),
      shuffleEnabled: Value(shuffleEnabled),
      repeatMode: Value(repeatMode),
      stopAfterCurrent: Value(stopAfterCurrent),
      updatedAt: Value(updatedAt),
    );
  }

  factory MusicQueue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicQueue(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      sourceKind: serializer.fromJson<String>(json['sourceKind']),
      sourceRef: serializer.fromJson<String>(json['sourceRef']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      shuffleEnabled: serializer.fromJson<bool>(json['shuffleEnabled']),
      repeatMode: serializer.fromJson<String>(json['repeatMode']),
      stopAfterCurrent: serializer.fromJson<bool>(json['stopAfterCurrent']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'sourceKind': serializer.toJson<String>(sourceKind),
      'sourceRef': serializer.toJson<String>(sourceRef),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'positionMs': serializer.toJson<int>(positionMs),
      'shuffleEnabled': serializer.toJson<bool>(shuffleEnabled),
      'repeatMode': serializer.toJson<String>(repeatMode),
      'stopAfterCurrent': serializer.toJson<bool>(stopAfterCurrent),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MusicQueue copyWith({
    String? id,
    String? name,
    String? sourceKind,
    String? sourceRef,
    int? currentIndex,
    int? positionMs,
    bool? shuffleEnabled,
    String? repeatMode,
    bool? stopAfterCurrent,
    int? updatedAt,
  }) => MusicQueue(
    id: id ?? this.id,
    name: name ?? this.name,
    sourceKind: sourceKind ?? this.sourceKind,
    sourceRef: sourceRef ?? this.sourceRef,
    currentIndex: currentIndex ?? this.currentIndex,
    positionMs: positionMs ?? this.positionMs,
    shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
    repeatMode: repeatMode ?? this.repeatMode,
    stopAfterCurrent: stopAfterCurrent ?? this.stopAfterCurrent,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MusicQueue copyWithCompanion(MusicQueuesCompanion data) {
    return MusicQueue(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      sourceRef: data.sourceRef.present ? data.sourceRef.value : this.sourceRef,
      currentIndex: data.currentIndex.present
          ? data.currentIndex.value
          : this.currentIndex,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      shuffleEnabled: data.shuffleEnabled.present
          ? data.shuffleEnabled.value
          : this.shuffleEnabled,
      repeatMode: data.repeatMode.present
          ? data.repeatMode.value
          : this.repeatMode,
      stopAfterCurrent: data.stopAfterCurrent.present
          ? data.stopAfterCurrent.value
          : this.stopAfterCurrent,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicQueue(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('positionMs: $positionMs, ')
          ..write('shuffleEnabled: $shuffleEnabled, ')
          ..write('repeatMode: $repeatMode, ')
          ..write('stopAfterCurrent: $stopAfterCurrent, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    sourceKind,
    sourceRef,
    currentIndex,
    positionMs,
    shuffleEnabled,
    repeatMode,
    stopAfterCurrent,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicQueue &&
          other.id == this.id &&
          other.name == this.name &&
          other.sourceKind == this.sourceKind &&
          other.sourceRef == this.sourceRef &&
          other.currentIndex == this.currentIndex &&
          other.positionMs == this.positionMs &&
          other.shuffleEnabled == this.shuffleEnabled &&
          other.repeatMode == this.repeatMode &&
          other.stopAfterCurrent == this.stopAfterCurrent &&
          other.updatedAt == this.updatedAt);
}

class MusicQueuesCompanion extends UpdateCompanion<MusicQueue> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> sourceKind;
  final Value<String> sourceRef;
  final Value<int> currentIndex;
  final Value<int> positionMs;
  final Value<bool> shuffleEnabled;
  final Value<String> repeatMode;
  final Value<bool> stopAfterCurrent;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MusicQueuesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sourceKind = const Value.absent(),
    this.sourceRef = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.shuffleEnabled = const Value.absent(),
    this.repeatMode = const Value.absent(),
    this.stopAfterCurrent = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MusicQueuesCompanion.insert({
    required String id,
    required String name,
    this.sourceKind = const Value.absent(),
    this.sourceRef = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.shuffleEnabled = const Value.absent(),
    this.repeatMode = const Value.absent(),
    this.stopAfterCurrent = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<MusicQueue> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? sourceKind,
    Expression<String>? sourceRef,
    Expression<int>? currentIndex,
    Expression<int>? positionMs,
    Expression<bool>? shuffleEnabled,
    Expression<String>? repeatMode,
    Expression<bool>? stopAfterCurrent,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sourceKind != null) 'source_kind': sourceKind,
      if (sourceRef != null) 'source_ref': sourceRef,
      if (currentIndex != null) 'current_index': currentIndex,
      if (positionMs != null) 'position_ms': positionMs,
      if (shuffleEnabled != null) 'shuffle_enabled': shuffleEnabled,
      if (repeatMode != null) 'repeat_mode': repeatMode,
      if (stopAfterCurrent != null) 'stop_after_current': stopAfterCurrent,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MusicQueuesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? sourceKind,
    Value<String>? sourceRef,
    Value<int>? currentIndex,
    Value<int>? positionMs,
    Value<bool>? shuffleEnabled,
    Value<String>? repeatMode,
    Value<bool>? stopAfterCurrent,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MusicQueuesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      sourceKind: sourceKind ?? this.sourceKind,
      sourceRef: sourceRef ?? this.sourceRef,
      currentIndex: currentIndex ?? this.currentIndex,
      positionMs: positionMs ?? this.positionMs,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
      stopAfterCurrent: stopAfterCurrent ?? this.stopAfterCurrent,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(sourceKind.value);
    }
    if (sourceRef.present) {
      map['source_ref'] = Variable<String>(sourceRef.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (shuffleEnabled.present) {
      map['shuffle_enabled'] = Variable<bool>(shuffleEnabled.value);
    }
    if (repeatMode.present) {
      map['repeat_mode'] = Variable<String>(repeatMode.value);
    }
    if (stopAfterCurrent.present) {
      map['stop_after_current'] = Variable<bool>(stopAfterCurrent.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicQueuesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('positionMs: $positionMs, ')
          ..write('shuffleEnabled: $shuffleEnabled, ')
          ..write('repeatMode: $repeatMode, ')
          ..write('stopAfterCurrent: $stopAfterCurrent, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MusicQueueItemsTable extends MusicQueueItems
    with TableInfo<$MusicQueueItemsTable, MusicQueueItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicQueueItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _queueIdMeta = const VerificationMeta(
    'queueId',
  );
  @override
  late final GeneratedColumn<String> queueId = GeneratedColumn<String>(
    'queue_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleSnapshotMeta = const VerificationMeta(
    'titleSnapshot',
  );
  @override
  late final GeneratedColumn<String> titleSnapshot = GeneratedColumn<String>(
    'title_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    queueId,
    sortOrder,
    mediaKey,
    uri,
    titleSnapshot,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_queue_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicQueueItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('queue_id')) {
      context.handle(
        _queueIdMeta,
        queueId.isAcceptableOrUnknown(data['queue_id']!, _queueIdMeta),
      );
    } else if (isInserting) {
      context.missing(_queueIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('title_snapshot')) {
      context.handle(
        _titleSnapshotMeta,
        titleSnapshot.isAcceptableOrUnknown(
          data['title_snapshot']!,
          _titleSnapshotMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MusicQueueItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicQueueItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      queueId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}queue_id'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      titleSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_snapshot'],
      )!,
    );
  }

  @override
  $MusicQueueItemsTable createAlias(String alias) {
    return $MusicQueueItemsTable(attachedDatabase, alias);
  }
}

class MusicQueueItem extends DataClass implements Insertable<MusicQueueItem> {
  final int id;
  final String queueId;
  final int sortOrder;
  final String mediaKey;
  final String uri;
  final String titleSnapshot;
  const MusicQueueItem({
    required this.id,
    required this.queueId,
    required this.sortOrder,
    required this.mediaKey,
    required this.uri,
    required this.titleSnapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['queue_id'] = Variable<String>(queueId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['media_key'] = Variable<String>(mediaKey);
    map['uri'] = Variable<String>(uri);
    map['title_snapshot'] = Variable<String>(titleSnapshot);
    return map;
  }

  MusicQueueItemsCompanion toCompanion(bool nullToAbsent) {
    return MusicQueueItemsCompanion(
      id: Value(id),
      queueId: Value(queueId),
      sortOrder: Value(sortOrder),
      mediaKey: Value(mediaKey),
      uri: Value(uri),
      titleSnapshot: Value(titleSnapshot),
    );
  }

  factory MusicQueueItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicQueueItem(
      id: serializer.fromJson<int>(json['id']),
      queueId: serializer.fromJson<String>(json['queueId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      uri: serializer.fromJson<String>(json['uri']),
      titleSnapshot: serializer.fromJson<String>(json['titleSnapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'queueId': serializer.toJson<String>(queueId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'uri': serializer.toJson<String>(uri),
      'titleSnapshot': serializer.toJson<String>(titleSnapshot),
    };
  }

  MusicQueueItem copyWith({
    int? id,
    String? queueId,
    int? sortOrder,
    String? mediaKey,
    String? uri,
    String? titleSnapshot,
  }) => MusicQueueItem(
    id: id ?? this.id,
    queueId: queueId ?? this.queueId,
    sortOrder: sortOrder ?? this.sortOrder,
    mediaKey: mediaKey ?? this.mediaKey,
    uri: uri ?? this.uri,
    titleSnapshot: titleSnapshot ?? this.titleSnapshot,
  );
  MusicQueueItem copyWithCompanion(MusicQueueItemsCompanion data) {
    return MusicQueueItem(
      id: data.id.present ? data.id.value : this.id,
      queueId: data.queueId.present ? data.queueId.value : this.queueId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      uri: data.uri.present ? data.uri.value : this.uri,
      titleSnapshot: data.titleSnapshot.present
          ? data.titleSnapshot.value
          : this.titleSnapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicQueueItem(')
          ..write('id: $id, ')
          ..write('queueId: $queueId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('uri: $uri, ')
          ..write('titleSnapshot: $titleSnapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, queueId, sortOrder, mediaKey, uri, titleSnapshot);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicQueueItem &&
          other.id == this.id &&
          other.queueId == this.queueId &&
          other.sortOrder == this.sortOrder &&
          other.mediaKey == this.mediaKey &&
          other.uri == this.uri &&
          other.titleSnapshot == this.titleSnapshot);
}

class MusicQueueItemsCompanion extends UpdateCompanion<MusicQueueItem> {
  final Value<int> id;
  final Value<String> queueId;
  final Value<int> sortOrder;
  final Value<String> mediaKey;
  final Value<String> uri;
  final Value<String> titleSnapshot;
  const MusicQueueItemsCompanion({
    this.id = const Value.absent(),
    this.queueId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.uri = const Value.absent(),
    this.titleSnapshot = const Value.absent(),
  });
  MusicQueueItemsCompanion.insert({
    this.id = const Value.absent(),
    required String queueId,
    required int sortOrder,
    required String mediaKey,
    required String uri,
    this.titleSnapshot = const Value.absent(),
  }) : queueId = Value(queueId),
       sortOrder = Value(sortOrder),
       mediaKey = Value(mediaKey),
       uri = Value(uri);
  static Insertable<MusicQueueItem> custom({
    Expression<int>? id,
    Expression<String>? queueId,
    Expression<int>? sortOrder,
    Expression<String>? mediaKey,
    Expression<String>? uri,
    Expression<String>? titleSnapshot,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (queueId != null) 'queue_id': queueId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (mediaKey != null) 'media_key': mediaKey,
      if (uri != null) 'uri': uri,
      if (titleSnapshot != null) 'title_snapshot': titleSnapshot,
    });
  }

  MusicQueueItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? queueId,
    Value<int>? sortOrder,
    Value<String>? mediaKey,
    Value<String>? uri,
    Value<String>? titleSnapshot,
  }) {
    return MusicQueueItemsCompanion(
      id: id ?? this.id,
      queueId: queueId ?? this.queueId,
      sortOrder: sortOrder ?? this.sortOrder,
      mediaKey: mediaKey ?? this.mediaKey,
      uri: uri ?? this.uri,
      titleSnapshot: titleSnapshot ?? this.titleSnapshot,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (queueId.present) {
      map['queue_id'] = Variable<String>(queueId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (titleSnapshot.present) {
      map['title_snapshot'] = Variable<String>(titleSnapshot.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicQueueItemsCompanion(')
          ..write('id: $id, ')
          ..write('queueId: $queueId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('uri: $uri, ')
          ..write('titleSnapshot: $titleSnapshot')
          ..write(')'))
        .toString();
  }
}

class $MusicPlayLogsTable extends MusicPlayLogs
    with TableInfo<$MusicPlayLogsTable, MusicPlayLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicPlayLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playedAtMsMeta = const VerificationMeta(
    'playedAtMs',
  );
  @override
  late final GeneratedColumn<int> playedAtMs = GeneratedColumn<int>(
    'played_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listenedMsMeta = const VerificationMeta(
    'listenedMs',
  );
  @override
  late final GeneratedColumn<int> listenedMs = GeneratedColumn<int>(
    'listened_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _skippedMeta = const VerificationMeta(
    'skipped',
  );
  @override
  late final GeneratedColumn<bool> skipped = GeneratedColumn<bool>(
    'skipped',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("skipped" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    playedAtMs,
    listenedMs,
    completed,
    skipped,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_play_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicPlayLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('played_at_ms')) {
      context.handle(
        _playedAtMsMeta,
        playedAtMs.isAcceptableOrUnknown(
          data['played_at_ms']!,
          _playedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_playedAtMsMeta);
    }
    if (data.containsKey('listened_ms')) {
      context.handle(
        _listenedMsMeta,
        listenedMs.isAcceptableOrUnknown(data['listened_ms']!, _listenedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_listenedMsMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    }
    if (data.containsKey('skipped')) {
      context.handle(
        _skippedMeta,
        skipped.isAcceptableOrUnknown(data['skipped']!, _skippedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MusicPlayLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicPlayLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      playedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}played_at_ms'],
      )!,
      listenedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listened_ms'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
      skipped: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}skipped'],
      )!,
    );
  }

  @override
  $MusicPlayLogsTable createAlias(String alias) {
    return $MusicPlayLogsTable(attachedDatabase, alias);
  }
}

class MusicPlayLog extends DataClass implements Insertable<MusicPlayLog> {
  final int id;
  final String mediaKey;
  final int playedAtMs;
  final int listenedMs;
  final bool completed;
  final bool skipped;
  const MusicPlayLog({
    required this.id,
    required this.mediaKey,
    required this.playedAtMs,
    required this.listenedMs,
    required this.completed,
    required this.skipped,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['played_at_ms'] = Variable<int>(playedAtMs);
    map['listened_ms'] = Variable<int>(listenedMs);
    map['completed'] = Variable<bool>(completed);
    map['skipped'] = Variable<bool>(skipped);
    return map;
  }

  MusicPlayLogsCompanion toCompanion(bool nullToAbsent) {
    return MusicPlayLogsCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      playedAtMs: Value(playedAtMs),
      listenedMs: Value(listenedMs),
      completed: Value(completed),
      skipped: Value(skipped),
    );
  }

  factory MusicPlayLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicPlayLog(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      playedAtMs: serializer.fromJson<int>(json['playedAtMs']),
      listenedMs: serializer.fromJson<int>(json['listenedMs']),
      completed: serializer.fromJson<bool>(json['completed']),
      skipped: serializer.fromJson<bool>(json['skipped']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'playedAtMs': serializer.toJson<int>(playedAtMs),
      'listenedMs': serializer.toJson<int>(listenedMs),
      'completed': serializer.toJson<bool>(completed),
      'skipped': serializer.toJson<bool>(skipped),
    };
  }

  MusicPlayLog copyWith({
    int? id,
    String? mediaKey,
    int? playedAtMs,
    int? listenedMs,
    bool? completed,
    bool? skipped,
  }) => MusicPlayLog(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    playedAtMs: playedAtMs ?? this.playedAtMs,
    listenedMs: listenedMs ?? this.listenedMs,
    completed: completed ?? this.completed,
    skipped: skipped ?? this.skipped,
  );
  MusicPlayLog copyWithCompanion(MusicPlayLogsCompanion data) {
    return MusicPlayLog(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      playedAtMs: data.playedAtMs.present
          ? data.playedAtMs.value
          : this.playedAtMs,
      listenedMs: data.listenedMs.present
          ? data.listenedMs.value
          : this.listenedMs,
      completed: data.completed.present ? data.completed.value : this.completed,
      skipped: data.skipped.present ? data.skipped.value : this.skipped,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicPlayLog(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('playedAtMs: $playedAtMs, ')
          ..write('listenedMs: $listenedMs, ')
          ..write('completed: $completed, ')
          ..write('skipped: $skipped')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mediaKey, playedAtMs, listenedMs, completed, skipped);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicPlayLog &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.playedAtMs == this.playedAtMs &&
          other.listenedMs == this.listenedMs &&
          other.completed == this.completed &&
          other.skipped == this.skipped);
}

class MusicPlayLogsCompanion extends UpdateCompanion<MusicPlayLog> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<int> playedAtMs;
  final Value<int> listenedMs;
  final Value<bool> completed;
  final Value<bool> skipped;
  const MusicPlayLogsCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.playedAtMs = const Value.absent(),
    this.listenedMs = const Value.absent(),
    this.completed = const Value.absent(),
    this.skipped = const Value.absent(),
  });
  MusicPlayLogsCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required int playedAtMs,
    required int listenedMs,
    this.completed = const Value.absent(),
    this.skipped = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       playedAtMs = Value(playedAtMs),
       listenedMs = Value(listenedMs);
  static Insertable<MusicPlayLog> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<int>? playedAtMs,
    Expression<int>? listenedMs,
    Expression<bool>? completed,
    Expression<bool>? skipped,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (playedAtMs != null) 'played_at_ms': playedAtMs,
      if (listenedMs != null) 'listened_ms': listenedMs,
      if (completed != null) 'completed': completed,
      if (skipped != null) 'skipped': skipped,
    });
  }

  MusicPlayLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<int>? playedAtMs,
    Value<int>? listenedMs,
    Value<bool>? completed,
    Value<bool>? skipped,
  }) {
    return MusicPlayLogsCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      playedAtMs: playedAtMs ?? this.playedAtMs,
      listenedMs: listenedMs ?? this.listenedMs,
      completed: completed ?? this.completed,
      skipped: skipped ?? this.skipped,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (playedAtMs.present) {
      map['played_at_ms'] = Variable<int>(playedAtMs.value);
    }
    if (listenedMs.present) {
      map['listened_ms'] = Variable<int>(listenedMs.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (skipped.present) {
      map['skipped'] = Variable<bool>(skipped.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicPlayLogsCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('playedAtMs: $playedAtMs, ')
          ..write('listenedMs: $listenedMs, ')
          ..write('completed: $completed, ')
          ..write('skipped: $skipped')
          ..write(')'))
        .toString();
  }
}

class $TagEditHistoryTable extends TagEditHistory
    with TableInfo<$TagEditHistoryTable, TagEditHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagEditHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _beforeJsonMeta = const VerificationMeta(
    'beforeJson',
  );
  @override
  late final GeneratedColumn<String> beforeJson = GeneratedColumn<String>(
    'before_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _afterJsonMeta = const VerificationMeta(
    'afterJson',
  );
  @override
  late final GeneratedColumn<String> afterJson = GeneratedColumn<String>(
    'after_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _editedAtMsMeta = const VerificationMeta(
    'editedAtMs',
  );
  @override
  late final GeneratedColumn<int> editedAtMs = GeneratedColumn<int>(
    'edited_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revertedMeta = const VerificationMeta(
    'reverted',
  );
  @override
  late final GeneratedColumn<bool> reverted = GeneratedColumn<bool>(
    'reverted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reverted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    filePath,
    beforeJson,
    afterJson,
    editedAtMs,
    reverted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tag_edit_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagEditHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('before_json')) {
      context.handle(
        _beforeJsonMeta,
        beforeJson.isAcceptableOrUnknown(data['before_json']!, _beforeJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_beforeJsonMeta);
    }
    if (data.containsKey('after_json')) {
      context.handle(
        _afterJsonMeta,
        afterJson.isAcceptableOrUnknown(data['after_json']!, _afterJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_afterJsonMeta);
    }
    if (data.containsKey('edited_at_ms')) {
      context.handle(
        _editedAtMsMeta,
        editedAtMs.isAcceptableOrUnknown(
          data['edited_at_ms']!,
          _editedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_editedAtMsMeta);
    }
    if (data.containsKey('reverted')) {
      context.handle(
        _revertedMeta,
        reverted.isAcceptableOrUnknown(data['reverted']!, _revertedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagEditHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagEditHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      beforeJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}before_json'],
      )!,
      afterJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}after_json'],
      )!,
      editedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}edited_at_ms'],
      )!,
      reverted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reverted'],
      )!,
    );
  }

  @override
  $TagEditHistoryTable createAlias(String alias) {
    return $TagEditHistoryTable(attachedDatabase, alias);
  }
}

class TagEditHistoryData extends DataClass
    implements Insertable<TagEditHistoryData> {
  final int id;
  final String mediaKey;
  final String filePath;
  final String beforeJson;
  final String afterJson;
  final int editedAtMs;
  final bool reverted;
  const TagEditHistoryData({
    required this.id,
    required this.mediaKey,
    required this.filePath,
    required this.beforeJson,
    required this.afterJson,
    required this.editedAtMs,
    required this.reverted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['file_path'] = Variable<String>(filePath);
    map['before_json'] = Variable<String>(beforeJson);
    map['after_json'] = Variable<String>(afterJson);
    map['edited_at_ms'] = Variable<int>(editedAtMs);
    map['reverted'] = Variable<bool>(reverted);
    return map;
  }

  TagEditHistoryCompanion toCompanion(bool nullToAbsent) {
    return TagEditHistoryCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      filePath: Value(filePath),
      beforeJson: Value(beforeJson),
      afterJson: Value(afterJson),
      editedAtMs: Value(editedAtMs),
      reverted: Value(reverted),
    );
  }

  factory TagEditHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagEditHistoryData(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      filePath: serializer.fromJson<String>(json['filePath']),
      beforeJson: serializer.fromJson<String>(json['beforeJson']),
      afterJson: serializer.fromJson<String>(json['afterJson']),
      editedAtMs: serializer.fromJson<int>(json['editedAtMs']),
      reverted: serializer.fromJson<bool>(json['reverted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'filePath': serializer.toJson<String>(filePath),
      'beforeJson': serializer.toJson<String>(beforeJson),
      'afterJson': serializer.toJson<String>(afterJson),
      'editedAtMs': serializer.toJson<int>(editedAtMs),
      'reverted': serializer.toJson<bool>(reverted),
    };
  }

  TagEditHistoryData copyWith({
    int? id,
    String? mediaKey,
    String? filePath,
    String? beforeJson,
    String? afterJson,
    int? editedAtMs,
    bool? reverted,
  }) => TagEditHistoryData(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    filePath: filePath ?? this.filePath,
    beforeJson: beforeJson ?? this.beforeJson,
    afterJson: afterJson ?? this.afterJson,
    editedAtMs: editedAtMs ?? this.editedAtMs,
    reverted: reverted ?? this.reverted,
  );
  TagEditHistoryData copyWithCompanion(TagEditHistoryCompanion data) {
    return TagEditHistoryData(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      beforeJson: data.beforeJson.present
          ? data.beforeJson.value
          : this.beforeJson,
      afterJson: data.afterJson.present ? data.afterJson.value : this.afterJson,
      editedAtMs: data.editedAtMs.present
          ? data.editedAtMs.value
          : this.editedAtMs,
      reverted: data.reverted.present ? data.reverted.value : this.reverted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagEditHistoryData(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('filePath: $filePath, ')
          ..write('beforeJson: $beforeJson, ')
          ..write('afterJson: $afterJson, ')
          ..write('editedAtMs: $editedAtMs, ')
          ..write('reverted: $reverted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaKey,
    filePath,
    beforeJson,
    afterJson,
    editedAtMs,
    reverted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagEditHistoryData &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.filePath == this.filePath &&
          other.beforeJson == this.beforeJson &&
          other.afterJson == this.afterJson &&
          other.editedAtMs == this.editedAtMs &&
          other.reverted == this.reverted);
}

class TagEditHistoryCompanion extends UpdateCompanion<TagEditHistoryData> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<String> filePath;
  final Value<String> beforeJson;
  final Value<String> afterJson;
  final Value<int> editedAtMs;
  final Value<bool> reverted;
  const TagEditHistoryCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.filePath = const Value.absent(),
    this.beforeJson = const Value.absent(),
    this.afterJson = const Value.absent(),
    this.editedAtMs = const Value.absent(),
    this.reverted = const Value.absent(),
  });
  TagEditHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required String filePath,
    required String beforeJson,
    required String afterJson,
    required int editedAtMs,
    this.reverted = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       filePath = Value(filePath),
       beforeJson = Value(beforeJson),
       afterJson = Value(afterJson),
       editedAtMs = Value(editedAtMs);
  static Insertable<TagEditHistoryData> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<String>? filePath,
    Expression<String>? beforeJson,
    Expression<String>? afterJson,
    Expression<int>? editedAtMs,
    Expression<bool>? reverted,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (filePath != null) 'file_path': filePath,
      if (beforeJson != null) 'before_json': beforeJson,
      if (afterJson != null) 'after_json': afterJson,
      if (editedAtMs != null) 'edited_at_ms': editedAtMs,
      if (reverted != null) 'reverted': reverted,
    });
  }

  TagEditHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<String>? filePath,
    Value<String>? beforeJson,
    Value<String>? afterJson,
    Value<int>? editedAtMs,
    Value<bool>? reverted,
  }) {
    return TagEditHistoryCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      filePath: filePath ?? this.filePath,
      beforeJson: beforeJson ?? this.beforeJson,
      afterJson: afterJson ?? this.afterJson,
      editedAtMs: editedAtMs ?? this.editedAtMs,
      reverted: reverted ?? this.reverted,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (beforeJson.present) {
      map['before_json'] = Variable<String>(beforeJson.value);
    }
    if (afterJson.present) {
      map['after_json'] = Variable<String>(afterJson.value);
    }
    if (editedAtMs.present) {
      map['edited_at_ms'] = Variable<int>(editedAtMs.value);
    }
    if (reverted.present) {
      map['reverted'] = Variable<bool>(reverted.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagEditHistoryCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('filePath: $filePath, ')
          ..write('beforeJson: $beforeJson, ')
          ..write('afterJson: $afterJson, ')
          ..write('editedAtMs: $editedAtMs, ')
          ..write('reverted: $reverted')
          ..write(')'))
        .toString();
  }
}

class $DeviceEqProfilesTable extends DeviceEqProfiles
    with TableInfo<$DeviceEqProfilesTable, DeviceEqProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceEqProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceKeyMeta = const VerificationMeta(
    'deviceKey',
  );
  @override
  late final GeneratedColumn<String> deviceKey = GeneratedColumn<String>(
    'device_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceLabelMeta = const VerificationMeta(
    'deviceLabel',
  );
  @override
  late final GeneratedColumn<String> deviceLabel = GeneratedColumn<String>(
    'device_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeTypeMeta = const VerificationMeta(
    'routeType',
  );
  @override
  late final GeneratedColumn<String> routeType = GeneratedColumn<String>(
    'route_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presetNameMeta = const VerificationMeta(
    'presetName',
  );
  @override
  late final GeneratedColumn<String> presetName = GeneratedColumn<String>(
    'preset_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Flat'),
  );
  static const VerificationMeta _bandsJsonMeta = const VerificationMeta(
    'bandsJson',
  );
  @override
  late final GeneratedColumn<String> bandsJson = GeneratedColumn<String>(
    'bands_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[0,0,0,0,0]'),
  );
  static const VerificationMeta _bassMeta = const VerificationMeta('bass');
  @override
  late final GeneratedColumn<int> bass = GeneratedColumn<int>(
    'bass',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _virtualizerMeta = const VerificationMeta(
    'virtualizer',
  );
  @override
  late final GeneratedColumn<int> virtualizer = GeneratedColumn<int>(
    'virtualizer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _boostMeta = const VerificationMeta('boost');
  @override
  late final GeneratedColumn<int> boost = GeneratedColumn<int>(
    'boost',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(100),
  );
  static const VerificationMeta _limiterMeta = const VerificationMeta(
    'limiter',
  );
  @override
  late final GeneratedColumn<bool> limiter = GeneratedColumn<bool>(
    'limiter',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("limiter" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _autoLevelMeta = const VerificationMeta(
    'autoLevel',
  );
  @override
  late final GeneratedColumn<bool> autoLevel = GeneratedColumn<bool>(
    'auto_level',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_level" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _denoiseMeta = const VerificationMeta(
    'denoise',
  );
  @override
  late final GeneratedColumn<bool> denoise = GeneratedColumn<bool>(
    'denoise',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("denoise" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceKey,
    deviceLabel,
    routeType,
    presetName,
    bandsJson,
    bass,
    virtualizer,
    boost,
    limiter,
    autoLevel,
    denoise,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_eq_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceEqProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_key')) {
      context.handle(
        _deviceKeyMeta,
        deviceKey.isAcceptableOrUnknown(data['device_key']!, _deviceKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceKeyMeta);
    }
    if (data.containsKey('device_label')) {
      context.handle(
        _deviceLabelMeta,
        deviceLabel.isAcceptableOrUnknown(
          data['device_label']!,
          _deviceLabelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deviceLabelMeta);
    }
    if (data.containsKey('route_type')) {
      context.handle(
        _routeTypeMeta,
        routeType.isAcceptableOrUnknown(data['route_type']!, _routeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_routeTypeMeta);
    }
    if (data.containsKey('preset_name')) {
      context.handle(
        _presetNameMeta,
        presetName.isAcceptableOrUnknown(data['preset_name']!, _presetNameMeta),
      );
    }
    if (data.containsKey('bands_json')) {
      context.handle(
        _bandsJsonMeta,
        bandsJson.isAcceptableOrUnknown(data['bands_json']!, _bandsJsonMeta),
      );
    }
    if (data.containsKey('bass')) {
      context.handle(
        _bassMeta,
        bass.isAcceptableOrUnknown(data['bass']!, _bassMeta),
      );
    }
    if (data.containsKey('virtualizer')) {
      context.handle(
        _virtualizerMeta,
        virtualizer.isAcceptableOrUnknown(
          data['virtualizer']!,
          _virtualizerMeta,
        ),
      );
    }
    if (data.containsKey('boost')) {
      context.handle(
        _boostMeta,
        boost.isAcceptableOrUnknown(data['boost']!, _boostMeta),
      );
    }
    if (data.containsKey('limiter')) {
      context.handle(
        _limiterMeta,
        limiter.isAcceptableOrUnknown(data['limiter']!, _limiterMeta),
      );
    }
    if (data.containsKey('auto_level')) {
      context.handle(
        _autoLevelMeta,
        autoLevel.isAcceptableOrUnknown(data['auto_level']!, _autoLevelMeta),
      );
    }
    if (data.containsKey('denoise')) {
      context.handle(
        _denoiseMeta,
        denoise.isAcceptableOrUnknown(data['denoise']!, _denoiseMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceKey};
  @override
  DeviceEqProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceEqProfile(
      deviceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_key'],
      )!,
      deviceLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_label'],
      )!,
      routeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_type'],
      )!,
      presetName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preset_name'],
      )!,
      bandsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bands_json'],
      )!,
      bass: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bass'],
      )!,
      virtualizer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}virtualizer'],
      )!,
      boost: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}boost'],
      )!,
      limiter: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}limiter'],
      )!,
      autoLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_level'],
      )!,
      denoise: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}denoise'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $DeviceEqProfilesTable createAlias(String alias) {
    return $DeviceEqProfilesTable(attachedDatabase, alias);
  }
}

class DeviceEqProfile extends DataClass implements Insertable<DeviceEqProfile> {
  final String deviceKey;
  final String deviceLabel;
  final String routeType;
  final String presetName;
  final String bandsJson;
  final int bass;
  final int virtualizer;
  final int boost;
  final bool limiter;
  final bool autoLevel;
  final bool denoise;
  final int updatedAtMs;
  const DeviceEqProfile({
    required this.deviceKey,
    required this.deviceLabel,
    required this.routeType,
    required this.presetName,
    required this.bandsJson,
    required this.bass,
    required this.virtualizer,
    required this.boost,
    required this.limiter,
    required this.autoLevel,
    required this.denoise,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_key'] = Variable<String>(deviceKey);
    map['device_label'] = Variable<String>(deviceLabel);
    map['route_type'] = Variable<String>(routeType);
    map['preset_name'] = Variable<String>(presetName);
    map['bands_json'] = Variable<String>(bandsJson);
    map['bass'] = Variable<int>(bass);
    map['virtualizer'] = Variable<int>(virtualizer);
    map['boost'] = Variable<int>(boost);
    map['limiter'] = Variable<bool>(limiter);
    map['auto_level'] = Variable<bool>(autoLevel);
    map['denoise'] = Variable<bool>(denoise);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  DeviceEqProfilesCompanion toCompanion(bool nullToAbsent) {
    return DeviceEqProfilesCompanion(
      deviceKey: Value(deviceKey),
      deviceLabel: Value(deviceLabel),
      routeType: Value(routeType),
      presetName: Value(presetName),
      bandsJson: Value(bandsJson),
      bass: Value(bass),
      virtualizer: Value(virtualizer),
      boost: Value(boost),
      limiter: Value(limiter),
      autoLevel: Value(autoLevel),
      denoise: Value(denoise),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory DeviceEqProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceEqProfile(
      deviceKey: serializer.fromJson<String>(json['deviceKey']),
      deviceLabel: serializer.fromJson<String>(json['deviceLabel']),
      routeType: serializer.fromJson<String>(json['routeType']),
      presetName: serializer.fromJson<String>(json['presetName']),
      bandsJson: serializer.fromJson<String>(json['bandsJson']),
      bass: serializer.fromJson<int>(json['bass']),
      virtualizer: serializer.fromJson<int>(json['virtualizer']),
      boost: serializer.fromJson<int>(json['boost']),
      limiter: serializer.fromJson<bool>(json['limiter']),
      autoLevel: serializer.fromJson<bool>(json['autoLevel']),
      denoise: serializer.fromJson<bool>(json['denoise']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceKey': serializer.toJson<String>(deviceKey),
      'deviceLabel': serializer.toJson<String>(deviceLabel),
      'routeType': serializer.toJson<String>(routeType),
      'presetName': serializer.toJson<String>(presetName),
      'bandsJson': serializer.toJson<String>(bandsJson),
      'bass': serializer.toJson<int>(bass),
      'virtualizer': serializer.toJson<int>(virtualizer),
      'boost': serializer.toJson<int>(boost),
      'limiter': serializer.toJson<bool>(limiter),
      'autoLevel': serializer.toJson<bool>(autoLevel),
      'denoise': serializer.toJson<bool>(denoise),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  DeviceEqProfile copyWith({
    String? deviceKey,
    String? deviceLabel,
    String? routeType,
    String? presetName,
    String? bandsJson,
    int? bass,
    int? virtualizer,
    int? boost,
    bool? limiter,
    bool? autoLevel,
    bool? denoise,
    int? updatedAtMs,
  }) => DeviceEqProfile(
    deviceKey: deviceKey ?? this.deviceKey,
    deviceLabel: deviceLabel ?? this.deviceLabel,
    routeType: routeType ?? this.routeType,
    presetName: presetName ?? this.presetName,
    bandsJson: bandsJson ?? this.bandsJson,
    bass: bass ?? this.bass,
    virtualizer: virtualizer ?? this.virtualizer,
    boost: boost ?? this.boost,
    limiter: limiter ?? this.limiter,
    autoLevel: autoLevel ?? this.autoLevel,
    denoise: denoise ?? this.denoise,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  DeviceEqProfile copyWithCompanion(DeviceEqProfilesCompanion data) {
    return DeviceEqProfile(
      deviceKey: data.deviceKey.present ? data.deviceKey.value : this.deviceKey,
      deviceLabel: data.deviceLabel.present
          ? data.deviceLabel.value
          : this.deviceLabel,
      routeType: data.routeType.present ? data.routeType.value : this.routeType,
      presetName: data.presetName.present
          ? data.presetName.value
          : this.presetName,
      bandsJson: data.bandsJson.present ? data.bandsJson.value : this.bandsJson,
      bass: data.bass.present ? data.bass.value : this.bass,
      virtualizer: data.virtualizer.present
          ? data.virtualizer.value
          : this.virtualizer,
      boost: data.boost.present ? data.boost.value : this.boost,
      limiter: data.limiter.present ? data.limiter.value : this.limiter,
      autoLevel: data.autoLevel.present ? data.autoLevel.value : this.autoLevel,
      denoise: data.denoise.present ? data.denoise.value : this.denoise,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceEqProfile(')
          ..write('deviceKey: $deviceKey, ')
          ..write('deviceLabel: $deviceLabel, ')
          ..write('routeType: $routeType, ')
          ..write('presetName: $presetName, ')
          ..write('bandsJson: $bandsJson, ')
          ..write('bass: $bass, ')
          ..write('virtualizer: $virtualizer, ')
          ..write('boost: $boost, ')
          ..write('limiter: $limiter, ')
          ..write('autoLevel: $autoLevel, ')
          ..write('denoise: $denoise, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceKey,
    deviceLabel,
    routeType,
    presetName,
    bandsJson,
    bass,
    virtualizer,
    boost,
    limiter,
    autoLevel,
    denoise,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceEqProfile &&
          other.deviceKey == this.deviceKey &&
          other.deviceLabel == this.deviceLabel &&
          other.routeType == this.routeType &&
          other.presetName == this.presetName &&
          other.bandsJson == this.bandsJson &&
          other.bass == this.bass &&
          other.virtualizer == this.virtualizer &&
          other.boost == this.boost &&
          other.limiter == this.limiter &&
          other.autoLevel == this.autoLevel &&
          other.denoise == this.denoise &&
          other.updatedAtMs == this.updatedAtMs);
}

class DeviceEqProfilesCompanion extends UpdateCompanion<DeviceEqProfile> {
  final Value<String> deviceKey;
  final Value<String> deviceLabel;
  final Value<String> routeType;
  final Value<String> presetName;
  final Value<String> bandsJson;
  final Value<int> bass;
  final Value<int> virtualizer;
  final Value<int> boost;
  final Value<bool> limiter;
  final Value<bool> autoLevel;
  final Value<bool> denoise;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const DeviceEqProfilesCompanion({
    this.deviceKey = const Value.absent(),
    this.deviceLabel = const Value.absent(),
    this.routeType = const Value.absent(),
    this.presetName = const Value.absent(),
    this.bandsJson = const Value.absent(),
    this.bass = const Value.absent(),
    this.virtualizer = const Value.absent(),
    this.boost = const Value.absent(),
    this.limiter = const Value.absent(),
    this.autoLevel = const Value.absent(),
    this.denoise = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceEqProfilesCompanion.insert({
    required String deviceKey,
    required String deviceLabel,
    required String routeType,
    this.presetName = const Value.absent(),
    this.bandsJson = const Value.absent(),
    this.bass = const Value.absent(),
    this.virtualizer = const Value.absent(),
    this.boost = const Value.absent(),
    this.limiter = const Value.absent(),
    this.autoLevel = const Value.absent(),
    this.denoise = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : deviceKey = Value(deviceKey),
       deviceLabel = Value(deviceLabel),
       routeType = Value(routeType),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<DeviceEqProfile> custom({
    Expression<String>? deviceKey,
    Expression<String>? deviceLabel,
    Expression<String>? routeType,
    Expression<String>? presetName,
    Expression<String>? bandsJson,
    Expression<int>? bass,
    Expression<int>? virtualizer,
    Expression<int>? boost,
    Expression<bool>? limiter,
    Expression<bool>? autoLevel,
    Expression<bool>? denoise,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceKey != null) 'device_key': deviceKey,
      if (deviceLabel != null) 'device_label': deviceLabel,
      if (routeType != null) 'route_type': routeType,
      if (presetName != null) 'preset_name': presetName,
      if (bandsJson != null) 'bands_json': bandsJson,
      if (bass != null) 'bass': bass,
      if (virtualizer != null) 'virtualizer': virtualizer,
      if (boost != null) 'boost': boost,
      if (limiter != null) 'limiter': limiter,
      if (autoLevel != null) 'auto_level': autoLevel,
      if (denoise != null) 'denoise': denoise,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceEqProfilesCompanion copyWith({
    Value<String>? deviceKey,
    Value<String>? deviceLabel,
    Value<String>? routeType,
    Value<String>? presetName,
    Value<String>? bandsJson,
    Value<int>? bass,
    Value<int>? virtualizer,
    Value<int>? boost,
    Value<bool>? limiter,
    Value<bool>? autoLevel,
    Value<bool>? denoise,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return DeviceEqProfilesCompanion(
      deviceKey: deviceKey ?? this.deviceKey,
      deviceLabel: deviceLabel ?? this.deviceLabel,
      routeType: routeType ?? this.routeType,
      presetName: presetName ?? this.presetName,
      bandsJson: bandsJson ?? this.bandsJson,
      bass: bass ?? this.bass,
      virtualizer: virtualizer ?? this.virtualizer,
      boost: boost ?? this.boost,
      limiter: limiter ?? this.limiter,
      autoLevel: autoLevel ?? this.autoLevel,
      denoise: denoise ?? this.denoise,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceKey.present) {
      map['device_key'] = Variable<String>(deviceKey.value);
    }
    if (deviceLabel.present) {
      map['device_label'] = Variable<String>(deviceLabel.value);
    }
    if (routeType.present) {
      map['route_type'] = Variable<String>(routeType.value);
    }
    if (presetName.present) {
      map['preset_name'] = Variable<String>(presetName.value);
    }
    if (bandsJson.present) {
      map['bands_json'] = Variable<String>(bandsJson.value);
    }
    if (bass.present) {
      map['bass'] = Variable<int>(bass.value);
    }
    if (virtualizer.present) {
      map['virtualizer'] = Variable<int>(virtualizer.value);
    }
    if (boost.present) {
      map['boost'] = Variable<int>(boost.value);
    }
    if (limiter.present) {
      map['limiter'] = Variable<bool>(limiter.value);
    }
    if (autoLevel.present) {
      map['auto_level'] = Variable<bool>(autoLevel.value);
    }
    if (denoise.present) {
      map['denoise'] = Variable<bool>(denoise.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceEqProfilesCompanion(')
          ..write('deviceKey: $deviceKey, ')
          ..write('deviceLabel: $deviceLabel, ')
          ..write('routeType: $routeType, ')
          ..write('presetName: $presetName, ')
          ..write('bandsJson: $bandsJson, ')
          ..write('bass: $bass, ')
          ..write('virtualizer: $virtualizer, ')
          ..write('boost: $boost, ')
          ..write('limiter: $limiter, ')
          ..write('autoLevel: $autoLevel, ')
          ..write('denoise: $denoise, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackSpeedPrefsTable extends TrackSpeedPrefs
    with TableInfo<$TrackSpeedPrefsTable, TrackSpeedPref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackSpeedPrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _speechModeMeta = const VerificationMeta(
    'speechMode',
  );
  @override
  late final GeneratedColumn<bool> speechMode = GeneratedColumn<bool>(
    'speech_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("speech_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rememberPositionMeta = const VerificationMeta(
    'rememberPosition',
  );
  @override
  late final GeneratedColumn<bool> rememberPosition = GeneratedColumn<bool>(
    'remember_position',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remember_position" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _resumePositionMsMeta = const VerificationMeta(
    'resumePositionMs',
  );
  @override
  late final GeneratedColumn<int> resumePositionMs = GeneratedColumn<int>(
    'resume_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaKey,
    speed,
    speechMode,
    rememberPosition,
    resumePositionMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_speed_prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackSpeedPref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('speech_mode')) {
      context.handle(
        _speechModeMeta,
        speechMode.isAcceptableOrUnknown(data['speech_mode']!, _speechModeMeta),
      );
    }
    if (data.containsKey('remember_position')) {
      context.handle(
        _rememberPositionMeta,
        rememberPosition.isAcceptableOrUnknown(
          data['remember_position']!,
          _rememberPositionMeta,
        ),
      );
    }
    if (data.containsKey('resume_position_ms')) {
      context.handle(
        _resumePositionMsMeta,
        resumePositionMs.isAcceptableOrUnknown(
          data['resume_position_ms']!,
          _resumePositionMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  TrackSpeedPref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackSpeedPref(
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      )!,
      speechMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}speech_mode'],
      )!,
      rememberPosition: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remember_position'],
      )!,
      resumePositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resume_position_ms'],
      )!,
    );
  }

  @override
  $TrackSpeedPrefsTable createAlias(String alias) {
    return $TrackSpeedPrefsTable(attachedDatabase, alias);
  }
}

class TrackSpeedPref extends DataClass implements Insertable<TrackSpeedPref> {
  final String mediaKey;
  final double speed;
  final bool speechMode;
  final bool rememberPosition;
  final int resumePositionMs;
  const TrackSpeedPref({
    required this.mediaKey,
    required this.speed,
    required this.speechMode,
    required this.rememberPosition,
    required this.resumePositionMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['speed'] = Variable<double>(speed);
    map['speech_mode'] = Variable<bool>(speechMode);
    map['remember_position'] = Variable<bool>(rememberPosition);
    map['resume_position_ms'] = Variable<int>(resumePositionMs);
    return map;
  }

  TrackSpeedPrefsCompanion toCompanion(bool nullToAbsent) {
    return TrackSpeedPrefsCompanion(
      mediaKey: Value(mediaKey),
      speed: Value(speed),
      speechMode: Value(speechMode),
      rememberPosition: Value(rememberPosition),
      resumePositionMs: Value(resumePositionMs),
    );
  }

  factory TrackSpeedPref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackSpeedPref(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      speed: serializer.fromJson<double>(json['speed']),
      speechMode: serializer.fromJson<bool>(json['speechMode']),
      rememberPosition: serializer.fromJson<bool>(json['rememberPosition']),
      resumePositionMs: serializer.fromJson<int>(json['resumePositionMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'speed': serializer.toJson<double>(speed),
      'speechMode': serializer.toJson<bool>(speechMode),
      'rememberPosition': serializer.toJson<bool>(rememberPosition),
      'resumePositionMs': serializer.toJson<int>(resumePositionMs),
    };
  }

  TrackSpeedPref copyWith({
    String? mediaKey,
    double? speed,
    bool? speechMode,
    bool? rememberPosition,
    int? resumePositionMs,
  }) => TrackSpeedPref(
    mediaKey: mediaKey ?? this.mediaKey,
    speed: speed ?? this.speed,
    speechMode: speechMode ?? this.speechMode,
    rememberPosition: rememberPosition ?? this.rememberPosition,
    resumePositionMs: resumePositionMs ?? this.resumePositionMs,
  );
  TrackSpeedPref copyWithCompanion(TrackSpeedPrefsCompanion data) {
    return TrackSpeedPref(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      speed: data.speed.present ? data.speed.value : this.speed,
      speechMode: data.speechMode.present
          ? data.speechMode.value
          : this.speechMode,
      rememberPosition: data.rememberPosition.present
          ? data.rememberPosition.value
          : this.rememberPosition,
      resumePositionMs: data.resumePositionMs.present
          ? data.resumePositionMs.value
          : this.resumePositionMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackSpeedPref(')
          ..write('mediaKey: $mediaKey, ')
          ..write('speed: $speed, ')
          ..write('speechMode: $speechMode, ')
          ..write('rememberPosition: $rememberPosition, ')
          ..write('resumePositionMs: $resumePositionMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaKey,
    speed,
    speechMode,
    rememberPosition,
    resumePositionMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackSpeedPref &&
          other.mediaKey == this.mediaKey &&
          other.speed == this.speed &&
          other.speechMode == this.speechMode &&
          other.rememberPosition == this.rememberPosition &&
          other.resumePositionMs == this.resumePositionMs);
}

class TrackSpeedPrefsCompanion extends UpdateCompanion<TrackSpeedPref> {
  final Value<String> mediaKey;
  final Value<double> speed;
  final Value<bool> speechMode;
  final Value<bool> rememberPosition;
  final Value<int> resumePositionMs;
  final Value<int> rowid;
  const TrackSpeedPrefsCompanion({
    this.mediaKey = const Value.absent(),
    this.speed = const Value.absent(),
    this.speechMode = const Value.absent(),
    this.rememberPosition = const Value.absent(),
    this.resumePositionMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackSpeedPrefsCompanion.insert({
    required String mediaKey,
    this.speed = const Value.absent(),
    this.speechMode = const Value.absent(),
    this.rememberPosition = const Value.absent(),
    this.resumePositionMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<TrackSpeedPref> custom({
    Expression<String>? mediaKey,
    Expression<double>? speed,
    Expression<bool>? speechMode,
    Expression<bool>? rememberPosition,
    Expression<int>? resumePositionMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (speed != null) 'speed': speed,
      if (speechMode != null) 'speech_mode': speechMode,
      if (rememberPosition != null) 'remember_position': rememberPosition,
      if (resumePositionMs != null) 'resume_position_ms': resumePositionMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackSpeedPrefsCompanion copyWith({
    Value<String>? mediaKey,
    Value<double>? speed,
    Value<bool>? speechMode,
    Value<bool>? rememberPosition,
    Value<int>? resumePositionMs,
    Value<int>? rowid,
  }) {
    return TrackSpeedPrefsCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      speed: speed ?? this.speed,
      speechMode: speechMode ?? this.speechMode,
      rememberPosition: rememberPosition ?? this.rememberPosition,
      resumePositionMs: resumePositionMs ?? this.resumePositionMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (speechMode.present) {
      map['speech_mode'] = Variable<bool>(speechMode.value);
    }
    if (rememberPosition.present) {
      map['remember_position'] = Variable<bool>(rememberPosition.value);
    }
    if (resumePositionMs.present) {
      map['resume_position_ms'] = Variable<int>(resumePositionMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackSpeedPrefsCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('speed: $speed, ')
          ..write('speechMode: $speechMode, ')
          ..write('rememberPosition: $rememberPosition, ')
          ..write('resumePositionMs: $resumePositionMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReplayGainCacheTable extends ReplayGainCache
    with TableInfo<$ReplayGainCacheTable, ReplayGainCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReplayGainCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaKeyMeta = const VerificationMeta(
    'mediaKey',
  );
  @override
  late final GeneratedColumn<String> mediaKey = GeneratedColumn<String>(
    'media_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackGainDbMeta = const VerificationMeta(
    'trackGainDb',
  );
  @override
  late final GeneratedColumn<double> trackGainDb = GeneratedColumn<double>(
    'track_gain_db',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _trackPeakMeta = const VerificationMeta(
    'trackPeak',
  );
  @override
  late final GeneratedColumn<double> trackPeak = GeneratedColumn<double>(
    'track_peak',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _albumGainDbMeta = const VerificationMeta(
    'albumGainDb',
  );
  @override
  late final GeneratedColumn<double> albumGainDb = GeneratedColumn<double>(
    'album_gain_db',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _albumPeakMeta = const VerificationMeta(
    'albumPeak',
  );
  @override
  late final GeneratedColumn<double> albumPeak = GeneratedColumn<double>(
    'album_peak',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('estimated'),
  );
  static const VerificationMeta _scannedAtMsMeta = const VerificationMeta(
    'scannedAtMs',
  );
  @override
  late final GeneratedColumn<int> scannedAtMs = GeneratedColumn<int>(
    'scanned_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaKey,
    trackGainDb,
    trackPeak,
    albumGainDb,
    albumPeak,
    source,
    scannedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'replay_gain_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReplayGainCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_key')) {
      context.handle(
        _mediaKeyMeta,
        mediaKey.isAcceptableOrUnknown(data['media_key']!, _mediaKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaKeyMeta);
    }
    if (data.containsKey('track_gain_db')) {
      context.handle(
        _trackGainDbMeta,
        trackGainDb.isAcceptableOrUnknown(
          data['track_gain_db']!,
          _trackGainDbMeta,
        ),
      );
    }
    if (data.containsKey('track_peak')) {
      context.handle(
        _trackPeakMeta,
        trackPeak.isAcceptableOrUnknown(data['track_peak']!, _trackPeakMeta),
      );
    }
    if (data.containsKey('album_gain_db')) {
      context.handle(
        _albumGainDbMeta,
        albumGainDb.isAcceptableOrUnknown(
          data['album_gain_db']!,
          _albumGainDbMeta,
        ),
      );
    }
    if (data.containsKey('album_peak')) {
      context.handle(
        _albumPeakMeta,
        albumPeak.isAcceptableOrUnknown(data['album_peak']!, _albumPeakMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('scanned_at_ms')) {
      context.handle(
        _scannedAtMsMeta,
        scannedAtMs.isAcceptableOrUnknown(
          data['scanned_at_ms']!,
          _scannedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scannedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  ReplayGainCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReplayGainCacheData(
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      trackGainDb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}track_gain_db'],
      )!,
      trackPeak: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}track_peak'],
      )!,
      albumGainDb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}album_gain_db'],
      )!,
      albumPeak: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}album_peak'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      scannedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scanned_at_ms'],
      )!,
    );
  }

  @override
  $ReplayGainCacheTable createAlias(String alias) {
    return $ReplayGainCacheTable(attachedDatabase, alias);
  }
}

class ReplayGainCacheData extends DataClass
    implements Insertable<ReplayGainCacheData> {
  final String mediaKey;
  final double trackGainDb;
  final double trackPeak;
  final double albumGainDb;
  final double albumPeak;
  final String source;
  final int scannedAtMs;
  const ReplayGainCacheData({
    required this.mediaKey,
    required this.trackGainDb,
    required this.trackPeak,
    required this.albumGainDb,
    required this.albumPeak,
    required this.source,
    required this.scannedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['track_gain_db'] = Variable<double>(trackGainDb);
    map['track_peak'] = Variable<double>(trackPeak);
    map['album_gain_db'] = Variable<double>(albumGainDb);
    map['album_peak'] = Variable<double>(albumPeak);
    map['source'] = Variable<String>(source);
    map['scanned_at_ms'] = Variable<int>(scannedAtMs);
    return map;
  }

  ReplayGainCacheCompanion toCompanion(bool nullToAbsent) {
    return ReplayGainCacheCompanion(
      mediaKey: Value(mediaKey),
      trackGainDb: Value(trackGainDb),
      trackPeak: Value(trackPeak),
      albumGainDb: Value(albumGainDb),
      albumPeak: Value(albumPeak),
      source: Value(source),
      scannedAtMs: Value(scannedAtMs),
    );
  }

  factory ReplayGainCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReplayGainCacheData(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      trackGainDb: serializer.fromJson<double>(json['trackGainDb']),
      trackPeak: serializer.fromJson<double>(json['trackPeak']),
      albumGainDb: serializer.fromJson<double>(json['albumGainDb']),
      albumPeak: serializer.fromJson<double>(json['albumPeak']),
      source: serializer.fromJson<String>(json['source']),
      scannedAtMs: serializer.fromJson<int>(json['scannedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'trackGainDb': serializer.toJson<double>(trackGainDb),
      'trackPeak': serializer.toJson<double>(trackPeak),
      'albumGainDb': serializer.toJson<double>(albumGainDb),
      'albumPeak': serializer.toJson<double>(albumPeak),
      'source': serializer.toJson<String>(source),
      'scannedAtMs': serializer.toJson<int>(scannedAtMs),
    };
  }

  ReplayGainCacheData copyWith({
    String? mediaKey,
    double? trackGainDb,
    double? trackPeak,
    double? albumGainDb,
    double? albumPeak,
    String? source,
    int? scannedAtMs,
  }) => ReplayGainCacheData(
    mediaKey: mediaKey ?? this.mediaKey,
    trackGainDb: trackGainDb ?? this.trackGainDb,
    trackPeak: trackPeak ?? this.trackPeak,
    albumGainDb: albumGainDb ?? this.albumGainDb,
    albumPeak: albumPeak ?? this.albumPeak,
    source: source ?? this.source,
    scannedAtMs: scannedAtMs ?? this.scannedAtMs,
  );
  ReplayGainCacheData copyWithCompanion(ReplayGainCacheCompanion data) {
    return ReplayGainCacheData(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      trackGainDb: data.trackGainDb.present
          ? data.trackGainDb.value
          : this.trackGainDb,
      trackPeak: data.trackPeak.present ? data.trackPeak.value : this.trackPeak,
      albumGainDb: data.albumGainDb.present
          ? data.albumGainDb.value
          : this.albumGainDb,
      albumPeak: data.albumPeak.present ? data.albumPeak.value : this.albumPeak,
      source: data.source.present ? data.source.value : this.source,
      scannedAtMs: data.scannedAtMs.present
          ? data.scannedAtMs.value
          : this.scannedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReplayGainCacheData(')
          ..write('mediaKey: $mediaKey, ')
          ..write('trackGainDb: $trackGainDb, ')
          ..write('trackPeak: $trackPeak, ')
          ..write('albumGainDb: $albumGainDb, ')
          ..write('albumPeak: $albumPeak, ')
          ..write('source: $source, ')
          ..write('scannedAtMs: $scannedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaKey,
    trackGainDb,
    trackPeak,
    albumGainDb,
    albumPeak,
    source,
    scannedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReplayGainCacheData &&
          other.mediaKey == this.mediaKey &&
          other.trackGainDb == this.trackGainDb &&
          other.trackPeak == this.trackPeak &&
          other.albumGainDb == this.albumGainDb &&
          other.albumPeak == this.albumPeak &&
          other.source == this.source &&
          other.scannedAtMs == this.scannedAtMs);
}

class ReplayGainCacheCompanion extends UpdateCompanion<ReplayGainCacheData> {
  final Value<String> mediaKey;
  final Value<double> trackGainDb;
  final Value<double> trackPeak;
  final Value<double> albumGainDb;
  final Value<double> albumPeak;
  final Value<String> source;
  final Value<int> scannedAtMs;
  final Value<int> rowid;
  const ReplayGainCacheCompanion({
    this.mediaKey = const Value.absent(),
    this.trackGainDb = const Value.absent(),
    this.trackPeak = const Value.absent(),
    this.albumGainDb = const Value.absent(),
    this.albumPeak = const Value.absent(),
    this.source = const Value.absent(),
    this.scannedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReplayGainCacheCompanion.insert({
    required String mediaKey,
    this.trackGainDb = const Value.absent(),
    this.trackPeak = const Value.absent(),
    this.albumGainDb = const Value.absent(),
    this.albumPeak = const Value.absent(),
    this.source = const Value.absent(),
    required int scannedAtMs,
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       scannedAtMs = Value(scannedAtMs);
  static Insertable<ReplayGainCacheData> custom({
    Expression<String>? mediaKey,
    Expression<double>? trackGainDb,
    Expression<double>? trackPeak,
    Expression<double>? albumGainDb,
    Expression<double>? albumPeak,
    Expression<String>? source,
    Expression<int>? scannedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (trackGainDb != null) 'track_gain_db': trackGainDb,
      if (trackPeak != null) 'track_peak': trackPeak,
      if (albumGainDb != null) 'album_gain_db': albumGainDb,
      if (albumPeak != null) 'album_peak': albumPeak,
      if (source != null) 'source': source,
      if (scannedAtMs != null) 'scanned_at_ms': scannedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReplayGainCacheCompanion copyWith({
    Value<String>? mediaKey,
    Value<double>? trackGainDb,
    Value<double>? trackPeak,
    Value<double>? albumGainDb,
    Value<double>? albumPeak,
    Value<String>? source,
    Value<int>? scannedAtMs,
    Value<int>? rowid,
  }) {
    return ReplayGainCacheCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      trackGainDb: trackGainDb ?? this.trackGainDb,
      trackPeak: trackPeak ?? this.trackPeak,
      albumGainDb: albumGainDb ?? this.albumGainDb,
      albumPeak: albumPeak ?? this.albumPeak,
      source: source ?? this.source,
      scannedAtMs: scannedAtMs ?? this.scannedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (trackGainDb.present) {
      map['track_gain_db'] = Variable<double>(trackGainDb.value);
    }
    if (trackPeak.present) {
      map['track_peak'] = Variable<double>(trackPeak.value);
    }
    if (albumGainDb.present) {
      map['album_gain_db'] = Variable<double>(albumGainDb.value);
    }
    if (albumPeak.present) {
      map['album_peak'] = Variable<double>(albumPeak.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (scannedAtMs.present) {
      map['scanned_at_ms'] = Variable<int>(scannedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReplayGainCacheCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('trackGainDb: $trackGainDb, ')
          ..write('trackPeak: $trackPeak, ')
          ..write('albumGainDb: $albumGainDb, ')
          ..write('albumPeak: $albumPeak, ')
          ..write('source: $source, ')
          ..write('scannedAtMs: $scannedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MusicSettingsKvTable extends MusicSettingsKv
    with TableInfo<$MusicSettingsKvTable, MusicSettingsKvData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicSettingsKvTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, valueJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_settings_kv';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicSettingsKvData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MusicSettingsKvData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicSettingsKvData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
    );
  }

  @override
  $MusicSettingsKvTable createAlias(String alias) {
    return $MusicSettingsKvTable(attachedDatabase, alias);
  }
}

class MusicSettingsKvData extends DataClass
    implements Insertable<MusicSettingsKvData> {
  final String key;
  final String valueJson;
  const MusicSettingsKvData({required this.key, required this.valueJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    return map;
  }

  MusicSettingsKvCompanion toCompanion(bool nullToAbsent) {
    return MusicSettingsKvCompanion(
      key: Value(key),
      valueJson: Value(valueJson),
    );
  }

  factory MusicSettingsKvData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicSettingsKvData(
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'valueJson': serializer.toJson<String>(valueJson),
    };
  }

  MusicSettingsKvData copyWith({String? key, String? valueJson}) =>
      MusicSettingsKvData(
        key: key ?? this.key,
        valueJson: valueJson ?? this.valueJson,
      );
  MusicSettingsKvData copyWithCompanion(MusicSettingsKvCompanion data) {
    return MusicSettingsKvData(
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicSettingsKvData(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, valueJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicSettingsKvData &&
          other.key == this.key &&
          other.valueJson == this.valueJson);
}

class MusicSettingsKvCompanion extends UpdateCompanion<MusicSettingsKvData> {
  final Value<String> key;
  final Value<String> valueJson;
  final Value<int> rowid;
  const MusicSettingsKvCompanion({
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MusicSettingsKvCompanion.insert({
    required String key,
    required String valueJson,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       valueJson = Value(valueJson);
  static Insertable<MusicSettingsKvData> custom({
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MusicSettingsKvCompanion copyWith({
    Value<String>? key,
    Value<String>? valueJson,
    Value<int>? rowid,
  }) {
    return MusicSettingsKvCompanion(
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicSettingsKvCompanion(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$UserDatabase extends GeneratedDatabase {
  _$UserDatabase(QueryExecutor e) : super(e);
  $UserDatabaseManager get managers => $UserDatabaseManager(this);
  late final $ResumePositionsTable resumePositions = $ResumePositionsTable(
    this,
  );
  late final $PlaybackHistoryTable playbackHistory = $PlaybackHistoryTable(
    this,
  );
  late final $WatchedRangesTable watchedRanges = $WatchedRangesTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $FavoritesTable favorites = $FavoritesTable(this);
  late final $PlaylistsTable playlists = $PlaylistsTable(this);
  late final $PlaylistItemsTable playlistItems = $PlaylistItemsTable(this);
  late final $SmartPlaylistsTable smartPlaylists = $SmartPlaylistsTable(this);
  late final $PlaybackQueueTable playbackQueue = $PlaybackQueueTable(this);
  late final $FileProfilesTable fileProfiles = $FileProfilesTable(this);
  late final $EqualizerPresetsTable equalizerPresets = $EqualizerPresetsTable(
    this,
  );
  late final $GesturePresetsTable gesturePresets = $GesturePresetsTable(this);
  late final $EngineCompatibilityTable engineCompatibility =
      $EngineCompatibilityTable(this);
  late final $MusicStatsTable musicStats = $MusicStatsTable(this);
  late final $DailyStatsTable dailyStats = $DailyStatsTable(this);
  late final $StreamLinksTable streamLinks = $StreamLinksTable(this);
  late final $StreamHistoryTable streamHistory = $StreamHistoryTable(this);
  late final $StreamHealthTable streamHealth = $StreamHealthTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $CollectionItemsTable collectionItems = $CollectionItemsTable(
    this,
  );
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  late final $MusicQueuesTable musicQueues = $MusicQueuesTable(this);
  late final $MusicQueueItemsTable musicQueueItems = $MusicQueueItemsTable(
    this,
  );
  late final $MusicPlayLogsTable musicPlayLogs = $MusicPlayLogsTable(this);
  late final $TagEditHistoryTable tagEditHistory = $TagEditHistoryTable(this);
  late final $DeviceEqProfilesTable deviceEqProfiles = $DeviceEqProfilesTable(
    this,
  );
  late final $TrackSpeedPrefsTable trackSpeedPrefs = $TrackSpeedPrefsTable(
    this,
  );
  late final $ReplayGainCacheTable replayGainCache = $ReplayGainCacheTable(
    this,
  );
  late final $MusicSettingsKvTable musicSettingsKv = $MusicSettingsKvTable(
    this,
  );
  late final Index idxResumeLastWatch = Index(
    'idx_resume_last_watch',
    'CREATE INDEX idx_resume_last_watch ON resume_positions (last_watch_at)',
  );
  late final Index idxHistoryKey = Index(
    'idx_history_key',
    'CREATE INDEX idx_history_key ON playback_history (media_key)',
  );
  late final Index idxHistoryStarted = Index(
    'idx_history_started',
    'CREATE INDEX idx_history_started ON playback_history (started_at)',
  );
  late final Index idxRangesKey = Index(
    'idx_ranges_key',
    'CREATE INDEX idx_ranges_key ON watched_ranges (media_key, start_ms)',
  );
  late final Index idxBookmarksKey = Index(
    'idx_bookmarks_key',
    'CREATE INDEX idx_bookmarks_key ON bookmarks (media_key)',
  );
  late final Index idxPlItems = Index(
    'idx_pl_items',
    'CREATE INDEX idx_pl_items ON playlist_items (playlist_id, sort_order)',
  );
  late final Index idxStreamHistLink = Index(
    'idx_stream_hist_link',
    'CREATE INDEX idx_stream_hist_link ON stream_history (link_id)',
  );
  late final Index idxCollItems = Index(
    'idx_coll_items',
    'CREATE INDEX idx_coll_items ON collection_items (collection_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    resumePositions,
    playbackHistory,
    watchedRanges,
    bookmarks,
    favorites,
    playlists,
    playlistItems,
    smartPlaylists,
    playbackQueue,
    fileProfiles,
    equalizerPresets,
    gesturePresets,
    engineCompatibility,
    musicStats,
    dailyStats,
    streamLinks,
    streamHistory,
    streamHealth,
    appSettings,
    collections,
    collectionItems,
    userProfiles,
    musicQueues,
    musicQueueItems,
    musicPlayLogs,
    tagEditHistory,
    deviceEqProfiles,
    trackSpeedPrefs,
    replayGainCache,
    musicSettingsKv,
    idxResumeLastWatch,
    idxHistoryKey,
    idxHistoryStarted,
    idxRangesKey,
    idxBookmarksKey,
    idxPlItems,
    idxStreamHistLink,
    idxCollItems,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'playlists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playlist_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'stream_links',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('stream_history', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'stream_links',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('stream_health', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'collections',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('collection_items', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ResumePositionsTableCreateCompanionBuilder =
    ResumePositionsCompanion Function({
      required String mediaKey,
      Value<int> positionMs,
      Value<int> durationMs,
      Value<DateTime?> lastWatchAt,
      Value<DateTime?> finishedAt,
      Value<bool> isFinished,
      Value<int> playCount,
      Value<int> rowid,
    });
typedef $$ResumePositionsTableUpdateCompanionBuilder =
    ResumePositionsCompanion Function({
      Value<String> mediaKey,
      Value<int> positionMs,
      Value<int> durationMs,
      Value<DateTime?> lastWatchAt,
      Value<DateTime?> finishedAt,
      Value<bool> isFinished,
      Value<int> playCount,
      Value<int> rowid,
    });

class $$ResumePositionsTableFilterComposer
    extends Composer<_$UserDatabase, $ResumePositionsTable> {
  $$ResumePositionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastWatchAt => $composableBuilder(
    column: $table.lastWatchAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ResumePositionsTableOrderingComposer
    extends Composer<_$UserDatabase, $ResumePositionsTable> {
  $$ResumePositionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastWatchAt => $composableBuilder(
    column: $table.lastWatchAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ResumePositionsTableAnnotationComposer
    extends Composer<_$UserDatabase, $ResumePositionsTable> {
  $$ResumePositionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastWatchAt => $composableBuilder(
    column: $table.lastWatchAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => column,
  );

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);
}

class $$ResumePositionsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $ResumePositionsTable,
          ResumeRow,
          $$ResumePositionsTableFilterComposer,
          $$ResumePositionsTableOrderingComposer,
          $$ResumePositionsTableAnnotationComposer,
          $$ResumePositionsTableCreateCompanionBuilder,
          $$ResumePositionsTableUpdateCompanionBuilder,
          (
            ResumeRow,
            BaseReferences<_$UserDatabase, $ResumePositionsTable, ResumeRow>,
          ),
          ResumeRow,
          PrefetchHooks Function()
        > {
  $$ResumePositionsTableTableManager(
    _$UserDatabase db,
    $ResumePositionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ResumePositionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ResumePositionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ResumePositionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<DateTime?> lastWatchAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResumePositionsCompanion(
                mediaKey: mediaKey,
                positionMs: positionMs,
                durationMs: durationMs,
                lastWatchAt: lastWatchAt,
                finishedAt: finishedAt,
                isFinished: isFinished,
                playCount: playCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                Value<int> positionMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<DateTime?> lastWatchAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResumePositionsCompanion.insert(
                mediaKey: mediaKey,
                positionMs: positionMs,
                durationMs: durationMs,
                lastWatchAt: lastWatchAt,
                finishedAt: finishedAt,
                isFinished: isFinished,
                playCount: playCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ResumePositionsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $ResumePositionsTable,
      ResumeRow,
      $$ResumePositionsTableFilterComposer,
      $$ResumePositionsTableOrderingComposer,
      $$ResumePositionsTableAnnotationComposer,
      $$ResumePositionsTableCreateCompanionBuilder,
      $$ResumePositionsTableUpdateCompanionBuilder,
      (
        ResumeRow,
        BaseReferences<_$UserDatabase, $ResumePositionsTable, ResumeRow>,
      ),
      ResumeRow,
      PrefetchHooks Function()
    >;
typedef $$PlaybackHistoryTableCreateCompanionBuilder =
    PlaybackHistoryCompanion Function({
      Value<int> id,
      required String mediaKey,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<int> positionMs,
      Value<bool> completed,
      Value<String?> engineUsed,
    });
typedef $$PlaybackHistoryTableUpdateCompanionBuilder =
    PlaybackHistoryCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<int> positionMs,
      Value<bool> completed,
      Value<String?> engineUsed,
    });

class $$PlaybackHistoryTableFilterComposer
    extends Composer<_$UserDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlaybackHistoryTableOrderingComposer
    extends Composer<_$UserDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaybackHistoryTableAnnotationComposer
    extends Composer<_$UserDatabase, $PlaybackHistoryTable> {
  $$PlaybackHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  GeneratedColumn<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => column,
  );
}

class $$PlaybackHistoryTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $PlaybackHistoryTable,
          HistoryRow,
          $$PlaybackHistoryTableFilterComposer,
          $$PlaybackHistoryTableOrderingComposer,
          $$PlaybackHistoryTableAnnotationComposer,
          $$PlaybackHistoryTableCreateCompanionBuilder,
          $$PlaybackHistoryTableUpdateCompanionBuilder,
          (
            HistoryRow,
            BaseReferences<_$UserDatabase, $PlaybackHistoryTable, HistoryRow>,
          ),
          HistoryRow,
          PrefetchHooks Function()
        > {
  $$PlaybackHistoryTableTableManager(
    _$UserDatabase db,
    $PlaybackHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<String?> engineUsed = const Value.absent(),
              }) => PlaybackHistoryCompanion(
                id: id,
                mediaKey: mediaKey,
                startedAt: startedAt,
                endedAt: endedAt,
                positionMs: positionMs,
                completed: completed,
                engineUsed: engineUsed,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<String?> engineUsed = const Value.absent(),
              }) => PlaybackHistoryCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                startedAt: startedAt,
                endedAt: endedAt,
                positionMs: positionMs,
                completed: completed,
                engineUsed: engineUsed,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlaybackHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $PlaybackHistoryTable,
      HistoryRow,
      $$PlaybackHistoryTableFilterComposer,
      $$PlaybackHistoryTableOrderingComposer,
      $$PlaybackHistoryTableAnnotationComposer,
      $$PlaybackHistoryTableCreateCompanionBuilder,
      $$PlaybackHistoryTableUpdateCompanionBuilder,
      (
        HistoryRow,
        BaseReferences<_$UserDatabase, $PlaybackHistoryTable, HistoryRow>,
      ),
      HistoryRow,
      PrefetchHooks Function()
    >;
typedef $$WatchedRangesTableCreateCompanionBuilder =
    WatchedRangesCompanion Function({
      Value<int> id,
      required String mediaKey,
      required int startMs,
      required int endMs,
    });
typedef $$WatchedRangesTableUpdateCompanionBuilder =
    WatchedRangesCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<int> startMs,
      Value<int> endMs,
    });

class $$WatchedRangesTableFilterComposer
    extends Composer<_$UserDatabase, $WatchedRangesTable> {
  $$WatchedRangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WatchedRangesTableOrderingComposer
    extends Composer<_$UserDatabase, $WatchedRangesTable> {
  $$WatchedRangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WatchedRangesTableAnnotationComposer
    extends Composer<_$UserDatabase, $WatchedRangesTable> {
  $$WatchedRangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);
}

class $$WatchedRangesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $WatchedRangesTable,
          WatchedRangeRow,
          $$WatchedRangesTableFilterComposer,
          $$WatchedRangesTableOrderingComposer,
          $$WatchedRangesTableAnnotationComposer,
          $$WatchedRangesTableCreateCompanionBuilder,
          $$WatchedRangesTableUpdateCompanionBuilder,
          (
            WatchedRangeRow,
            BaseReferences<
              _$UserDatabase,
              $WatchedRangesTable,
              WatchedRangeRow
            >,
          ),
          WatchedRangeRow,
          PrefetchHooks Function()
        > {
  $$WatchedRangesTableTableManager(_$UserDatabase db, $WatchedRangesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WatchedRangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WatchedRangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WatchedRangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
              }) => WatchedRangesCompanion(
                id: id,
                mediaKey: mediaKey,
                startMs: startMs,
                endMs: endMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required int startMs,
                required int endMs,
              }) => WatchedRangesCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                startMs: startMs,
                endMs: endMs,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WatchedRangesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $WatchedRangesTable,
      WatchedRangeRow,
      $$WatchedRangesTableFilterComposer,
      $$WatchedRangesTableOrderingComposer,
      $$WatchedRangesTableAnnotationComposer,
      $$WatchedRangesTableCreateCompanionBuilder,
      $$WatchedRangesTableUpdateCompanionBuilder,
      (
        WatchedRangeRow,
        BaseReferences<_$UserDatabase, $WatchedRangesTable, WatchedRangeRow>,
      ),
      WatchedRangeRow,
      PrefetchHooks Function()
    >;
typedef $$BookmarksTableCreateCompanionBuilder =
    BookmarksCompanion Function({
      Value<int> id,
      required String mediaKey,
      required int positionMs,
      Value<String?> label,
      Value<DateTime> createdAt,
    });
typedef $$BookmarksTableUpdateCompanionBuilder =
    BookmarksCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<int> positionMs,
      Value<String?> label,
      Value<DateTime> createdAt,
    });

class $$BookmarksTableFilterComposer
    extends Composer<_$UserDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$UserDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$UserDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $BookmarksTable,
          BookmarkRow,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (
            BookmarkRow,
            BaseReferences<_$UserDatabase, $BookmarksTable, BookmarkRow>,
          ),
          BookmarkRow,
          PrefetchHooks Function()
        > {
  $$BookmarksTableTableManager(_$UserDatabase db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion(
                id: id,
                mediaKey: mediaKey,
                positionMs: positionMs,
                label: label,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required int positionMs,
                Value<String?> label = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                positionMs: positionMs,
                label: label,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $BookmarksTable,
      BookmarkRow,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (
        BookmarkRow,
        BaseReferences<_$UserDatabase, $BookmarksTable, BookmarkRow>,
      ),
      BookmarkRow,
      PrefetchHooks Function()
    >;
typedef $$FavoritesTableCreateCompanionBuilder =
    FavoritesCompanion Function({
      required String subject,
      Value<bool> isFolder,
      Value<DateTime> addedAt,
      Value<int> rowid,
    });
typedef $$FavoritesTableUpdateCompanionBuilder =
    FavoritesCompanion Function({
      Value<String> subject,
      Value<bool> isFolder,
      Value<DateTime> addedAt,
      Value<int> rowid,
    });

class $$FavoritesTableFilterComposer
    extends Composer<_$UserDatabase, $FavoritesTable> {
  $$FavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFolder => $composableBuilder(
    column: $table.isFolder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FavoritesTableOrderingComposer
    extends Composer<_$UserDatabase, $FavoritesTable> {
  $$FavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFolder => $composableBuilder(
    column: $table.isFolder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FavoritesTableAnnotationComposer
    extends Composer<_$UserDatabase, $FavoritesTable> {
  $$FavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<bool> get isFolder =>
      $composableBuilder(column: $table.isFolder, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$FavoritesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $FavoritesTable,
          FavoriteRow,
          $$FavoritesTableFilterComposer,
          $$FavoritesTableOrderingComposer,
          $$FavoritesTableAnnotationComposer,
          $$FavoritesTableCreateCompanionBuilder,
          $$FavoritesTableUpdateCompanionBuilder,
          (
            FavoriteRow,
            BaseReferences<_$UserDatabase, $FavoritesTable, FavoriteRow>,
          ),
          FavoriteRow,
          PrefetchHooks Function()
        > {
  $$FavoritesTableTableManager(_$UserDatabase db, $FavoritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavoritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavoritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> subject = const Value.absent(),
                Value<bool> isFolder = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoritesCompanion(
                subject: subject,
                isFolder: isFolder,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String subject,
                Value<bool> isFolder = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoritesCompanion.insert(
                subject: subject,
                isFolder: isFolder,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavoritesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $FavoritesTable,
      FavoriteRow,
      $$FavoritesTableFilterComposer,
      $$FavoritesTableOrderingComposer,
      $$FavoritesTableAnnotationComposer,
      $$FavoritesTableCreateCompanionBuilder,
      $$FavoritesTableUpdateCompanionBuilder,
      (
        FavoriteRow,
        BaseReferences<_$UserDatabase, $FavoritesTable, FavoriteRow>,
      ),
      FavoriteRow,
      PrefetchHooks Function()
    >;
typedef $$PlaylistsTableCreateCompanionBuilder =
    PlaylistsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> type,
      Value<DateTime> createdAt,
    });
typedef $$PlaylistsTableUpdateCompanionBuilder =
    PlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> type,
      Value<DateTime> createdAt,
    });

final class $$PlaylistsTableReferences
    extends BaseReferences<_$UserDatabase, $PlaylistsTable, PlaylistRow> {
  $$PlaylistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlaylistItemsTable, List<PlaylistItemRow>>
  _playlistItemsRefsTable(_$UserDatabase db) => MultiTypedResultKey.fromTable(
    db.playlistItems,
    aliasName: $_aliasNameGenerator(
      db.playlists.id,
      db.playlistItems.playlistId,
    ),
  );

  $$PlaylistItemsTableProcessedTableManager get playlistItemsRefs {
    final manager = $$PlaylistItemsTableTableManager(
      $_db,
      $_db.playlistItems,
    ).filter((f) => f.playlistId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlaylistsTableFilterComposer
    extends Composer<_$UserDatabase, $PlaylistsTable> {
  $$PlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> playlistItemsRefs(
    Expression<bool> Function($$PlaylistItemsTableFilterComposer f) f,
  ) {
    final $$PlaylistItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistItemsTableFilterComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableOrderingComposer
    extends Composer<_$UserDatabase, $PlaylistsTable> {
  $$PlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaylistsTableAnnotationComposer
    extends Composer<_$UserDatabase, $PlaylistsTable> {
  $$PlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> playlistItemsRefs<T extends Object>(
    Expression<T> Function($$PlaylistItemsTableAnnotationComposer a) f,
  ) {
    final $$PlaylistItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistItems,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $PlaylistsTable,
          PlaylistRow,
          $$PlaylistsTableFilterComposer,
          $$PlaylistsTableOrderingComposer,
          $$PlaylistsTableAnnotationComposer,
          $$PlaylistsTableCreateCompanionBuilder,
          $$PlaylistsTableUpdateCompanionBuilder,
          (PlaylistRow, $$PlaylistsTableReferences),
          PlaylistRow,
          PrefetchHooks Function({bool playlistItemsRefs})
        > {
  $$PlaylistsTableTableManager(_$UserDatabase db, $PlaylistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PlaylistsCompanion(
                id: id,
                name: name,
                type: type,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> type = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PlaylistsCompanion.insert(
                id: id,
                name: name,
                type: type,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaylistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (playlistItemsRefs) db.playlistItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playlistItemsRefs)
                    await $_getPrefetchedData<
                      PlaylistRow,
                      $PlaylistsTable,
                      PlaylistItemRow
                    >(
                      currentTable: table,
                      referencedTable: $$PlaylistsTableReferences
                          ._playlistItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PlaylistsTableReferences(
                            db,
                            table,
                            p0,
                          ).playlistItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.playlistId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $PlaylistsTable,
      PlaylistRow,
      $$PlaylistsTableFilterComposer,
      $$PlaylistsTableOrderingComposer,
      $$PlaylistsTableAnnotationComposer,
      $$PlaylistsTableCreateCompanionBuilder,
      $$PlaylistsTableUpdateCompanionBuilder,
      (PlaylistRow, $$PlaylistsTableReferences),
      PlaylistRow,
      PrefetchHooks Function({bool playlistItemsRefs})
    >;
typedef $$PlaylistItemsTableCreateCompanionBuilder =
    PlaylistItemsCompanion Function({
      Value<int> id,
      required int playlistId,
      required String mediaKey,
      Value<String?> pathFallback,
      required int sortOrder,
    });
typedef $$PlaylistItemsTableUpdateCompanionBuilder =
    PlaylistItemsCompanion Function({
      Value<int> id,
      Value<int> playlistId,
      Value<String> mediaKey,
      Value<String?> pathFallback,
      Value<int> sortOrder,
    });

final class $$PlaylistItemsTableReferences
    extends
        BaseReferences<_$UserDatabase, $PlaylistItemsTable, PlaylistItemRow> {
  $$PlaylistItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlaylistsTable _playlistIdTable(_$UserDatabase db) =>
      db.playlists.createAlias(
        $_aliasNameGenerator(db.playlistItems.playlistId, db.playlists.id),
      );

  $$PlaylistsTableProcessedTableManager get playlistId {
    final $_column = $_itemColumn<int>('playlist_id')!;

    final manager = $$PlaylistsTableTableManager(
      $_db,
      $_db.playlists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playlistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlaylistItemsTableFilterComposer
    extends Composer<_$UserDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pathFallback => $composableBuilder(
    column: $table.pathFallback,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$PlaylistsTableFilterComposer get playlistId {
    final $$PlaylistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableFilterComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableOrderingComposer
    extends Composer<_$UserDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pathFallback => $composableBuilder(
    column: $table.pathFallback,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlaylistsTableOrderingComposer get playlistId {
    final $$PlaylistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableOrderingComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableAnnotationComposer
    extends Composer<_$UserDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<String> get pathFallback => $composableBuilder(
    column: $table.pathFallback,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$PlaylistsTableAnnotationComposer get playlistId {
    final $$PlaylistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistItemsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $PlaylistItemsTable,
          PlaylistItemRow,
          $$PlaylistItemsTableFilterComposer,
          $$PlaylistItemsTableOrderingComposer,
          $$PlaylistItemsTableAnnotationComposer,
          $$PlaylistItemsTableCreateCompanionBuilder,
          $$PlaylistItemsTableUpdateCompanionBuilder,
          (PlaylistItemRow, $$PlaylistItemsTableReferences),
          PlaylistItemRow,
          PrefetchHooks Function({bool playlistId})
        > {
  $$PlaylistItemsTableTableManager(_$UserDatabase db, $PlaylistItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> playlistId = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String?> pathFallback = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => PlaylistItemsCompanion(
                id: id,
                playlistId: playlistId,
                mediaKey: mediaKey,
                pathFallback: pathFallback,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int playlistId,
                required String mediaKey,
                Value<String?> pathFallback = const Value.absent(),
                required int sortOrder,
              }) => PlaylistItemsCompanion.insert(
                id: id,
                playlistId: playlistId,
                mediaKey: mediaKey,
                pathFallback: pathFallback,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaylistItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (playlistId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playlistId,
                                referencedTable: $$PlaylistItemsTableReferences
                                    ._playlistIdTable(db),
                                referencedColumn: $$PlaylistItemsTableReferences
                                    ._playlistIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $PlaylistItemsTable,
      PlaylistItemRow,
      $$PlaylistItemsTableFilterComposer,
      $$PlaylistItemsTableOrderingComposer,
      $$PlaylistItemsTableAnnotationComposer,
      $$PlaylistItemsTableCreateCompanionBuilder,
      $$PlaylistItemsTableUpdateCompanionBuilder,
      (PlaylistItemRow, $$PlaylistItemsTableReferences),
      PlaylistItemRow,
      PrefetchHooks Function({bool playlistId})
    >;
typedef $$SmartPlaylistsTableCreateCompanionBuilder =
    SmartPlaylistsCompanion Function({
      Value<int> id,
      required String name,
      required String ruleJson,
    });
typedef $$SmartPlaylistsTableUpdateCompanionBuilder =
    SmartPlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> ruleJson,
    });

class $$SmartPlaylistsTableFilterComposer
    extends Composer<_$UserDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ruleJson => $composableBuilder(
    column: $table.ruleJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SmartPlaylistsTableOrderingComposer
    extends Composer<_$UserDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ruleJson => $composableBuilder(
    column: $table.ruleJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SmartPlaylistsTableAnnotationComposer
    extends Composer<_$UserDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get ruleJson =>
      $composableBuilder(column: $table.ruleJson, builder: (column) => column);
}

class $$SmartPlaylistsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $SmartPlaylistsTable,
          SmartPlaylistRow,
          $$SmartPlaylistsTableFilterComposer,
          $$SmartPlaylistsTableOrderingComposer,
          $$SmartPlaylistsTableAnnotationComposer,
          $$SmartPlaylistsTableCreateCompanionBuilder,
          $$SmartPlaylistsTableUpdateCompanionBuilder,
          (
            SmartPlaylistRow,
            BaseReferences<
              _$UserDatabase,
              $SmartPlaylistsTable,
              SmartPlaylistRow
            >,
          ),
          SmartPlaylistRow,
          PrefetchHooks Function()
        > {
  $$SmartPlaylistsTableTableManager(
    _$UserDatabase db,
    $SmartPlaylistsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SmartPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SmartPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SmartPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> ruleJson = const Value.absent(),
              }) => SmartPlaylistsCompanion(
                id: id,
                name: name,
                ruleJson: ruleJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String ruleJson,
              }) => SmartPlaylistsCompanion.insert(
                id: id,
                name: name,
                ruleJson: ruleJson,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SmartPlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $SmartPlaylistsTable,
      SmartPlaylistRow,
      $$SmartPlaylistsTableFilterComposer,
      $$SmartPlaylistsTableOrderingComposer,
      $$SmartPlaylistsTableAnnotationComposer,
      $$SmartPlaylistsTableCreateCompanionBuilder,
      $$SmartPlaylistsTableUpdateCompanionBuilder,
      (
        SmartPlaylistRow,
        BaseReferences<_$UserDatabase, $SmartPlaylistsTable, SmartPlaylistRow>,
      ),
      SmartPlaylistRow,
      PrefetchHooks Function()
    >;
typedef $$PlaybackQueueTableCreateCompanionBuilder =
    PlaybackQueueCompanion Function({
      Value<int> position,
      required String mediaKey,
    });
typedef $$PlaybackQueueTableUpdateCompanionBuilder =
    PlaybackQueueCompanion Function({
      Value<int> position,
      Value<String> mediaKey,
    });

class $$PlaybackQueueTableFilterComposer
    extends Composer<_$UserDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlaybackQueueTableOrderingComposer
    extends Composer<_$UserDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaybackQueueTableAnnotationComposer
    extends Composer<_$UserDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);
}

class $$PlaybackQueueTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $PlaybackQueueTable,
          QueueRow,
          $$PlaybackQueueTableFilterComposer,
          $$PlaybackQueueTableOrderingComposer,
          $$PlaybackQueueTableAnnotationComposer,
          $$PlaybackQueueTableCreateCompanionBuilder,
          $$PlaybackQueueTableUpdateCompanionBuilder,
          (
            QueueRow,
            BaseReferences<_$UserDatabase, $PlaybackQueueTable, QueueRow>,
          ),
          QueueRow,
          PrefetchHooks Function()
        > {
  $$PlaybackQueueTableTableManager(_$UserDatabase db, $PlaybackQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
              }) => PlaybackQueueCompanion(
                position: position,
                mediaKey: mediaKey,
              ),
          createCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                required String mediaKey,
              }) => PlaybackQueueCompanion.insert(
                position: position,
                mediaKey: mediaKey,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlaybackQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $PlaybackQueueTable,
      QueueRow,
      $$PlaybackQueueTableFilterComposer,
      $$PlaybackQueueTableOrderingComposer,
      $$PlaybackQueueTableAnnotationComposer,
      $$PlaybackQueueTableCreateCompanionBuilder,
      $$PlaybackQueueTableUpdateCompanionBuilder,
      (QueueRow, BaseReferences<_$UserDatabase, $PlaybackQueueTable, QueueRow>),
      QueueRow,
      PrefetchHooks Function()
    >;
typedef $$FileProfilesTableCreateCompanionBuilder =
    FileProfilesCompanion Function({
      required String scope,
      required String key,
      Value<int?> audioDelayMs,
      Value<int?> subtitleDelayMs,
      Value<double?> speed,
      Value<String?> aspectRatio,
      Value<int?> equalizerPresetId,
      Value<String?> preferredEngine,
      Value<String?> audioTrackPref,
      Value<String?> subtitlePref,
      Value<double?> volume,
      Value<double?> brightness,
      Value<int> rowid,
    });
typedef $$FileProfilesTableUpdateCompanionBuilder =
    FileProfilesCompanion Function({
      Value<String> scope,
      Value<String> key,
      Value<int?> audioDelayMs,
      Value<int?> subtitleDelayMs,
      Value<double?> speed,
      Value<String?> aspectRatio,
      Value<int?> equalizerPresetId,
      Value<String?> preferredEngine,
      Value<String?> audioTrackPref,
      Value<String?> subtitlePref,
      Value<double?> volume,
      Value<double?> brightness,
      Value<int> rowid,
    });

class $$FileProfilesTableFilterComposer
    extends Composer<_$UserDatabase, $FileProfilesTable> {
  $$FileProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get audioDelayMs => $composableBuilder(
    column: $table.audioDelayMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subtitleDelayMs => $composableBuilder(
    column: $table.subtitleDelayMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get equalizerPresetId => $composableBuilder(
    column: $table.equalizerPresetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preferredEngine => $composableBuilder(
    column: $table.preferredEngine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioTrackPref => $composableBuilder(
    column: $table.audioTrackPref,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitlePref => $composableBuilder(
    column: $table.subtitlePref,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get brightness => $composableBuilder(
    column: $table.brightness,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FileProfilesTableOrderingComposer
    extends Composer<_$UserDatabase, $FileProfilesTable> {
  $$FileProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get audioDelayMs => $composableBuilder(
    column: $table.audioDelayMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtitleDelayMs => $composableBuilder(
    column: $table.subtitleDelayMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get equalizerPresetId => $composableBuilder(
    column: $table.equalizerPresetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredEngine => $composableBuilder(
    column: $table.preferredEngine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioTrackPref => $composableBuilder(
    column: $table.audioTrackPref,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitlePref => $composableBuilder(
    column: $table.subtitlePref,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get brightness => $composableBuilder(
    column: $table.brightness,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FileProfilesTableAnnotationComposer
    extends Composer<_$UserDatabase, $FileProfilesTable> {
  $$FileProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get audioDelayMs => $composableBuilder(
    column: $table.audioDelayMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subtitleDelayMs => $composableBuilder(
    column: $table.subtitleDelayMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<String> get aspectRatio => $composableBuilder(
    column: $table.aspectRatio,
    builder: (column) => column,
  );

  GeneratedColumn<int> get equalizerPresetId => $composableBuilder(
    column: $table.equalizerPresetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get preferredEngine => $composableBuilder(
    column: $table.preferredEngine,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioTrackPref => $composableBuilder(
    column: $table.audioTrackPref,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subtitlePref => $composableBuilder(
    column: $table.subtitlePref,
    builder: (column) => column,
  );

  GeneratedColumn<double> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => column);

  GeneratedColumn<double> get brightness => $composableBuilder(
    column: $table.brightness,
    builder: (column) => column,
  );
}

class $$FileProfilesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $FileProfilesTable,
          FileProfileRow,
          $$FileProfilesTableFilterComposer,
          $$FileProfilesTableOrderingComposer,
          $$FileProfilesTableAnnotationComposer,
          $$FileProfilesTableCreateCompanionBuilder,
          $$FileProfilesTableUpdateCompanionBuilder,
          (
            FileProfileRow,
            BaseReferences<_$UserDatabase, $FileProfilesTable, FileProfileRow>,
          ),
          FileProfileRow,
          PrefetchHooks Function()
        > {
  $$FileProfilesTableTableManager(_$UserDatabase db, $FileProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FileProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FileProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FileProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<int?> audioDelayMs = const Value.absent(),
                Value<int?> subtitleDelayMs = const Value.absent(),
                Value<double?> speed = const Value.absent(),
                Value<String?> aspectRatio = const Value.absent(),
                Value<int?> equalizerPresetId = const Value.absent(),
                Value<String?> preferredEngine = const Value.absent(),
                Value<String?> audioTrackPref = const Value.absent(),
                Value<String?> subtitlePref = const Value.absent(),
                Value<double?> volume = const Value.absent(),
                Value<double?> brightness = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileProfilesCompanion(
                scope: scope,
                key: key,
                audioDelayMs: audioDelayMs,
                subtitleDelayMs: subtitleDelayMs,
                speed: speed,
                aspectRatio: aspectRatio,
                equalizerPresetId: equalizerPresetId,
                preferredEngine: preferredEngine,
                audioTrackPref: audioTrackPref,
                subtitlePref: subtitlePref,
                volume: volume,
                brightness: brightness,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String key,
                Value<int?> audioDelayMs = const Value.absent(),
                Value<int?> subtitleDelayMs = const Value.absent(),
                Value<double?> speed = const Value.absent(),
                Value<String?> aspectRatio = const Value.absent(),
                Value<int?> equalizerPresetId = const Value.absent(),
                Value<String?> preferredEngine = const Value.absent(),
                Value<String?> audioTrackPref = const Value.absent(),
                Value<String?> subtitlePref = const Value.absent(),
                Value<double?> volume = const Value.absent(),
                Value<double?> brightness = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileProfilesCompanion.insert(
                scope: scope,
                key: key,
                audioDelayMs: audioDelayMs,
                subtitleDelayMs: subtitleDelayMs,
                speed: speed,
                aspectRatio: aspectRatio,
                equalizerPresetId: equalizerPresetId,
                preferredEngine: preferredEngine,
                audioTrackPref: audioTrackPref,
                subtitlePref: subtitlePref,
                volume: volume,
                brightness: brightness,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FileProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $FileProfilesTable,
      FileProfileRow,
      $$FileProfilesTableFilterComposer,
      $$FileProfilesTableOrderingComposer,
      $$FileProfilesTableAnnotationComposer,
      $$FileProfilesTableCreateCompanionBuilder,
      $$FileProfilesTableUpdateCompanionBuilder,
      (
        FileProfileRow,
        BaseReferences<_$UserDatabase, $FileProfilesTable, FileProfileRow>,
      ),
      FileProfileRow,
      PrefetchHooks Function()
    >;
typedef $$EqualizerPresetsTableCreateCompanionBuilder =
    EqualizerPresetsCompanion Function({
      Value<int> id,
      required String name,
      required String bandsJson,
      Value<bool> isBuiltIn,
    });
typedef $$EqualizerPresetsTableUpdateCompanionBuilder =
    EqualizerPresetsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> bandsJson,
      Value<bool> isBuiltIn,
    });

class $$EqualizerPresetsTableFilterComposer
    extends Composer<_$UserDatabase, $EqualizerPresetsTable> {
  $$EqualizerPresetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandsJson => $composableBuilder(
    column: $table.bandsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EqualizerPresetsTableOrderingComposer
    extends Composer<_$UserDatabase, $EqualizerPresetsTable> {
  $$EqualizerPresetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandsJson => $composableBuilder(
    column: $table.bandsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EqualizerPresetsTableAnnotationComposer
    extends Composer<_$UserDatabase, $EqualizerPresetsTable> {
  $$EqualizerPresetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get bandsJson =>
      $composableBuilder(column: $table.bandsJson, builder: (column) => column);

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);
}

class $$EqualizerPresetsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $EqualizerPresetsTable,
          EqualizerPresetRow,
          $$EqualizerPresetsTableFilterComposer,
          $$EqualizerPresetsTableOrderingComposer,
          $$EqualizerPresetsTableAnnotationComposer,
          $$EqualizerPresetsTableCreateCompanionBuilder,
          $$EqualizerPresetsTableUpdateCompanionBuilder,
          (
            EqualizerPresetRow,
            BaseReferences<
              _$UserDatabase,
              $EqualizerPresetsTable,
              EqualizerPresetRow
            >,
          ),
          EqualizerPresetRow,
          PrefetchHooks Function()
        > {
  $$EqualizerPresetsTableTableManager(
    _$UserDatabase db,
    $EqualizerPresetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EqualizerPresetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EqualizerPresetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EqualizerPresetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> bandsJson = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
              }) => EqualizerPresetsCompanion(
                id: id,
                name: name,
                bandsJson: bandsJson,
                isBuiltIn: isBuiltIn,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String bandsJson,
                Value<bool> isBuiltIn = const Value.absent(),
              }) => EqualizerPresetsCompanion.insert(
                id: id,
                name: name,
                bandsJson: bandsJson,
                isBuiltIn: isBuiltIn,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EqualizerPresetsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $EqualizerPresetsTable,
      EqualizerPresetRow,
      $$EqualizerPresetsTableFilterComposer,
      $$EqualizerPresetsTableOrderingComposer,
      $$EqualizerPresetsTableAnnotationComposer,
      $$EqualizerPresetsTableCreateCompanionBuilder,
      $$EqualizerPresetsTableUpdateCompanionBuilder,
      (
        EqualizerPresetRow,
        BaseReferences<
          _$UserDatabase,
          $EqualizerPresetsTable,
          EqualizerPresetRow
        >,
      ),
      EqualizerPresetRow,
      PrefetchHooks Function()
    >;
typedef $$GesturePresetsTableCreateCompanionBuilder =
    GesturePresetsCompanion Function({
      Value<int> id,
      required String name,
      required String mappingJson,
      Value<bool> isActive,
    });
typedef $$GesturePresetsTableUpdateCompanionBuilder =
    GesturePresetsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> mappingJson,
      Value<bool> isActive,
    });

class $$GesturePresetsTableFilterComposer
    extends Composer<_$UserDatabase, $GesturePresetsTable> {
  $$GesturePresetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mappingJson => $composableBuilder(
    column: $table.mappingJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GesturePresetsTableOrderingComposer
    extends Composer<_$UserDatabase, $GesturePresetsTable> {
  $$GesturePresetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mappingJson => $composableBuilder(
    column: $table.mappingJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GesturePresetsTableAnnotationComposer
    extends Composer<_$UserDatabase, $GesturePresetsTable> {
  $$GesturePresetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get mappingJson => $composableBuilder(
    column: $table.mappingJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$GesturePresetsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $GesturePresetsTable,
          GesturePresetRow,
          $$GesturePresetsTableFilterComposer,
          $$GesturePresetsTableOrderingComposer,
          $$GesturePresetsTableAnnotationComposer,
          $$GesturePresetsTableCreateCompanionBuilder,
          $$GesturePresetsTableUpdateCompanionBuilder,
          (
            GesturePresetRow,
            BaseReferences<
              _$UserDatabase,
              $GesturePresetsTable,
              GesturePresetRow
            >,
          ),
          GesturePresetRow,
          PrefetchHooks Function()
        > {
  $$GesturePresetsTableTableManager(
    _$UserDatabase db,
    $GesturePresetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GesturePresetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GesturePresetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GesturePresetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> mappingJson = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => GesturePresetsCompanion(
                id: id,
                name: name,
                mappingJson: mappingJson,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String mappingJson,
                Value<bool> isActive = const Value.absent(),
              }) => GesturePresetsCompanion.insert(
                id: id,
                name: name,
                mappingJson: mappingJson,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GesturePresetsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $GesturePresetsTable,
      GesturePresetRow,
      $$GesturePresetsTableFilterComposer,
      $$GesturePresetsTableOrderingComposer,
      $$GesturePresetsTableAnnotationComposer,
      $$GesturePresetsTableCreateCompanionBuilder,
      $$GesturePresetsTableUpdateCompanionBuilder,
      (
        GesturePresetRow,
        BaseReferences<_$UserDatabase, $GesturePresetsTable, GesturePresetRow>,
      ),
      GesturePresetRow,
      PrefetchHooks Function()
    >;
typedef $$EngineCompatibilityTableCreateCompanionBuilder =
    EngineCompatibilityCompanion Function({
      required String subjectKind,
      required String subject,
      required String engine,
      required String result,
      Value<String?> errorCode,
      Value<DateTime> lastTriedAt,
      Value<int> count,
      Value<int> rowid,
    });
typedef $$EngineCompatibilityTableUpdateCompanionBuilder =
    EngineCompatibilityCompanion Function({
      Value<String> subjectKind,
      Value<String> subject,
      Value<String> engine,
      Value<String> result,
      Value<String?> errorCode,
      Value<DateTime> lastTriedAt,
      Value<int> count,
      Value<int> rowid,
    });

class $$EngineCompatibilityTableFilterComposer
    extends Composer<_$UserDatabase, $EngineCompatibilityTable> {
  $$EngineCompatibilityTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get subjectKind => $composableBuilder(
    column: $table.subjectKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get engine => $composableBuilder(
    column: $table.engine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastTriedAt => $composableBuilder(
    column: $table.lastTriedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EngineCompatibilityTableOrderingComposer
    extends Composer<_$UserDatabase, $EngineCompatibilityTable> {
  $$EngineCompatibilityTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get subjectKind => $composableBuilder(
    column: $table.subjectKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get engine => $composableBuilder(
    column: $table.engine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastTriedAt => $composableBuilder(
    column: $table.lastTriedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EngineCompatibilityTableAnnotationComposer
    extends Composer<_$UserDatabase, $EngineCompatibilityTable> {
  $$EngineCompatibilityTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get subjectKind => $composableBuilder(
    column: $table.subjectKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get engine =>
      $composableBuilder(column: $table.engine, builder: (column) => column);

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  GeneratedColumn<DateTime> get lastTriedAt => $composableBuilder(
    column: $table.lastTriedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);
}

class $$EngineCompatibilityTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $EngineCompatibilityTable,
          EngineCompatRow,
          $$EngineCompatibilityTableFilterComposer,
          $$EngineCompatibilityTableOrderingComposer,
          $$EngineCompatibilityTableAnnotationComposer,
          $$EngineCompatibilityTableCreateCompanionBuilder,
          $$EngineCompatibilityTableUpdateCompanionBuilder,
          (
            EngineCompatRow,
            BaseReferences<
              _$UserDatabase,
              $EngineCompatibilityTable,
              EngineCompatRow
            >,
          ),
          EngineCompatRow,
          PrefetchHooks Function()
        > {
  $$EngineCompatibilityTableTableManager(
    _$UserDatabase db,
    $EngineCompatibilityTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EngineCompatibilityTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EngineCompatibilityTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$EngineCompatibilityTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> subjectKind = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> engine = const Value.absent(),
                Value<String> result = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<DateTime> lastTriedAt = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EngineCompatibilityCompanion(
                subjectKind: subjectKind,
                subject: subject,
                engine: engine,
                result: result,
                errorCode: errorCode,
                lastTriedAt: lastTriedAt,
                count: count,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String subjectKind,
                required String subject,
                required String engine,
                required String result,
                Value<String?> errorCode = const Value.absent(),
                Value<DateTime> lastTriedAt = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EngineCompatibilityCompanion.insert(
                subjectKind: subjectKind,
                subject: subject,
                engine: engine,
                result: result,
                errorCode: errorCode,
                lastTriedAt: lastTriedAt,
                count: count,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EngineCompatibilityTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $EngineCompatibilityTable,
      EngineCompatRow,
      $$EngineCompatibilityTableFilterComposer,
      $$EngineCompatibilityTableOrderingComposer,
      $$EngineCompatibilityTableAnnotationComposer,
      $$EngineCompatibilityTableCreateCompanionBuilder,
      $$EngineCompatibilityTableUpdateCompanionBuilder,
      (
        EngineCompatRow,
        BaseReferences<
          _$UserDatabase,
          $EngineCompatibilityTable,
          EngineCompatRow
        >,
      ),
      EngineCompatRow,
      PrefetchHooks Function()
    >;
typedef $$MusicStatsTableCreateCompanionBuilder =
    MusicStatsCompanion Function({
      required String mediaKey,
      Value<int> playCount,
      Value<int> skipCount,
      Value<DateTime?> lastPlayedAt,
      Value<int?> rating,
      Value<int> lastPositionMs,
      Value<int> rowid,
    });
typedef $$MusicStatsTableUpdateCompanionBuilder =
    MusicStatsCompanion Function({
      Value<String> mediaKey,
      Value<int> playCount,
      Value<int> skipCount,
      Value<DateTime?> lastPlayedAt,
      Value<int?> rating,
      Value<int> lastPositionMs,
      Value<int> rowid,
    });

class $$MusicStatsTableFilterComposer
    extends Composer<_$UserDatabase, $MusicStatsTable> {
  $$MusicStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get skipCount => $composableBuilder(
    column: $table.skipCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicStatsTableOrderingComposer
    extends Composer<_$UserDatabase, $MusicStatsTable> {
  $$MusicStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playCount => $composableBuilder(
    column: $table.playCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get skipCount => $composableBuilder(
    column: $table.skipCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicStatsTableAnnotationComposer
    extends Composer<_$UserDatabase, $MusicStatsTable> {
  $$MusicStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get playCount =>
      $composableBuilder(column: $table.playCount, builder: (column) => column);

  GeneratedColumn<int> get skipCount =>
      $composableBuilder(column: $table.skipCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => column,
  );
}

class $$MusicStatsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $MusicStatsTable,
          MusicStatRow,
          $$MusicStatsTableFilterComposer,
          $$MusicStatsTableOrderingComposer,
          $$MusicStatsTableAnnotationComposer,
          $$MusicStatsTableCreateCompanionBuilder,
          $$MusicStatsTableUpdateCompanionBuilder,
          (
            MusicStatRow,
            BaseReferences<_$UserDatabase, $MusicStatsTable, MusicStatRow>,
          ),
          MusicStatRow,
          PrefetchHooks Function()
        > {
  $$MusicStatsTableTableManager(_$UserDatabase db, $MusicStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<int> playCount = const Value.absent(),
                Value<int> skipCount = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MusicStatsCompanion(
                mediaKey: mediaKey,
                playCount: playCount,
                skipCount: skipCount,
                lastPlayedAt: lastPlayedAt,
                rating: rating,
                lastPositionMs: lastPositionMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                Value<int> playCount = const Value.absent(),
                Value<int> skipCount = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MusicStatsCompanion.insert(
                mediaKey: mediaKey,
                playCount: playCount,
                skipCount: skipCount,
                lastPlayedAt: lastPlayedAt,
                rating: rating,
                lastPositionMs: lastPositionMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $MusicStatsTable,
      MusicStatRow,
      $$MusicStatsTableFilterComposer,
      $$MusicStatsTableOrderingComposer,
      $$MusicStatsTableAnnotationComposer,
      $$MusicStatsTableCreateCompanionBuilder,
      $$MusicStatsTableUpdateCompanionBuilder,
      (
        MusicStatRow,
        BaseReferences<_$UserDatabase, $MusicStatsTable, MusicStatRow>,
      ),
      MusicStatRow,
      PrefetchHooks Function()
    >;
typedef $$DailyStatsTableCreateCompanionBuilder =
    DailyStatsCompanion Function({
      required String day,
      Value<int> totalWatchMs,
      Value<int> totalListenMs,
      Value<int> rowid,
    });
typedef $$DailyStatsTableUpdateCompanionBuilder =
    DailyStatsCompanion Function({
      Value<String> day,
      Value<int> totalWatchMs,
      Value<int> totalListenMs,
      Value<int> rowid,
    });

class $$DailyStatsTableFilterComposer
    extends Composer<_$UserDatabase, $DailyStatsTable> {
  $$DailyStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalWatchMs => $composableBuilder(
    column: $table.totalWatchMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyStatsTableOrderingComposer
    extends Composer<_$UserDatabase, $DailyStatsTable> {
  $$DailyStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalWatchMs => $composableBuilder(
    column: $table.totalWatchMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyStatsTableAnnotationComposer
    extends Composer<_$UserDatabase, $DailyStatsTable> {
  $$DailyStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get totalWatchMs => $composableBuilder(
    column: $table.totalWatchMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalListenMs => $composableBuilder(
    column: $table.totalListenMs,
    builder: (column) => column,
  );
}

class $$DailyStatsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $DailyStatsTable,
          DailyStatRow,
          $$DailyStatsTableFilterComposer,
          $$DailyStatsTableOrderingComposer,
          $$DailyStatsTableAnnotationComposer,
          $$DailyStatsTableCreateCompanionBuilder,
          $$DailyStatsTableUpdateCompanionBuilder,
          (
            DailyStatRow,
            BaseReferences<_$UserDatabase, $DailyStatsTable, DailyStatRow>,
          ),
          DailyStatRow,
          PrefetchHooks Function()
        > {
  $$DailyStatsTableTableManager(_$UserDatabase db, $DailyStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> totalWatchMs = const Value.absent(),
                Value<int> totalListenMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyStatsCompanion(
                day: day,
                totalWatchMs: totalWatchMs,
                totalListenMs: totalListenMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                Value<int> totalWatchMs = const Value.absent(),
                Value<int> totalListenMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyStatsCompanion.insert(
                day: day,
                totalWatchMs: totalWatchMs,
                totalListenMs: totalListenMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $DailyStatsTable,
      DailyStatRow,
      $$DailyStatsTableFilterComposer,
      $$DailyStatsTableOrderingComposer,
      $$DailyStatsTableAnnotationComposer,
      $$DailyStatsTableCreateCompanionBuilder,
      $$DailyStatsTableUpdateCompanionBuilder,
      (
        DailyStatRow,
        BaseReferences<_$UserDatabase, $DailyStatsTable, DailyStatRow>,
      ),
      DailyStatRow,
      PrefetchHooks Function()
    >;
typedef $$StreamLinksTableCreateCompanionBuilder =
    StreamLinksCompanion Function({
      Value<int> id,
      required String url,
      Value<String?> title,
      Value<String> type,
      Value<DateTime> addedAt,
      Value<DateTime?> lastPlayedAt,
      Value<int> lastPositionMs,
      Value<bool> isFavorite,
    });
typedef $$StreamLinksTableUpdateCompanionBuilder =
    StreamLinksCompanion Function({
      Value<int> id,
      Value<String> url,
      Value<String?> title,
      Value<String> type,
      Value<DateTime> addedAt,
      Value<DateTime?> lastPlayedAt,
      Value<int> lastPositionMs,
      Value<bool> isFavorite,
    });

final class $$StreamLinksTableReferences
    extends BaseReferences<_$UserDatabase, $StreamLinksTable, StreamLinkRow> {
  $$StreamLinksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$StreamHistoryTable, List<StreamHistoryRow>>
  _streamHistoryRefsTable(_$UserDatabase db) => MultiTypedResultKey.fromTable(
    db.streamHistory,
    aliasName: $_aliasNameGenerator(db.streamLinks.id, db.streamHistory.linkId),
  );

  $$StreamHistoryTableProcessedTableManager get streamHistoryRefs {
    final manager = $$StreamHistoryTableTableManager(
      $_db,
      $_db.streamHistory,
    ).filter((f) => f.linkId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_streamHistoryRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StreamHealthTable, List<StreamHealthRow>>
  _streamHealthRefsTable(_$UserDatabase db) => MultiTypedResultKey.fromTable(
    db.streamHealth,
    aliasName: $_aliasNameGenerator(db.streamLinks.id, db.streamHealth.linkId),
  );

  $$StreamHealthTableProcessedTableManager get streamHealthRefs {
    final manager = $$StreamHealthTableTableManager(
      $_db,
      $_db.streamHealth,
    ).filter((f) => f.linkId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_streamHealthRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StreamLinksTableFilterComposer
    extends Composer<_$UserDatabase, $StreamLinksTable> {
  $$StreamLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> streamHistoryRefs(
    Expression<bool> Function($$StreamHistoryTableFilterComposer f) f,
  ) {
    final $$StreamHistoryTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.streamHistory,
      getReferencedColumn: (t) => t.linkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamHistoryTableFilterComposer(
            $db: $db,
            $table: $db.streamHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> streamHealthRefs(
    Expression<bool> Function($$StreamHealthTableFilterComposer f) f,
  ) {
    final $$StreamHealthTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.streamHealth,
      getReferencedColumn: (t) => t.linkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamHealthTableFilterComposer(
            $db: $db,
            $table: $db.streamHealth,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StreamLinksTableOrderingComposer
    extends Composer<_$UserDatabase, $StreamLinksTable> {
  $$StreamLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StreamLinksTableAnnotationComposer
    extends Composer<_$UserDatabase, $StreamLinksTable> {
  $$StreamLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  Expression<T> streamHistoryRefs<T extends Object>(
    Expression<T> Function($$StreamHistoryTableAnnotationComposer a) f,
  ) {
    final $$StreamHistoryTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.streamHistory,
      getReferencedColumn: (t) => t.linkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamHistoryTableAnnotationComposer(
            $db: $db,
            $table: $db.streamHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> streamHealthRefs<T extends Object>(
    Expression<T> Function($$StreamHealthTableAnnotationComposer a) f,
  ) {
    final $$StreamHealthTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.streamHealth,
      getReferencedColumn: (t) => t.linkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamHealthTableAnnotationComposer(
            $db: $db,
            $table: $db.streamHealth,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StreamLinksTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $StreamLinksTable,
          StreamLinkRow,
          $$StreamLinksTableFilterComposer,
          $$StreamLinksTableOrderingComposer,
          $$StreamLinksTableAnnotationComposer,
          $$StreamLinksTableCreateCompanionBuilder,
          $$StreamLinksTableUpdateCompanionBuilder,
          (StreamLinkRow, $$StreamLinksTableReferences),
          StreamLinkRow,
          PrefetchHooks Function({
            bool streamHistoryRefs,
            bool streamHealthRefs,
          })
        > {
  $$StreamLinksTableTableManager(_$UserDatabase db, $StreamLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StreamLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StreamLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StreamLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
              }) => StreamLinksCompanion(
                id: id,
                url: url,
                title: title,
                type: type,
                addedAt: addedAt,
                lastPlayedAt: lastPlayedAt,
                lastPositionMs: lastPositionMs,
                isFavorite: isFavorite,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String url,
                Value<String?> title = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
              }) => StreamLinksCompanion.insert(
                id: id,
                url: url,
                title: title,
                type: type,
                addedAt: addedAt,
                lastPlayedAt: lastPlayedAt,
                lastPositionMs: lastPositionMs,
                isFavorite: isFavorite,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$StreamLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({streamHistoryRefs = false, streamHealthRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (streamHistoryRefs) db.streamHistory,
                    if (streamHealthRefs) db.streamHealth,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (streamHistoryRefs)
                        await $_getPrefetchedData<
                          StreamLinkRow,
                          $StreamLinksTable,
                          StreamHistoryRow
                        >(
                          currentTable: table,
                          referencedTable: $$StreamLinksTableReferences
                              ._streamHistoryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StreamLinksTableReferences(
                                db,
                                table,
                                p0,
                              ).streamHistoryRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.linkId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (streamHealthRefs)
                        await $_getPrefetchedData<
                          StreamLinkRow,
                          $StreamLinksTable,
                          StreamHealthRow
                        >(
                          currentTable: table,
                          referencedTable: $$StreamLinksTableReferences
                              ._streamHealthRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StreamLinksTableReferences(
                                db,
                                table,
                                p0,
                              ).streamHealthRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.linkId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$StreamLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $StreamLinksTable,
      StreamLinkRow,
      $$StreamLinksTableFilterComposer,
      $$StreamLinksTableOrderingComposer,
      $$StreamLinksTableAnnotationComposer,
      $$StreamLinksTableCreateCompanionBuilder,
      $$StreamLinksTableUpdateCompanionBuilder,
      (StreamLinkRow, $$StreamLinksTableReferences),
      StreamLinkRow,
      PrefetchHooks Function({bool streamHistoryRefs, bool streamHealthRefs})
    >;
typedef $$StreamHistoryTableCreateCompanionBuilder =
    StreamHistoryCompanion Function({
      Value<int> id,
      required int linkId,
      Value<DateTime> playedAt,
      required String result,
      Value<String?> engineUsed,
      Value<String?> error,
    });
typedef $$StreamHistoryTableUpdateCompanionBuilder =
    StreamHistoryCompanion Function({
      Value<int> id,
      Value<int> linkId,
      Value<DateTime> playedAt,
      Value<String> result,
      Value<String?> engineUsed,
      Value<String?> error,
    });

final class $$StreamHistoryTableReferences
    extends
        BaseReferences<_$UserDatabase, $StreamHistoryTable, StreamHistoryRow> {
  $$StreamHistoryTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $StreamLinksTable _linkIdTable(_$UserDatabase db) =>
      db.streamLinks.createAlias(
        $_aliasNameGenerator(db.streamHistory.linkId, db.streamLinks.id),
      );

  $$StreamLinksTableProcessedTableManager get linkId {
    final $_column = $_itemColumn<int>('link_id')!;

    final manager = $$StreamLinksTableTableManager(
      $_db,
      $_db.streamLinks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_linkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StreamHistoryTableFilterComposer
    extends Composer<_$UserDatabase, $StreamHistoryTable> {
  $$StreamHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  $$StreamLinksTableFilterComposer get linkId {
    final $$StreamLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableFilterComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHistoryTableOrderingComposer
    extends Composer<_$UserDatabase, $StreamHistoryTable> {
  $$StreamHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  $$StreamLinksTableOrderingComposer get linkId {
    final $$StreamLinksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableOrderingComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHistoryTableAnnotationComposer
    extends Composer<_$UserDatabase, $StreamHistoryTable> {
  $$StreamHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<String> get engineUsed => $composableBuilder(
    column: $table.engineUsed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  $$StreamLinksTableAnnotationComposer get linkId {
    final $$StreamLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHistoryTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $StreamHistoryTable,
          StreamHistoryRow,
          $$StreamHistoryTableFilterComposer,
          $$StreamHistoryTableOrderingComposer,
          $$StreamHistoryTableAnnotationComposer,
          $$StreamHistoryTableCreateCompanionBuilder,
          $$StreamHistoryTableUpdateCompanionBuilder,
          (StreamHistoryRow, $$StreamHistoryTableReferences),
          StreamHistoryRow,
          PrefetchHooks Function({bool linkId})
        > {
  $$StreamHistoryTableTableManager(_$UserDatabase db, $StreamHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StreamHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StreamHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StreamHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> linkId = const Value.absent(),
                Value<DateTime> playedAt = const Value.absent(),
                Value<String> result = const Value.absent(),
                Value<String?> engineUsed = const Value.absent(),
                Value<String?> error = const Value.absent(),
              }) => StreamHistoryCompanion(
                id: id,
                linkId: linkId,
                playedAt: playedAt,
                result: result,
                engineUsed: engineUsed,
                error: error,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int linkId,
                Value<DateTime> playedAt = const Value.absent(),
                required String result,
                Value<String?> engineUsed = const Value.absent(),
                Value<String?> error = const Value.absent(),
              }) => StreamHistoryCompanion.insert(
                id: id,
                linkId: linkId,
                playedAt: playedAt,
                result: result,
                engineUsed: engineUsed,
                error: error,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$StreamHistoryTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({linkId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (linkId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.linkId,
                                referencedTable: $$StreamHistoryTableReferences
                                    ._linkIdTable(db),
                                referencedColumn: $$StreamHistoryTableReferences
                                    ._linkIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StreamHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $StreamHistoryTable,
      StreamHistoryRow,
      $$StreamHistoryTableFilterComposer,
      $$StreamHistoryTableOrderingComposer,
      $$StreamHistoryTableAnnotationComposer,
      $$StreamHistoryTableCreateCompanionBuilder,
      $$StreamHistoryTableUpdateCompanionBuilder,
      (StreamHistoryRow, $$StreamHistoryTableReferences),
      StreamHistoryRow,
      PrefetchHooks Function({bool linkId})
    >;
typedef $$StreamHealthTableCreateCompanionBuilder =
    StreamHealthCompanion Function({
      Value<int> linkId,
      Value<int> successCount,
      Value<int> failCount,
      Value<DateTime?> lastFailAt,
      Value<String?> lastSuccessEngine,
    });
typedef $$StreamHealthTableUpdateCompanionBuilder =
    StreamHealthCompanion Function({
      Value<int> linkId,
      Value<int> successCount,
      Value<int> failCount,
      Value<DateTime?> lastFailAt,
      Value<String?> lastSuccessEngine,
    });

final class $$StreamHealthTableReferences
    extends
        BaseReferences<_$UserDatabase, $StreamHealthTable, StreamHealthRow> {
  $$StreamHealthTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $StreamLinksTable _linkIdTable(_$UserDatabase db) =>
      db.streamLinks.createAlias(
        $_aliasNameGenerator(db.streamHealth.linkId, db.streamLinks.id),
      );

  $$StreamLinksTableProcessedTableManager get linkId {
    final $_column = $_itemColumn<int>('link_id')!;

    final manager = $$StreamLinksTableTableManager(
      $_db,
      $_db.streamLinks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_linkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StreamHealthTableFilterComposer
    extends Composer<_$UserDatabase, $StreamHealthTable> {
  $$StreamHealthTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failCount => $composableBuilder(
    column: $table.failCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastFailAt => $composableBuilder(
    column: $table.lastFailAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSuccessEngine => $composableBuilder(
    column: $table.lastSuccessEngine,
    builder: (column) => ColumnFilters(column),
  );

  $$StreamLinksTableFilterComposer get linkId {
    final $$StreamLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableFilterComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHealthTableOrderingComposer
    extends Composer<_$UserDatabase, $StreamHealthTable> {
  $$StreamHealthTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failCount => $composableBuilder(
    column: $table.failCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastFailAt => $composableBuilder(
    column: $table.lastFailAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSuccessEngine => $composableBuilder(
    column: $table.lastSuccessEngine,
    builder: (column) => ColumnOrderings(column),
  );

  $$StreamLinksTableOrderingComposer get linkId {
    final $$StreamLinksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableOrderingComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHealthTableAnnotationComposer
    extends Composer<_$UserDatabase, $StreamHealthTable> {
  $$StreamHealthTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get successCount => $composableBuilder(
    column: $table.successCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failCount =>
      $composableBuilder(column: $table.failCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastFailAt => $composableBuilder(
    column: $table.lastFailAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSuccessEngine => $composableBuilder(
    column: $table.lastSuccessEngine,
    builder: (column) => column,
  );

  $$StreamLinksTableAnnotationComposer get linkId {
    final $$StreamLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkId,
      referencedTable: $db.streamLinks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StreamLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.streamLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StreamHealthTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $StreamHealthTable,
          StreamHealthRow,
          $$StreamHealthTableFilterComposer,
          $$StreamHealthTableOrderingComposer,
          $$StreamHealthTableAnnotationComposer,
          $$StreamHealthTableCreateCompanionBuilder,
          $$StreamHealthTableUpdateCompanionBuilder,
          (StreamHealthRow, $$StreamHealthTableReferences),
          StreamHealthRow,
          PrefetchHooks Function({bool linkId})
        > {
  $$StreamHealthTableTableManager(_$UserDatabase db, $StreamHealthTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StreamHealthTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StreamHealthTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StreamHealthTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> linkId = const Value.absent(),
                Value<int> successCount = const Value.absent(),
                Value<int> failCount = const Value.absent(),
                Value<DateTime?> lastFailAt = const Value.absent(),
                Value<String?> lastSuccessEngine = const Value.absent(),
              }) => StreamHealthCompanion(
                linkId: linkId,
                successCount: successCount,
                failCount: failCount,
                lastFailAt: lastFailAt,
                lastSuccessEngine: lastSuccessEngine,
              ),
          createCompanionCallback:
              ({
                Value<int> linkId = const Value.absent(),
                Value<int> successCount = const Value.absent(),
                Value<int> failCount = const Value.absent(),
                Value<DateTime?> lastFailAt = const Value.absent(),
                Value<String?> lastSuccessEngine = const Value.absent(),
              }) => StreamHealthCompanion.insert(
                linkId: linkId,
                successCount: successCount,
                failCount: failCount,
                lastFailAt: lastFailAt,
                lastSuccessEngine: lastSuccessEngine,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$StreamHealthTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({linkId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (linkId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.linkId,
                                referencedTable: $$StreamHealthTableReferences
                                    ._linkIdTable(db),
                                referencedColumn: $$StreamHealthTableReferences
                                    ._linkIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StreamHealthTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $StreamHealthTable,
      StreamHealthRow,
      $$StreamHealthTableFilterComposer,
      $$StreamHealthTableOrderingComposer,
      $$StreamHealthTableAnnotationComposer,
      $$StreamHealthTableCreateCompanionBuilder,
      $$StreamHealthTableUpdateCompanionBuilder,
      (StreamHealthRow, $$StreamHealthTableReferences),
      StreamHealthRow,
      PrefetchHooks Function({bool linkId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$UserDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$UserDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$UserDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $AppSettingsTable,
          AppSettingRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingRow,
            BaseReferences<_$UserDatabase, $AppSettingsTable, AppSettingRow>,
          ),
          AppSettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$UserDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $AppSettingsTable,
      AppSettingRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingRow,
        BaseReferences<_$UserDatabase, $AppSettingsTable, AppSettingRow>,
      ),
      AppSettingRow,
      PrefetchHooks Function()
    >;
typedef $$CollectionsTableCreateCompanionBuilder =
    CollectionsCompanion Function({
      Value<int> id,
      required String name,
      Value<DateTime> createdAt,
    });
typedef $$CollectionsTableUpdateCompanionBuilder =
    CollectionsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
    });

final class $$CollectionsTableReferences
    extends BaseReferences<_$UserDatabase, $CollectionsTable, CollectionRow> {
  $$CollectionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CollectionItemsTable, List<CollectionItemRow>>
  _collectionItemsRefsTable(_$UserDatabase db) => MultiTypedResultKey.fromTable(
    db.collectionItems,
    aliasName: $_aliasNameGenerator(
      db.collections.id,
      db.collectionItems.collectionId,
    ),
  );

  $$CollectionItemsTableProcessedTableManager get collectionItemsRefs {
    final manager = $$CollectionItemsTableTableManager(
      $_db,
      $_db.collectionItems,
    ).filter((f) => f.collectionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _collectionItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CollectionsTableFilterComposer
    extends Composer<_$UserDatabase, $CollectionsTable> {
  $$CollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> collectionItemsRefs(
    Expression<bool> Function($$CollectionItemsTableFilterComposer f) f,
  ) {
    final $$CollectionItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionItems,
      getReferencedColumn: (t) => t.collectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CollectionItemsTableFilterComposer(
            $db: $db,
            $table: $db.collectionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CollectionsTableOrderingComposer
    extends Composer<_$UserDatabase, $CollectionsTable> {
  $$CollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionsTableAnnotationComposer
    extends Composer<_$UserDatabase, $CollectionsTable> {
  $$CollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> collectionItemsRefs<T extends Object>(
    Expression<T> Function($$CollectionItemsTableAnnotationComposer a) f,
  ) {
    final $$CollectionItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.collectionItems,
      getReferencedColumn: (t) => t.collectionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CollectionItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.collectionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CollectionsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $CollectionsTable,
          CollectionRow,
          $$CollectionsTableFilterComposer,
          $$CollectionsTableOrderingComposer,
          $$CollectionsTableAnnotationComposer,
          $$CollectionsTableCreateCompanionBuilder,
          $$CollectionsTableUpdateCompanionBuilder,
          (CollectionRow, $$CollectionsTableReferences),
          CollectionRow,
          PrefetchHooks Function({bool collectionItemsRefs})
        > {
  $$CollectionsTableTableManager(_$UserDatabase db, $CollectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CollectionsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<DateTime> createdAt = const Value.absent(),
              }) => CollectionsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CollectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({collectionItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (collectionItemsRefs) db.collectionItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (collectionItemsRefs)
                    await $_getPrefetchedData<
                      CollectionRow,
                      $CollectionsTable,
                      CollectionItemRow
                    >(
                      currentTable: table,
                      referencedTable: $$CollectionsTableReferences
                          ._collectionItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CollectionsTableReferences(
                            db,
                            table,
                            p0,
                          ).collectionItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.collectionId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $CollectionsTable,
      CollectionRow,
      $$CollectionsTableFilterComposer,
      $$CollectionsTableOrderingComposer,
      $$CollectionsTableAnnotationComposer,
      $$CollectionsTableCreateCompanionBuilder,
      $$CollectionsTableUpdateCompanionBuilder,
      (CollectionRow, $$CollectionsTableReferences),
      CollectionRow,
      PrefetchHooks Function({bool collectionItemsRefs})
    >;
typedef $$CollectionItemsTableCreateCompanionBuilder =
    CollectionItemsCompanion Function({
      Value<int> id,
      required int collectionId,
      required String mediaKey,
    });
typedef $$CollectionItemsTableUpdateCompanionBuilder =
    CollectionItemsCompanion Function({
      Value<int> id,
      Value<int> collectionId,
      Value<String> mediaKey,
    });

final class $$CollectionItemsTableReferences
    extends
        BaseReferences<
          _$UserDatabase,
          $CollectionItemsTable,
          CollectionItemRow
        > {
  $$CollectionItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CollectionsTable _collectionIdTable(_$UserDatabase db) =>
      db.collections.createAlias(
        $_aliasNameGenerator(
          db.collectionItems.collectionId,
          db.collections.id,
        ),
      );

  $$CollectionsTableProcessedTableManager get collectionId {
    final $_column = $_itemColumn<int>('collection_id')!;

    final manager = $$CollectionsTableTableManager(
      $_db,
      $_db.collections,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_collectionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CollectionItemsTableFilterComposer
    extends Composer<_$UserDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  $$CollectionsTableFilterComposer get collectionId {
    final $$CollectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CollectionsTableFilterComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionItemsTableOrderingComposer
    extends Composer<_$UserDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  $$CollectionsTableOrderingComposer get collectionId {
    final $$CollectionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CollectionsTableOrderingComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionItemsTableAnnotationComposer
    extends Composer<_$UserDatabase, $CollectionItemsTable> {
  $$CollectionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  $$CollectionsTableAnnotationComposer get collectionId {
    final $$CollectionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.collectionId,
      referencedTable: $db.collections,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CollectionsTableAnnotationComposer(
            $db: $db,
            $table: $db.collections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CollectionItemsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $CollectionItemsTable,
          CollectionItemRow,
          $$CollectionItemsTableFilterComposer,
          $$CollectionItemsTableOrderingComposer,
          $$CollectionItemsTableAnnotationComposer,
          $$CollectionItemsTableCreateCompanionBuilder,
          $$CollectionItemsTableUpdateCompanionBuilder,
          (CollectionItemRow, $$CollectionItemsTableReferences),
          CollectionItemRow,
          PrefetchHooks Function({bool collectionId})
        > {
  $$CollectionItemsTableTableManager(
    _$UserDatabase db,
    $CollectionItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> collectionId = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
              }) => CollectionItemsCompanion(
                id: id,
                collectionId: collectionId,
                mediaKey: mediaKey,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int collectionId,
                required String mediaKey,
              }) => CollectionItemsCompanion.insert(
                id: id,
                collectionId: collectionId,
                mediaKey: mediaKey,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CollectionItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({collectionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (collectionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.collectionId,
                                referencedTable:
                                    $$CollectionItemsTableReferences
                                        ._collectionIdTable(db),
                                referencedColumn:
                                    $$CollectionItemsTableReferences
                                        ._collectionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CollectionItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $CollectionItemsTable,
      CollectionItemRow,
      $$CollectionItemsTableFilterComposer,
      $$CollectionItemsTableOrderingComposer,
      $$CollectionItemsTableAnnotationComposer,
      $$CollectionItemsTableCreateCompanionBuilder,
      $$CollectionItemsTableUpdateCompanionBuilder,
      (CollectionItemRow, $$CollectionItemsTableReferences),
      CollectionItemRow,
      PrefetchHooks Function({bool collectionId})
    >;
typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> settingsJson,
      Value<bool> isActive,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> settingsJson,
      Value<bool> isActive,
    });

class $$UserProfilesTableFilterComposer
    extends Composer<_$UserDatabase, $UserProfilesTable> {
  $$UserProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfilesTableOrderingComposer
    extends Composer<_$UserDatabase, $UserProfilesTable> {
  $$UserProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfilesTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserProfilesTable> {
  $$UserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$UserProfilesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserProfilesTable,
          UserProfileRow,
          $$UserProfilesTableFilterComposer,
          $$UserProfilesTableOrderingComposer,
          $$UserProfilesTableAnnotationComposer,
          $$UserProfilesTableCreateCompanionBuilder,
          $$UserProfilesTableUpdateCompanionBuilder,
          (
            UserProfileRow,
            BaseReferences<_$UserDatabase, $UserProfilesTable, UserProfileRow>,
          ),
          UserProfileRow,
          PrefetchHooks Function()
        > {
  $$UserProfilesTableTableManager(_$UserDatabase db, $UserProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> settingsJson = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => UserProfilesCompanion(
                id: id,
                name: name,
                settingsJson: settingsJson,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> settingsJson = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => UserProfilesCompanion.insert(
                id: id,
                name: name,
                settingsJson: settingsJson,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserProfilesTable,
      UserProfileRow,
      $$UserProfilesTableFilterComposer,
      $$UserProfilesTableOrderingComposer,
      $$UserProfilesTableAnnotationComposer,
      $$UserProfilesTableCreateCompanionBuilder,
      $$UserProfilesTableUpdateCompanionBuilder,
      (
        UserProfileRow,
        BaseReferences<_$UserDatabase, $UserProfilesTable, UserProfileRow>,
      ),
      UserProfileRow,
      PrefetchHooks Function()
    >;
typedef $$MusicQueuesTableCreateCompanionBuilder =
    MusicQueuesCompanion Function({
      required String id,
      required String name,
      Value<String> sourceKind,
      Value<String> sourceRef,
      Value<int> currentIndex,
      Value<int> positionMs,
      Value<bool> shuffleEnabled,
      Value<String> repeatMode,
      Value<bool> stopAfterCurrent,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$MusicQueuesTableUpdateCompanionBuilder =
    MusicQueuesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> sourceKind,
      Value<String> sourceRef,
      Value<int> currentIndex,
      Value<int> positionMs,
      Value<bool> shuffleEnabled,
      Value<String> repeatMode,
      Value<bool> stopAfterCurrent,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$MusicQueuesTableFilterComposer
    extends Composer<_$UserDatabase, $MusicQueuesTable> {
  $$MusicQueuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shuffleEnabled => $composableBuilder(
    column: $table.shuffleEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repeatMode => $composableBuilder(
    column: $table.repeatMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get stopAfterCurrent => $composableBuilder(
    column: $table.stopAfterCurrent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicQueuesTableOrderingComposer
    extends Composer<_$UserDatabase, $MusicQueuesTable> {
  $$MusicQueuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shuffleEnabled => $composableBuilder(
    column: $table.shuffleEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repeatMode => $composableBuilder(
    column: $table.repeatMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stopAfterCurrent => $composableBuilder(
    column: $table.stopAfterCurrent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicQueuesTableAnnotationComposer
    extends Composer<_$UserDatabase, $MusicQueuesTable> {
  $$MusicQueuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceRef =>
      $composableBuilder(column: $table.sourceRef, builder: (column) => column);

  GeneratedColumn<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get shuffleEnabled => $composableBuilder(
    column: $table.shuffleEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get repeatMode => $composableBuilder(
    column: $table.repeatMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get stopAfterCurrent => $composableBuilder(
    column: $table.stopAfterCurrent,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MusicQueuesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $MusicQueuesTable,
          MusicQueue,
          $$MusicQueuesTableFilterComposer,
          $$MusicQueuesTableOrderingComposer,
          $$MusicQueuesTableAnnotationComposer,
          $$MusicQueuesTableCreateCompanionBuilder,
          $$MusicQueuesTableUpdateCompanionBuilder,
          (
            MusicQueue,
            BaseReferences<_$UserDatabase, $MusicQueuesTable, MusicQueue>,
          ),
          MusicQueue,
          PrefetchHooks Function()
        > {
  $$MusicQueuesTableTableManager(_$UserDatabase db, $MusicQueuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicQueuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicQueuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicQueuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> sourceKind = const Value.absent(),
                Value<String> sourceRef = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<bool> shuffleEnabled = const Value.absent(),
                Value<String> repeatMode = const Value.absent(),
                Value<bool> stopAfterCurrent = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MusicQueuesCompanion(
                id: id,
                name: name,
                sourceKind: sourceKind,
                sourceRef: sourceRef,
                currentIndex: currentIndex,
                positionMs: positionMs,
                shuffleEnabled: shuffleEnabled,
                repeatMode: repeatMode,
                stopAfterCurrent: stopAfterCurrent,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> sourceKind = const Value.absent(),
                Value<String> sourceRef = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<bool> shuffleEnabled = const Value.absent(),
                Value<String> repeatMode = const Value.absent(),
                Value<bool> stopAfterCurrent = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MusicQueuesCompanion.insert(
                id: id,
                name: name,
                sourceKind: sourceKind,
                sourceRef: sourceRef,
                currentIndex: currentIndex,
                positionMs: positionMs,
                shuffleEnabled: shuffleEnabled,
                repeatMode: repeatMode,
                stopAfterCurrent: stopAfterCurrent,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicQueuesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $MusicQueuesTable,
      MusicQueue,
      $$MusicQueuesTableFilterComposer,
      $$MusicQueuesTableOrderingComposer,
      $$MusicQueuesTableAnnotationComposer,
      $$MusicQueuesTableCreateCompanionBuilder,
      $$MusicQueuesTableUpdateCompanionBuilder,
      (
        MusicQueue,
        BaseReferences<_$UserDatabase, $MusicQueuesTable, MusicQueue>,
      ),
      MusicQueue,
      PrefetchHooks Function()
    >;
typedef $$MusicQueueItemsTableCreateCompanionBuilder =
    MusicQueueItemsCompanion Function({
      Value<int> id,
      required String queueId,
      required int sortOrder,
      required String mediaKey,
      required String uri,
      Value<String> titleSnapshot,
    });
typedef $$MusicQueueItemsTableUpdateCompanionBuilder =
    MusicQueueItemsCompanion Function({
      Value<int> id,
      Value<String> queueId,
      Value<int> sortOrder,
      Value<String> mediaKey,
      Value<String> uri,
      Value<String> titleSnapshot,
    });

class $$MusicQueueItemsTableFilterComposer
    extends Composer<_$UserDatabase, $MusicQueueItemsTable> {
  $$MusicQueueItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get queueId => $composableBuilder(
    column: $table.queueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleSnapshot => $composableBuilder(
    column: $table.titleSnapshot,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicQueueItemsTableOrderingComposer
    extends Composer<_$UserDatabase, $MusicQueueItemsTable> {
  $$MusicQueueItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get queueId => $composableBuilder(
    column: $table.queueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleSnapshot => $composableBuilder(
    column: $table.titleSnapshot,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicQueueItemsTableAnnotationComposer
    extends Composer<_$UserDatabase, $MusicQueueItemsTable> {
  $$MusicQueueItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get queueId =>
      $composableBuilder(column: $table.queueId, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get titleSnapshot => $composableBuilder(
    column: $table.titleSnapshot,
    builder: (column) => column,
  );
}

class $$MusicQueueItemsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $MusicQueueItemsTable,
          MusicQueueItem,
          $$MusicQueueItemsTableFilterComposer,
          $$MusicQueueItemsTableOrderingComposer,
          $$MusicQueueItemsTableAnnotationComposer,
          $$MusicQueueItemsTableCreateCompanionBuilder,
          $$MusicQueueItemsTableUpdateCompanionBuilder,
          (
            MusicQueueItem,
            BaseReferences<
              _$UserDatabase,
              $MusicQueueItemsTable,
              MusicQueueItem
            >,
          ),
          MusicQueueItem,
          PrefetchHooks Function()
        > {
  $$MusicQueueItemsTableTableManager(
    _$UserDatabase db,
    $MusicQueueItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicQueueItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicQueueItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicQueueItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> queueId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> titleSnapshot = const Value.absent(),
              }) => MusicQueueItemsCompanion(
                id: id,
                queueId: queueId,
                sortOrder: sortOrder,
                mediaKey: mediaKey,
                uri: uri,
                titleSnapshot: titleSnapshot,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String queueId,
                required int sortOrder,
                required String mediaKey,
                required String uri,
                Value<String> titleSnapshot = const Value.absent(),
              }) => MusicQueueItemsCompanion.insert(
                id: id,
                queueId: queueId,
                sortOrder: sortOrder,
                mediaKey: mediaKey,
                uri: uri,
                titleSnapshot: titleSnapshot,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicQueueItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $MusicQueueItemsTable,
      MusicQueueItem,
      $$MusicQueueItemsTableFilterComposer,
      $$MusicQueueItemsTableOrderingComposer,
      $$MusicQueueItemsTableAnnotationComposer,
      $$MusicQueueItemsTableCreateCompanionBuilder,
      $$MusicQueueItemsTableUpdateCompanionBuilder,
      (
        MusicQueueItem,
        BaseReferences<_$UserDatabase, $MusicQueueItemsTable, MusicQueueItem>,
      ),
      MusicQueueItem,
      PrefetchHooks Function()
    >;
typedef $$MusicPlayLogsTableCreateCompanionBuilder =
    MusicPlayLogsCompanion Function({
      Value<int> id,
      required String mediaKey,
      required int playedAtMs,
      required int listenedMs,
      Value<bool> completed,
      Value<bool> skipped,
    });
typedef $$MusicPlayLogsTableUpdateCompanionBuilder =
    MusicPlayLogsCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<int> playedAtMs,
      Value<int> listenedMs,
      Value<bool> completed,
      Value<bool> skipped,
    });

class $$MusicPlayLogsTableFilterComposer
    extends Composer<_$UserDatabase, $MusicPlayLogsTable> {
  $$MusicPlayLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playedAtMs => $composableBuilder(
    column: $table.playedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get skipped => $composableBuilder(
    column: $table.skipped,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicPlayLogsTableOrderingComposer
    extends Composer<_$UserDatabase, $MusicPlayLogsTable> {
  $$MusicPlayLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playedAtMs => $composableBuilder(
    column: $table.playedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get skipped => $composableBuilder(
    column: $table.skipped,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicPlayLogsTableAnnotationComposer
    extends Composer<_$UserDatabase, $MusicPlayLogsTable> {
  $$MusicPlayLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<int> get playedAtMs => $composableBuilder(
    column: $table.playedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  GeneratedColumn<bool> get skipped =>
      $composableBuilder(column: $table.skipped, builder: (column) => column);
}

class $$MusicPlayLogsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $MusicPlayLogsTable,
          MusicPlayLog,
          $$MusicPlayLogsTableFilterComposer,
          $$MusicPlayLogsTableOrderingComposer,
          $$MusicPlayLogsTableAnnotationComposer,
          $$MusicPlayLogsTableCreateCompanionBuilder,
          $$MusicPlayLogsTableUpdateCompanionBuilder,
          (
            MusicPlayLog,
            BaseReferences<_$UserDatabase, $MusicPlayLogsTable, MusicPlayLog>,
          ),
          MusicPlayLog,
          PrefetchHooks Function()
        > {
  $$MusicPlayLogsTableTableManager(_$UserDatabase db, $MusicPlayLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicPlayLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicPlayLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicPlayLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<int> playedAtMs = const Value.absent(),
                Value<int> listenedMs = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<bool> skipped = const Value.absent(),
              }) => MusicPlayLogsCompanion(
                id: id,
                mediaKey: mediaKey,
                playedAtMs: playedAtMs,
                listenedMs: listenedMs,
                completed: completed,
                skipped: skipped,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required int playedAtMs,
                required int listenedMs,
                Value<bool> completed = const Value.absent(),
                Value<bool> skipped = const Value.absent(),
              }) => MusicPlayLogsCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                playedAtMs: playedAtMs,
                listenedMs: listenedMs,
                completed: completed,
                skipped: skipped,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicPlayLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $MusicPlayLogsTable,
      MusicPlayLog,
      $$MusicPlayLogsTableFilterComposer,
      $$MusicPlayLogsTableOrderingComposer,
      $$MusicPlayLogsTableAnnotationComposer,
      $$MusicPlayLogsTableCreateCompanionBuilder,
      $$MusicPlayLogsTableUpdateCompanionBuilder,
      (
        MusicPlayLog,
        BaseReferences<_$UserDatabase, $MusicPlayLogsTable, MusicPlayLog>,
      ),
      MusicPlayLog,
      PrefetchHooks Function()
    >;
typedef $$TagEditHistoryTableCreateCompanionBuilder =
    TagEditHistoryCompanion Function({
      Value<int> id,
      required String mediaKey,
      required String filePath,
      required String beforeJson,
      required String afterJson,
      required int editedAtMs,
      Value<bool> reverted,
    });
typedef $$TagEditHistoryTableUpdateCompanionBuilder =
    TagEditHistoryCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<String> filePath,
      Value<String> beforeJson,
      Value<String> afterJson,
      Value<int> editedAtMs,
      Value<bool> reverted,
    });

class $$TagEditHistoryTableFilterComposer
    extends Composer<_$UserDatabase, $TagEditHistoryTable> {
  $$TagEditHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get afterJson => $composableBuilder(
    column: $table.afterJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get editedAtMs => $composableBuilder(
    column: $table.editedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reverted => $composableBuilder(
    column: $table.reverted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TagEditHistoryTableOrderingComposer
    extends Composer<_$UserDatabase, $TagEditHistoryTable> {
  $$TagEditHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get afterJson => $composableBuilder(
    column: $table.afterJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get editedAtMs => $composableBuilder(
    column: $table.editedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reverted => $composableBuilder(
    column: $table.reverted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagEditHistoryTableAnnotationComposer
    extends Composer<_$UserDatabase, $TagEditHistoryTable> {
  $$TagEditHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get afterJson =>
      $composableBuilder(column: $table.afterJson, builder: (column) => column);

  GeneratedColumn<int> get editedAtMs => $composableBuilder(
    column: $table.editedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get reverted =>
      $composableBuilder(column: $table.reverted, builder: (column) => column);
}

class $$TagEditHistoryTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $TagEditHistoryTable,
          TagEditHistoryData,
          $$TagEditHistoryTableFilterComposer,
          $$TagEditHistoryTableOrderingComposer,
          $$TagEditHistoryTableAnnotationComposer,
          $$TagEditHistoryTableCreateCompanionBuilder,
          $$TagEditHistoryTableUpdateCompanionBuilder,
          (
            TagEditHistoryData,
            BaseReferences<
              _$UserDatabase,
              $TagEditHistoryTable,
              TagEditHistoryData
            >,
          ),
          TagEditHistoryData,
          PrefetchHooks Function()
        > {
  $$TagEditHistoryTableTableManager(
    _$UserDatabase db,
    $TagEditHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagEditHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagEditHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagEditHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> beforeJson = const Value.absent(),
                Value<String> afterJson = const Value.absent(),
                Value<int> editedAtMs = const Value.absent(),
                Value<bool> reverted = const Value.absent(),
              }) => TagEditHistoryCompanion(
                id: id,
                mediaKey: mediaKey,
                filePath: filePath,
                beforeJson: beforeJson,
                afterJson: afterJson,
                editedAtMs: editedAtMs,
                reverted: reverted,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required String filePath,
                required String beforeJson,
                required String afterJson,
                required int editedAtMs,
                Value<bool> reverted = const Value.absent(),
              }) => TagEditHistoryCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                filePath: filePath,
                beforeJson: beforeJson,
                afterJson: afterJson,
                editedAtMs: editedAtMs,
                reverted: reverted,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TagEditHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $TagEditHistoryTable,
      TagEditHistoryData,
      $$TagEditHistoryTableFilterComposer,
      $$TagEditHistoryTableOrderingComposer,
      $$TagEditHistoryTableAnnotationComposer,
      $$TagEditHistoryTableCreateCompanionBuilder,
      $$TagEditHistoryTableUpdateCompanionBuilder,
      (
        TagEditHistoryData,
        BaseReferences<
          _$UserDatabase,
          $TagEditHistoryTable,
          TagEditHistoryData
        >,
      ),
      TagEditHistoryData,
      PrefetchHooks Function()
    >;
typedef $$DeviceEqProfilesTableCreateCompanionBuilder =
    DeviceEqProfilesCompanion Function({
      required String deviceKey,
      required String deviceLabel,
      required String routeType,
      Value<String> presetName,
      Value<String> bandsJson,
      Value<int> bass,
      Value<int> virtualizer,
      Value<int> boost,
      Value<bool> limiter,
      Value<bool> autoLevel,
      Value<bool> denoise,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$DeviceEqProfilesTableUpdateCompanionBuilder =
    DeviceEqProfilesCompanion Function({
      Value<String> deviceKey,
      Value<String> deviceLabel,
      Value<String> routeType,
      Value<String> presetName,
      Value<String> bandsJson,
      Value<int> bass,
      Value<int> virtualizer,
      Value<int> boost,
      Value<bool> limiter,
      Value<bool> autoLevel,
      Value<bool> denoise,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$DeviceEqProfilesTableFilterComposer
    extends Composer<_$UserDatabase, $DeviceEqProfilesTable> {
  $$DeviceEqProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceKey => $composableBuilder(
    column: $table.deviceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceLabel => $composableBuilder(
    column: $table.deviceLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeType => $composableBuilder(
    column: $table.routeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get presetName => $composableBuilder(
    column: $table.presetName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandsJson => $composableBuilder(
    column: $table.bandsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bass => $composableBuilder(
    column: $table.bass,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get boost => $composableBuilder(
    column: $table.boost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get limiter => $composableBuilder(
    column: $table.limiter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoLevel => $composableBuilder(
    column: $table.autoLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get denoise => $composableBuilder(
    column: $table.denoise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceEqProfilesTableOrderingComposer
    extends Composer<_$UserDatabase, $DeviceEqProfilesTable> {
  $$DeviceEqProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceKey => $composableBuilder(
    column: $table.deviceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceLabel => $composableBuilder(
    column: $table.deviceLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeType => $composableBuilder(
    column: $table.routeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get presetName => $composableBuilder(
    column: $table.presetName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandsJson => $composableBuilder(
    column: $table.bandsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bass => $composableBuilder(
    column: $table.bass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get boost => $composableBuilder(
    column: $table.boost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get limiter => $composableBuilder(
    column: $table.limiter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoLevel => $composableBuilder(
    column: $table.autoLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get denoise => $composableBuilder(
    column: $table.denoise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceEqProfilesTableAnnotationComposer
    extends Composer<_$UserDatabase, $DeviceEqProfilesTable> {
  $$DeviceEqProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceKey =>
      $composableBuilder(column: $table.deviceKey, builder: (column) => column);

  GeneratedColumn<String> get deviceLabel => $composableBuilder(
    column: $table.deviceLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get routeType =>
      $composableBuilder(column: $table.routeType, builder: (column) => column);

  GeneratedColumn<String> get presetName => $composableBuilder(
    column: $table.presetName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bandsJson =>
      $composableBuilder(column: $table.bandsJson, builder: (column) => column);

  GeneratedColumn<int> get bass =>
      $composableBuilder(column: $table.bass, builder: (column) => column);

  GeneratedColumn<int> get virtualizer => $composableBuilder(
    column: $table.virtualizer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get boost =>
      $composableBuilder(column: $table.boost, builder: (column) => column);

  GeneratedColumn<bool> get limiter =>
      $composableBuilder(column: $table.limiter, builder: (column) => column);

  GeneratedColumn<bool> get autoLevel =>
      $composableBuilder(column: $table.autoLevel, builder: (column) => column);

  GeneratedColumn<bool> get denoise =>
      $composableBuilder(column: $table.denoise, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$DeviceEqProfilesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $DeviceEqProfilesTable,
          DeviceEqProfile,
          $$DeviceEqProfilesTableFilterComposer,
          $$DeviceEqProfilesTableOrderingComposer,
          $$DeviceEqProfilesTableAnnotationComposer,
          $$DeviceEqProfilesTableCreateCompanionBuilder,
          $$DeviceEqProfilesTableUpdateCompanionBuilder,
          (
            DeviceEqProfile,
            BaseReferences<
              _$UserDatabase,
              $DeviceEqProfilesTable,
              DeviceEqProfile
            >,
          ),
          DeviceEqProfile,
          PrefetchHooks Function()
        > {
  $$DeviceEqProfilesTableTableManager(
    _$UserDatabase db,
    $DeviceEqProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceEqProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceEqProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceEqProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceKey = const Value.absent(),
                Value<String> deviceLabel = const Value.absent(),
                Value<String> routeType = const Value.absent(),
                Value<String> presetName = const Value.absent(),
                Value<String> bandsJson = const Value.absent(),
                Value<int> bass = const Value.absent(),
                Value<int> virtualizer = const Value.absent(),
                Value<int> boost = const Value.absent(),
                Value<bool> limiter = const Value.absent(),
                Value<bool> autoLevel = const Value.absent(),
                Value<bool> denoise = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeviceEqProfilesCompanion(
                deviceKey: deviceKey,
                deviceLabel: deviceLabel,
                routeType: routeType,
                presetName: presetName,
                bandsJson: bandsJson,
                bass: bass,
                virtualizer: virtualizer,
                boost: boost,
                limiter: limiter,
                autoLevel: autoLevel,
                denoise: denoise,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceKey,
                required String deviceLabel,
                required String routeType,
                Value<String> presetName = const Value.absent(),
                Value<String> bandsJson = const Value.absent(),
                Value<int> bass = const Value.absent(),
                Value<int> virtualizer = const Value.absent(),
                Value<int> boost = const Value.absent(),
                Value<bool> limiter = const Value.absent(),
                Value<bool> autoLevel = const Value.absent(),
                Value<bool> denoise = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => DeviceEqProfilesCompanion.insert(
                deviceKey: deviceKey,
                deviceLabel: deviceLabel,
                routeType: routeType,
                presetName: presetName,
                bandsJson: bandsJson,
                bass: bass,
                virtualizer: virtualizer,
                boost: boost,
                limiter: limiter,
                autoLevel: autoLevel,
                denoise: denoise,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceEqProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $DeviceEqProfilesTable,
      DeviceEqProfile,
      $$DeviceEqProfilesTableFilterComposer,
      $$DeviceEqProfilesTableOrderingComposer,
      $$DeviceEqProfilesTableAnnotationComposer,
      $$DeviceEqProfilesTableCreateCompanionBuilder,
      $$DeviceEqProfilesTableUpdateCompanionBuilder,
      (
        DeviceEqProfile,
        BaseReferences<_$UserDatabase, $DeviceEqProfilesTable, DeviceEqProfile>,
      ),
      DeviceEqProfile,
      PrefetchHooks Function()
    >;
typedef $$TrackSpeedPrefsTableCreateCompanionBuilder =
    TrackSpeedPrefsCompanion Function({
      required String mediaKey,
      Value<double> speed,
      Value<bool> speechMode,
      Value<bool> rememberPosition,
      Value<int> resumePositionMs,
      Value<int> rowid,
    });
typedef $$TrackSpeedPrefsTableUpdateCompanionBuilder =
    TrackSpeedPrefsCompanion Function({
      Value<String> mediaKey,
      Value<double> speed,
      Value<bool> speechMode,
      Value<bool> rememberPosition,
      Value<int> resumePositionMs,
      Value<int> rowid,
    });

class $$TrackSpeedPrefsTableFilterComposer
    extends Composer<_$UserDatabase, $TrackSpeedPrefsTable> {
  $$TrackSpeedPrefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get speechMode => $composableBuilder(
    column: $table.speechMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rememberPosition => $composableBuilder(
    column: $table.rememberPosition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resumePositionMs => $composableBuilder(
    column: $table.resumePositionMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrackSpeedPrefsTableOrderingComposer
    extends Composer<_$UserDatabase, $TrackSpeedPrefsTable> {
  $$TrackSpeedPrefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get speechMode => $composableBuilder(
    column: $table.speechMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rememberPosition => $composableBuilder(
    column: $table.rememberPosition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resumePositionMs => $composableBuilder(
    column: $table.resumePositionMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrackSpeedPrefsTableAnnotationComposer
    extends Composer<_$UserDatabase, $TrackSpeedPrefsTable> {
  $$TrackSpeedPrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<bool> get speechMode => $composableBuilder(
    column: $table.speechMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get rememberPosition => $composableBuilder(
    column: $table.rememberPosition,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resumePositionMs => $composableBuilder(
    column: $table.resumePositionMs,
    builder: (column) => column,
  );
}

class $$TrackSpeedPrefsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $TrackSpeedPrefsTable,
          TrackSpeedPref,
          $$TrackSpeedPrefsTableFilterComposer,
          $$TrackSpeedPrefsTableOrderingComposer,
          $$TrackSpeedPrefsTableAnnotationComposer,
          $$TrackSpeedPrefsTableCreateCompanionBuilder,
          $$TrackSpeedPrefsTableUpdateCompanionBuilder,
          (
            TrackSpeedPref,
            BaseReferences<
              _$UserDatabase,
              $TrackSpeedPrefsTable,
              TrackSpeedPref
            >,
          ),
          TrackSpeedPref,
          PrefetchHooks Function()
        > {
  $$TrackSpeedPrefsTableTableManager(
    _$UserDatabase db,
    $TrackSpeedPrefsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackSpeedPrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackSpeedPrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackSpeedPrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<bool> speechMode = const Value.absent(),
                Value<bool> rememberPosition = const Value.absent(),
                Value<int> resumePositionMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackSpeedPrefsCompanion(
                mediaKey: mediaKey,
                speed: speed,
                speechMode: speechMode,
                rememberPosition: rememberPosition,
                resumePositionMs: resumePositionMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                Value<double> speed = const Value.absent(),
                Value<bool> speechMode = const Value.absent(),
                Value<bool> rememberPosition = const Value.absent(),
                Value<int> resumePositionMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackSpeedPrefsCompanion.insert(
                mediaKey: mediaKey,
                speed: speed,
                speechMode: speechMode,
                rememberPosition: rememberPosition,
                resumePositionMs: resumePositionMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrackSpeedPrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $TrackSpeedPrefsTable,
      TrackSpeedPref,
      $$TrackSpeedPrefsTableFilterComposer,
      $$TrackSpeedPrefsTableOrderingComposer,
      $$TrackSpeedPrefsTableAnnotationComposer,
      $$TrackSpeedPrefsTableCreateCompanionBuilder,
      $$TrackSpeedPrefsTableUpdateCompanionBuilder,
      (
        TrackSpeedPref,
        BaseReferences<_$UserDatabase, $TrackSpeedPrefsTable, TrackSpeedPref>,
      ),
      TrackSpeedPref,
      PrefetchHooks Function()
    >;
typedef $$ReplayGainCacheTableCreateCompanionBuilder =
    ReplayGainCacheCompanion Function({
      required String mediaKey,
      Value<double> trackGainDb,
      Value<double> trackPeak,
      Value<double> albumGainDb,
      Value<double> albumPeak,
      Value<String> source,
      required int scannedAtMs,
      Value<int> rowid,
    });
typedef $$ReplayGainCacheTableUpdateCompanionBuilder =
    ReplayGainCacheCompanion Function({
      Value<String> mediaKey,
      Value<double> trackGainDb,
      Value<double> trackPeak,
      Value<double> albumGainDb,
      Value<double> albumPeak,
      Value<String> source,
      Value<int> scannedAtMs,
      Value<int> rowid,
    });

class $$ReplayGainCacheTableFilterComposer
    extends Composer<_$UserDatabase, $ReplayGainCacheTable> {
  $$ReplayGainCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get trackGainDb => $composableBuilder(
    column: $table.trackGainDb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get trackPeak => $composableBuilder(
    column: $table.trackPeak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get albumGainDb => $composableBuilder(
    column: $table.albumGainDb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get albumPeak => $composableBuilder(
    column: $table.albumPeak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scannedAtMs => $composableBuilder(
    column: $table.scannedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReplayGainCacheTableOrderingComposer
    extends Composer<_$UserDatabase, $ReplayGainCacheTable> {
  $$ReplayGainCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get trackGainDb => $composableBuilder(
    column: $table.trackGainDb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get trackPeak => $composableBuilder(
    column: $table.trackPeak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get albumGainDb => $composableBuilder(
    column: $table.albumGainDb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get albumPeak => $composableBuilder(
    column: $table.albumPeak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scannedAtMs => $composableBuilder(
    column: $table.scannedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReplayGainCacheTableAnnotationComposer
    extends Composer<_$UserDatabase, $ReplayGainCacheTable> {
  $$ReplayGainCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<double> get trackGainDb => $composableBuilder(
    column: $table.trackGainDb,
    builder: (column) => column,
  );

  GeneratedColumn<double> get trackPeak =>
      $composableBuilder(column: $table.trackPeak, builder: (column) => column);

  GeneratedColumn<double> get albumGainDb => $composableBuilder(
    column: $table.albumGainDb,
    builder: (column) => column,
  );

  GeneratedColumn<double> get albumPeak =>
      $composableBuilder(column: $table.albumPeak, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get scannedAtMs => $composableBuilder(
    column: $table.scannedAtMs,
    builder: (column) => column,
  );
}

class $$ReplayGainCacheTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $ReplayGainCacheTable,
          ReplayGainCacheData,
          $$ReplayGainCacheTableFilterComposer,
          $$ReplayGainCacheTableOrderingComposer,
          $$ReplayGainCacheTableAnnotationComposer,
          $$ReplayGainCacheTableCreateCompanionBuilder,
          $$ReplayGainCacheTableUpdateCompanionBuilder,
          (
            ReplayGainCacheData,
            BaseReferences<
              _$UserDatabase,
              $ReplayGainCacheTable,
              ReplayGainCacheData
            >,
          ),
          ReplayGainCacheData,
          PrefetchHooks Function()
        > {
  $$ReplayGainCacheTableTableManager(
    _$UserDatabase db,
    $ReplayGainCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReplayGainCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReplayGainCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReplayGainCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<double> trackGainDb = const Value.absent(),
                Value<double> trackPeak = const Value.absent(),
                Value<double> albumGainDb = const Value.absent(),
                Value<double> albumPeak = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> scannedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReplayGainCacheCompanion(
                mediaKey: mediaKey,
                trackGainDb: trackGainDb,
                trackPeak: trackPeak,
                albumGainDb: albumGainDb,
                albumPeak: albumPeak,
                source: source,
                scannedAtMs: scannedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                Value<double> trackGainDb = const Value.absent(),
                Value<double> trackPeak = const Value.absent(),
                Value<double> albumGainDb = const Value.absent(),
                Value<double> albumPeak = const Value.absent(),
                Value<String> source = const Value.absent(),
                required int scannedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ReplayGainCacheCompanion.insert(
                mediaKey: mediaKey,
                trackGainDb: trackGainDb,
                trackPeak: trackPeak,
                albumGainDb: albumGainDb,
                albumPeak: albumPeak,
                source: source,
                scannedAtMs: scannedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReplayGainCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $ReplayGainCacheTable,
      ReplayGainCacheData,
      $$ReplayGainCacheTableFilterComposer,
      $$ReplayGainCacheTableOrderingComposer,
      $$ReplayGainCacheTableAnnotationComposer,
      $$ReplayGainCacheTableCreateCompanionBuilder,
      $$ReplayGainCacheTableUpdateCompanionBuilder,
      (
        ReplayGainCacheData,
        BaseReferences<
          _$UserDatabase,
          $ReplayGainCacheTable,
          ReplayGainCacheData
        >,
      ),
      ReplayGainCacheData,
      PrefetchHooks Function()
    >;
typedef $$MusicSettingsKvTableCreateCompanionBuilder =
    MusicSettingsKvCompanion Function({
      required String key,
      required String valueJson,
      Value<int> rowid,
    });
typedef $$MusicSettingsKvTableUpdateCompanionBuilder =
    MusicSettingsKvCompanion Function({
      Value<String> key,
      Value<String> valueJson,
      Value<int> rowid,
    });

class $$MusicSettingsKvTableFilterComposer
    extends Composer<_$UserDatabase, $MusicSettingsKvTable> {
  $$MusicSettingsKvTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicSettingsKvTableOrderingComposer
    extends Composer<_$UserDatabase, $MusicSettingsKvTable> {
  $$MusicSettingsKvTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicSettingsKvTableAnnotationComposer
    extends Composer<_$UserDatabase, $MusicSettingsKvTable> {
  $$MusicSettingsKvTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);
}

class $$MusicSettingsKvTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $MusicSettingsKvTable,
          MusicSettingsKvData,
          $$MusicSettingsKvTableFilterComposer,
          $$MusicSettingsKvTableOrderingComposer,
          $$MusicSettingsKvTableAnnotationComposer,
          $$MusicSettingsKvTableCreateCompanionBuilder,
          $$MusicSettingsKvTableUpdateCompanionBuilder,
          (
            MusicSettingsKvData,
            BaseReferences<
              _$UserDatabase,
              $MusicSettingsKvTable,
              MusicSettingsKvData
            >,
          ),
          MusicSettingsKvData,
          PrefetchHooks Function()
        > {
  $$MusicSettingsKvTableTableManager(
    _$UserDatabase db,
    $MusicSettingsKvTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicSettingsKvTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicSettingsKvTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicSettingsKvTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MusicSettingsKvCompanion(
                key: key,
                valueJson: valueJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String valueJson,
                Value<int> rowid = const Value.absent(),
              }) => MusicSettingsKvCompanion.insert(
                key: key,
                valueJson: valueJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicSettingsKvTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $MusicSettingsKvTable,
      MusicSettingsKvData,
      $$MusicSettingsKvTableFilterComposer,
      $$MusicSettingsKvTableOrderingComposer,
      $$MusicSettingsKvTableAnnotationComposer,
      $$MusicSettingsKvTableCreateCompanionBuilder,
      $$MusicSettingsKvTableUpdateCompanionBuilder,
      (
        MusicSettingsKvData,
        BaseReferences<
          _$UserDatabase,
          $MusicSettingsKvTable,
          MusicSettingsKvData
        >,
      ),
      MusicSettingsKvData,
      PrefetchHooks Function()
    >;

class $UserDatabaseManager {
  final _$UserDatabase _db;
  $UserDatabaseManager(this._db);
  $$ResumePositionsTableTableManager get resumePositions =>
      $$ResumePositionsTableTableManager(_db, _db.resumePositions);
  $$PlaybackHistoryTableTableManager get playbackHistory =>
      $$PlaybackHistoryTableTableManager(_db, _db.playbackHistory);
  $$WatchedRangesTableTableManager get watchedRanges =>
      $$WatchedRangesTableTableManager(_db, _db.watchedRanges);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$FavoritesTableTableManager get favorites =>
      $$FavoritesTableTableManager(_db, _db.favorites);
  $$PlaylistsTableTableManager get playlists =>
      $$PlaylistsTableTableManager(_db, _db.playlists);
  $$PlaylistItemsTableTableManager get playlistItems =>
      $$PlaylistItemsTableTableManager(_db, _db.playlistItems);
  $$SmartPlaylistsTableTableManager get smartPlaylists =>
      $$SmartPlaylistsTableTableManager(_db, _db.smartPlaylists);
  $$PlaybackQueueTableTableManager get playbackQueue =>
      $$PlaybackQueueTableTableManager(_db, _db.playbackQueue);
  $$FileProfilesTableTableManager get fileProfiles =>
      $$FileProfilesTableTableManager(_db, _db.fileProfiles);
  $$EqualizerPresetsTableTableManager get equalizerPresets =>
      $$EqualizerPresetsTableTableManager(_db, _db.equalizerPresets);
  $$GesturePresetsTableTableManager get gesturePresets =>
      $$GesturePresetsTableTableManager(_db, _db.gesturePresets);
  $$EngineCompatibilityTableTableManager get engineCompatibility =>
      $$EngineCompatibilityTableTableManager(_db, _db.engineCompatibility);
  $$MusicStatsTableTableManager get musicStats =>
      $$MusicStatsTableTableManager(_db, _db.musicStats);
  $$DailyStatsTableTableManager get dailyStats =>
      $$DailyStatsTableTableManager(_db, _db.dailyStats);
  $$StreamLinksTableTableManager get streamLinks =>
      $$StreamLinksTableTableManager(_db, _db.streamLinks);
  $$StreamHistoryTableTableManager get streamHistory =>
      $$StreamHistoryTableTableManager(_db, _db.streamHistory);
  $$StreamHealthTableTableManager get streamHealth =>
      $$StreamHealthTableTableManager(_db, _db.streamHealth);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$CollectionsTableTableManager get collections =>
      $$CollectionsTableTableManager(_db, _db.collections);
  $$CollectionItemsTableTableManager get collectionItems =>
      $$CollectionItemsTableTableManager(_db, _db.collectionItems);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
  $$MusicQueuesTableTableManager get musicQueues =>
      $$MusicQueuesTableTableManager(_db, _db.musicQueues);
  $$MusicQueueItemsTableTableManager get musicQueueItems =>
      $$MusicQueueItemsTableTableManager(_db, _db.musicQueueItems);
  $$MusicPlayLogsTableTableManager get musicPlayLogs =>
      $$MusicPlayLogsTableTableManager(_db, _db.musicPlayLogs);
  $$TagEditHistoryTableTableManager get tagEditHistory =>
      $$TagEditHistoryTableTableManager(_db, _db.tagEditHistory);
  $$DeviceEqProfilesTableTableManager get deviceEqProfiles =>
      $$DeviceEqProfilesTableTableManager(_db, _db.deviceEqProfiles);
  $$TrackSpeedPrefsTableTableManager get trackSpeedPrefs =>
      $$TrackSpeedPrefsTableTableManager(_db, _db.trackSpeedPrefs);
  $$ReplayGainCacheTableTableManager get replayGainCache =>
      $$ReplayGainCacheTableTableManager(_db, _db.replayGainCache);
  $$MusicSettingsKvTableTableManager get musicSettingsKv =>
      $$MusicSettingsKvTableTableManager(_db, _db.musicSettingsKv);
}
