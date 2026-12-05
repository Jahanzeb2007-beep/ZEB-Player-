// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_database.dart';

// ignore_for_file: type=lint
class $FoldersTable extends Folders with TableInfo<$FoldersTable, FolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoldersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemCountMeta = const VerificationMeta(
    'itemCount',
  );
  @override
  late final GeneratedColumn<int> itemCount = GeneratedColumn<int>(
    'item_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    path,
    name,
    parentId,
    itemCount,
    isHidden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<FolderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('item_count')) {
      context.handle(
        _itemCountMeta,
        itemCount.isAcceptableOrUnknown(data['item_count']!, _itemCountMeta),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FolderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
      itemCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_count'],
      )!,
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
    );
  }

  @override
  $FoldersTable createAlias(String alias) {
    return $FoldersTable(attachedDatabase, alias);
  }
}

class FolderRow extends DataClass implements Insertable<FolderRow> {
  final int id;
  final String path;
  final String name;
  final int? parentId;
  final int itemCount;
  final bool isHidden;
  const FolderRow({
    required this.id,
    required this.path,
    required this.name,
    this.parentId,
    required this.itemCount,
    required this.isHidden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path'] = Variable<String>(path);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    map['item_count'] = Variable<int>(itemCount);
    map['is_hidden'] = Variable<bool>(isHidden);
    return map;
  }

  FoldersCompanion toCompanion(bool nullToAbsent) {
    return FoldersCompanion(
      id: Value(id),
      path: Value(path),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      itemCount: Value(itemCount),
      isHidden: Value(isHidden),
    );
  }

  factory FolderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FolderRow(
      id: serializer.fromJson<int>(json['id']),
      path: serializer.fromJson<String>(json['path']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      itemCount: serializer.fromJson<int>(json['itemCount']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'path': serializer.toJson<String>(path),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<int?>(parentId),
      'itemCount': serializer.toJson<int>(itemCount),
      'isHidden': serializer.toJson<bool>(isHidden),
    };
  }

  FolderRow copyWith({
    int? id,
    String? path,
    String? name,
    Value<int?> parentId = const Value.absent(),
    int? itemCount,
    bool? isHidden,
  }) => FolderRow(
    id: id ?? this.id,
    path: path ?? this.path,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
    itemCount: itemCount ?? this.itemCount,
    isHidden: isHidden ?? this.isHidden,
  );
  FolderRow copyWithCompanion(FoldersCompanion data) {
    return FolderRow(
      id: data.id.present ? data.id.value : this.id,
      path: data.path.present ? data.path.value : this.path,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      itemCount: data.itemCount.present ? data.itemCount.value : this.itemCount,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FolderRow(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('itemCount: $itemCount, ')
          ..write('isHidden: $isHidden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, path, name, parentId, itemCount, isHidden);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FolderRow &&
          other.id == this.id &&
          other.path == this.path &&
          other.name == this.name &&
          other.parentId == this.parentId &&
          other.itemCount == this.itemCount &&
          other.isHidden == this.isHidden);
}

class FoldersCompanion extends UpdateCompanion<FolderRow> {
  final Value<int> id;
  final Value<String> path;
  final Value<String> name;
  final Value<int?> parentId;
  final Value<int> itemCount;
  final Value<bool> isHidden;
  const FoldersCompanion({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
    this.itemCount = const Value.absent(),
    this.isHidden = const Value.absent(),
  });
  FoldersCompanion.insert({
    this.id = const Value.absent(),
    required String path,
    required String name,
    this.parentId = const Value.absent(),
    this.itemCount = const Value.absent(),
    this.isHidden = const Value.absent(),
  }) : path = Value(path),
       name = Value(name);
  static Insertable<FolderRow> custom({
    Expression<int>? id,
    Expression<String>? path,
    Expression<String>? name,
    Expression<int>? parentId,
    Expression<int>? itemCount,
    Expression<bool>? isHidden,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (path != null) 'path': path,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (itemCount != null) 'item_count': itemCount,
      if (isHidden != null) 'is_hidden': isHidden,
    });
  }

  FoldersCompanion copyWith({
    Value<int>? id,
    Value<String>? path,
    Value<String>? name,
    Value<int?>? parentId,
    Value<int>? itemCount,
    Value<bool>? isHidden,
  }) {
    return FoldersCompanion(
      id: id ?? this.id,
      path: path ?? this.path,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      itemCount: itemCount ?? this.itemCount,
      isHidden: isHidden ?? this.isHidden,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (itemCount.present) {
      map['item_count'] = Variable<int>(itemCount.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoldersCompanion(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('itemCount: $itemCount, ')
          ..write('isHidden: $isHidden')
          ..write(')'))
        .toString();
  }
}

class $MediaItemsTable extends MediaItems
    with TableInfo<$MediaItemsTable, MediaItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<int> folderId = GeneratedColumn<int>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES folders (id)',
    ),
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
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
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
  static const VerificationMeta _modifiedAtMeta = const VerificationMeta(
    'modifiedAt',
  );
  @override
  late final GeneratedColumn<int> modifiedAt = GeneratedColumn<int>(
    'modified_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _containerMeta = const VerificationMeta(
    'container',
  );
  @override
  late final GeneratedColumn<String> container = GeneratedColumn<String>(
    'container',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bitrateMeta = const VerificationMeta(
    'bitrate',
  );
  @override
  late final GeneratedColumn<int> bitrate = GeneratedColumn<int>(
    'bitrate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isMissingMeta = const VerificationMeta(
    'isMissing',
  );
  @override
  late final GeneratedColumn<bool> isMissing = GeneratedColumn<bool>(
    'is_missing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_missing" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isNewMeta = const VerificationMeta('isNew');
  @override
  late final GeneratedColumn<bool> isNew = GeneratedColumn<bool>(
    'is_new',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_new" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    uri,
    fileName,
    folderId,
    type,
    size,
    durationMs,
    modifiedAt,
    addedAt,
    mime,
    container,
    bitrate,
    isMissing,
    isNew,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaItemRow> instance, {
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
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('size')) {
      context.handle(
        _sizeMeta,
        size.isAcceptableOrUnknown(data['size']!, _sizeMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('modified_at')) {
      context.handle(
        _modifiedAtMeta,
        modifiedAt.isAcceptableOrUnknown(data['modified_at']!, _modifiedAtMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    }
    if (data.containsKey('container')) {
      context.handle(
        _containerMeta,
        container.isAcceptableOrUnknown(data['container']!, _containerMeta),
      );
    }
    if (data.containsKey('bitrate')) {
      context.handle(
        _bitrateMeta,
        bitrate.isAcceptableOrUnknown(data['bitrate']!, _bitrateMeta),
      );
    }
    if (data.containsKey('is_missing')) {
      context.handle(
        _isMissingMeta,
        isMissing.isAcceptableOrUnknown(data['is_missing']!, _isMissingMeta),
      );
    }
    if (data.containsKey('is_new')) {
      context.handle(
        _isNewMeta,
        isNew.isAcceptableOrUnknown(data['is_new']!, _isNewMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}folder_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      size: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      modifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}modified_at'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      ),
      container: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}container'],
      ),
      bitrate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bitrate'],
      ),
      isMissing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_missing'],
      )!,
      isNew: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_new'],
      )!,
    );
  }

  @override
  $MediaItemsTable createAlias(String alias) {
    return $MediaItemsTable(attachedDatabase, alias);
  }
}

class MediaItemRow extends DataClass implements Insertable<MediaItemRow> {
  final int id;

  /// Content key (see media_key.dart). History in the User database links to this.
  final String mediaKey;

  /// content:// URI or file path, exactly as the player opens it.
  final String uri;
  final String fileName;
  final int? folderId;

  /// 'video' or 'audio'.
  final String type;
  final int size;
  final int durationMs;
  final int modifiedAt;
  final DateTime addedAt;
  final String? mime;
  final String? container;
  final int? bitrate;
  final bool isMissing;
  final bool isNew;
  const MediaItemRow({
    required this.id,
    required this.mediaKey,
    required this.uri,
    required this.fileName,
    this.folderId,
    required this.type,
    required this.size,
    required this.durationMs,
    required this.modifiedAt,
    required this.addedAt,
    this.mime,
    this.container,
    this.bitrate,
    required this.isMissing,
    required this.isNew,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['uri'] = Variable<String>(uri);
    map['file_name'] = Variable<String>(fileName);
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<int>(folderId);
    }
    map['type'] = Variable<String>(type);
    map['size'] = Variable<int>(size);
    map['duration_ms'] = Variable<int>(durationMs);
    map['modified_at'] = Variable<int>(modifiedAt);
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || mime != null) {
      map['mime'] = Variable<String>(mime);
    }
    if (!nullToAbsent || container != null) {
      map['container'] = Variable<String>(container);
    }
    if (!nullToAbsent || bitrate != null) {
      map['bitrate'] = Variable<int>(bitrate);
    }
    map['is_missing'] = Variable<bool>(isMissing);
    map['is_new'] = Variable<bool>(isNew);
    return map;
  }

  MediaItemsCompanion toCompanion(bool nullToAbsent) {
    return MediaItemsCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      uri: Value(uri),
      fileName: Value(fileName),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      type: Value(type),
      size: Value(size),
      durationMs: Value(durationMs),
      modifiedAt: Value(modifiedAt),
      addedAt: Value(addedAt),
      mime: mime == null && nullToAbsent ? const Value.absent() : Value(mime),
      container: container == null && nullToAbsent
          ? const Value.absent()
          : Value(container),
      bitrate: bitrate == null && nullToAbsent
          ? const Value.absent()
          : Value(bitrate),
      isMissing: Value(isMissing),
      isNew: Value(isNew),
    );
  }

  factory MediaItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaItemRow(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      uri: serializer.fromJson<String>(json['uri']),
      fileName: serializer.fromJson<String>(json['fileName']),
      folderId: serializer.fromJson<int?>(json['folderId']),
      type: serializer.fromJson<String>(json['type']),
      size: serializer.fromJson<int>(json['size']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      modifiedAt: serializer.fromJson<int>(json['modifiedAt']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      mime: serializer.fromJson<String?>(json['mime']),
      container: serializer.fromJson<String?>(json['container']),
      bitrate: serializer.fromJson<int?>(json['bitrate']),
      isMissing: serializer.fromJson<bool>(json['isMissing']),
      isNew: serializer.fromJson<bool>(json['isNew']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'uri': serializer.toJson<String>(uri),
      'fileName': serializer.toJson<String>(fileName),
      'folderId': serializer.toJson<int?>(folderId),
      'type': serializer.toJson<String>(type),
      'size': serializer.toJson<int>(size),
      'durationMs': serializer.toJson<int>(durationMs),
      'modifiedAt': serializer.toJson<int>(modifiedAt),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'mime': serializer.toJson<String?>(mime),
      'container': serializer.toJson<String?>(container),
      'bitrate': serializer.toJson<int?>(bitrate),
      'isMissing': serializer.toJson<bool>(isMissing),
      'isNew': serializer.toJson<bool>(isNew),
    };
  }

  MediaItemRow copyWith({
    int? id,
    String? mediaKey,
    String? uri,
    String? fileName,
    Value<int?> folderId = const Value.absent(),
    String? type,
    int? size,
    int? durationMs,
    int? modifiedAt,
    DateTime? addedAt,
    Value<String?> mime = const Value.absent(),
    Value<String?> container = const Value.absent(),
    Value<int?> bitrate = const Value.absent(),
    bool? isMissing,
    bool? isNew,
  }) => MediaItemRow(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    uri: uri ?? this.uri,
    fileName: fileName ?? this.fileName,
    folderId: folderId.present ? folderId.value : this.folderId,
    type: type ?? this.type,
    size: size ?? this.size,
    durationMs: durationMs ?? this.durationMs,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    addedAt: addedAt ?? this.addedAt,
    mime: mime.present ? mime.value : this.mime,
    container: container.present ? container.value : this.container,
    bitrate: bitrate.present ? bitrate.value : this.bitrate,
    isMissing: isMissing ?? this.isMissing,
    isNew: isNew ?? this.isNew,
  );
  MediaItemRow copyWithCompanion(MediaItemsCompanion data) {
    return MediaItemRow(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      uri: data.uri.present ? data.uri.value : this.uri,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      type: data.type.present ? data.type.value : this.type,
      size: data.size.present ? data.size.value : this.size,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      modifiedAt: data.modifiedAt.present
          ? data.modifiedAt.value
          : this.modifiedAt,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      mime: data.mime.present ? data.mime.value : this.mime,
      container: data.container.present ? data.container.value : this.container,
      bitrate: data.bitrate.present ? data.bitrate.value : this.bitrate,
      isMissing: data.isMissing.present ? data.isMissing.value : this.isMissing,
      isNew: data.isNew.present ? data.isNew.value : this.isNew,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaItemRow(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('uri: $uri, ')
          ..write('fileName: $fileName, ')
          ..write('folderId: $folderId, ')
          ..write('type: $type, ')
          ..write('size: $size, ')
          ..write('durationMs: $durationMs, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('mime: $mime, ')
          ..write('container: $container, ')
          ..write('bitrate: $bitrate, ')
          ..write('isMissing: $isMissing, ')
          ..write('isNew: $isNew')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaKey,
    uri,
    fileName,
    folderId,
    type,
    size,
    durationMs,
    modifiedAt,
    addedAt,
    mime,
    container,
    bitrate,
    isMissing,
    isNew,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaItemRow &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.uri == this.uri &&
          other.fileName == this.fileName &&
          other.folderId == this.folderId &&
          other.type == this.type &&
          other.size == this.size &&
          other.durationMs == this.durationMs &&
          other.modifiedAt == this.modifiedAt &&
          other.addedAt == this.addedAt &&
          other.mime == this.mime &&
          other.container == this.container &&
          other.bitrate == this.bitrate &&
          other.isMissing == this.isMissing &&
          other.isNew == this.isNew);
}

class MediaItemsCompanion extends UpdateCompanion<MediaItemRow> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<String> uri;
  final Value<String> fileName;
  final Value<int?> folderId;
  final Value<String> type;
  final Value<int> size;
  final Value<int> durationMs;
  final Value<int> modifiedAt;
  final Value<DateTime> addedAt;
  final Value<String?> mime;
  final Value<String?> container;
  final Value<int?> bitrate;
  final Value<bool> isMissing;
  final Value<bool> isNew;
  const MediaItemsCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.uri = const Value.absent(),
    this.fileName = const Value.absent(),
    this.folderId = const Value.absent(),
    this.type = const Value.absent(),
    this.size = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.mime = const Value.absent(),
    this.container = const Value.absent(),
    this.bitrate = const Value.absent(),
    this.isMissing = const Value.absent(),
    this.isNew = const Value.absent(),
  });
  MediaItemsCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required String uri,
    required String fileName,
    this.folderId = const Value.absent(),
    this.type = const Value.absent(),
    this.size = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.mime = const Value.absent(),
    this.container = const Value.absent(),
    this.bitrate = const Value.absent(),
    this.isMissing = const Value.absent(),
    this.isNew = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       uri = Value(uri),
       fileName = Value(fileName);
  static Insertable<MediaItemRow> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<String>? uri,
    Expression<String>? fileName,
    Expression<int>? folderId,
    Expression<String>? type,
    Expression<int>? size,
    Expression<int>? durationMs,
    Expression<int>? modifiedAt,
    Expression<DateTime>? addedAt,
    Expression<String>? mime,
    Expression<String>? container,
    Expression<int>? bitrate,
    Expression<bool>? isMissing,
    Expression<bool>? isNew,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (uri != null) 'uri': uri,
      if (fileName != null) 'file_name': fileName,
      if (folderId != null) 'folder_id': folderId,
      if (type != null) 'type': type,
      if (size != null) 'size': size,
      if (durationMs != null) 'duration_ms': durationMs,
      if (modifiedAt != null) 'modified_at': modifiedAt,
      if (addedAt != null) 'added_at': addedAt,
      if (mime != null) 'mime': mime,
      if (container != null) 'container': container,
      if (bitrate != null) 'bitrate': bitrate,
      if (isMissing != null) 'is_missing': isMissing,
      if (isNew != null) 'is_new': isNew,
    });
  }

  MediaItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<String>? uri,
    Value<String>? fileName,
    Value<int?>? folderId,
    Value<String>? type,
    Value<int>? size,
    Value<int>? durationMs,
    Value<int>? modifiedAt,
    Value<DateTime>? addedAt,
    Value<String?>? mime,
    Value<String?>? container,
    Value<int?>? bitrate,
    Value<bool>? isMissing,
    Value<bool>? isNew,
  }) {
    return MediaItemsCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      uri: uri ?? this.uri,
      fileName: fileName ?? this.fileName,
      folderId: folderId ?? this.folderId,
      type: type ?? this.type,
      size: size ?? this.size,
      durationMs: durationMs ?? this.durationMs,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      addedAt: addedAt ?? this.addedAt,
      mime: mime ?? this.mime,
      container: container ?? this.container,
      bitrate: bitrate ?? this.bitrate,
      isMissing: isMissing ?? this.isMissing,
      isNew: isNew ?? this.isNew,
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
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<int>(folderId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (modifiedAt.present) {
      map['modified_at'] = Variable<int>(modifiedAt.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (container.present) {
      map['container'] = Variable<String>(container.value);
    }
    if (bitrate.present) {
      map['bitrate'] = Variable<int>(bitrate.value);
    }
    if (isMissing.present) {
      map['is_missing'] = Variable<bool>(isMissing.value);
    }
    if (isNew.present) {
      map['is_new'] = Variable<bool>(isNew.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaItemsCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('uri: $uri, ')
          ..write('fileName: $fileName, ')
          ..write('folderId: $folderId, ')
          ..write('type: $type, ')
          ..write('size: $size, ')
          ..write('durationMs: $durationMs, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('mime: $mime, ')
          ..write('container: $container, ')
          ..write('bitrate: $bitrate, ')
          ..write('isMissing: $isMissing, ')
          ..write('isNew: $isNew')
          ..write(')'))
        .toString();
  }
}

class $MediaTracksTable extends MediaTracks
    with TableInfo<$MediaTracksTable, MediaTrackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaTracksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codecMeta = const VerificationMeta('codec');
  @override
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fpsMeta = const VerificationMeta('fps');
  @override
  late final GeneratedColumn<double> fps = GeneratedColumn<double>(
    'fps',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _channelsMeta = const VerificationMeta(
    'channels',
  );
  @override
  late final GeneratedColumn<int> channels = GeneratedColumn<int>(
    'channels',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sampleRateMeta = const VerificationMeta(
    'sampleRate',
  );
  @override
  late final GeneratedColumn<int> sampleRate = GeneratedColumn<int>(
    'sample_rate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isExternalMeta = const VerificationMeta(
    'isExternal',
  );
  @override
  late final GeneratedColumn<bool> isExternal = GeneratedColumn<bool>(
    'is_external',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_external" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaId,
    kind,
    codec,
    language,
    width,
    height,
    fps,
    channels,
    sampleRate,
    isExternal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaTrackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('codec')) {
      context.handle(
        _codecMeta,
        codec.isAcceptableOrUnknown(data['codec']!, _codecMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('fps')) {
      context.handle(
        _fpsMeta,
        fps.isAcceptableOrUnknown(data['fps']!, _fpsMeta),
      );
    }
    if (data.containsKey('channels')) {
      context.handle(
        _channelsMeta,
        channels.isAcceptableOrUnknown(data['channels']!, _channelsMeta),
      );
    }
    if (data.containsKey('sample_rate')) {
      context.handle(
        _sampleRateMeta,
        sampleRate.isAcceptableOrUnknown(data['sample_rate']!, _sampleRateMeta),
      );
    }
    if (data.containsKey('is_external')) {
      context.handle(
        _isExternalMeta,
        isExternal.isAcceptableOrUnknown(data['is_external']!, _isExternalMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaTrackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaTrackRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      codec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codec'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      fps: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fps'],
      ),
      channels: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}channels'],
      ),
      sampleRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sample_rate'],
      ),
      isExternal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_external'],
      )!,
    );
  }

  @override
  $MediaTracksTable createAlias(String alias) {
    return $MediaTracksTable(attachedDatabase, alias);
  }
}

class MediaTrackRow extends DataClass implements Insertable<MediaTrackRow> {
  final int id;
  final int mediaId;

  /// 'video', 'audio' or 'subtitle'.
  final String kind;
  final String? codec;
  final String? language;
  final int? width;
  final int? height;
  final double? fps;
  final int? channels;
  final int? sampleRate;
  final bool isExternal;
  const MediaTrackRow({
    required this.id,
    required this.mediaId,
    required this.kind,
    this.codec,
    this.language,
    this.width,
    this.height,
    this.fps,
    this.channels,
    this.sampleRate,
    required this.isExternal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_id'] = Variable<int>(mediaId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || codec != null) {
      map['codec'] = Variable<String>(codec);
    }
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || fps != null) {
      map['fps'] = Variable<double>(fps);
    }
    if (!nullToAbsent || channels != null) {
      map['channels'] = Variable<int>(channels);
    }
    if (!nullToAbsent || sampleRate != null) {
      map['sample_rate'] = Variable<int>(sampleRate);
    }
    map['is_external'] = Variable<bool>(isExternal);
    return map;
  }

  MediaTracksCompanion toCompanion(bool nullToAbsent) {
    return MediaTracksCompanion(
      id: Value(id),
      mediaId: Value(mediaId),
      kind: Value(kind),
      codec: codec == null && nullToAbsent
          ? const Value.absent()
          : Value(codec),
      language: language == null && nullToAbsent
          ? const Value.absent()
          : Value(language),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      fps: fps == null && nullToAbsent ? const Value.absent() : Value(fps),
      channels: channels == null && nullToAbsent
          ? const Value.absent()
          : Value(channels),
      sampleRate: sampleRate == null && nullToAbsent
          ? const Value.absent()
          : Value(sampleRate),
      isExternal: Value(isExternal),
    );
  }

  factory MediaTrackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaTrackRow(
      id: serializer.fromJson<int>(json['id']),
      mediaId: serializer.fromJson<int>(json['mediaId']),
      kind: serializer.fromJson<String>(json['kind']),
      codec: serializer.fromJson<String?>(json['codec']),
      language: serializer.fromJson<String?>(json['language']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      fps: serializer.fromJson<double?>(json['fps']),
      channels: serializer.fromJson<int?>(json['channels']),
      sampleRate: serializer.fromJson<int?>(json['sampleRate']),
      isExternal: serializer.fromJson<bool>(json['isExternal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaId': serializer.toJson<int>(mediaId),
      'kind': serializer.toJson<String>(kind),
      'codec': serializer.toJson<String?>(codec),
      'language': serializer.toJson<String?>(language),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'fps': serializer.toJson<double?>(fps),
      'channels': serializer.toJson<int?>(channels),
      'sampleRate': serializer.toJson<int?>(sampleRate),
      'isExternal': serializer.toJson<bool>(isExternal),
    };
  }

  MediaTrackRow copyWith({
    int? id,
    int? mediaId,
    String? kind,
    Value<String?> codec = const Value.absent(),
    Value<String?> language = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<double?> fps = const Value.absent(),
    Value<int?> channels = const Value.absent(),
    Value<int?> sampleRate = const Value.absent(),
    bool? isExternal,
  }) => MediaTrackRow(
    id: id ?? this.id,
    mediaId: mediaId ?? this.mediaId,
    kind: kind ?? this.kind,
    codec: codec.present ? codec.value : this.codec,
    language: language.present ? language.value : this.language,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    fps: fps.present ? fps.value : this.fps,
    channels: channels.present ? channels.value : this.channels,
    sampleRate: sampleRate.present ? sampleRate.value : this.sampleRate,
    isExternal: isExternal ?? this.isExternal,
  );
  MediaTrackRow copyWithCompanion(MediaTracksCompanion data) {
    return MediaTrackRow(
      id: data.id.present ? data.id.value : this.id,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      kind: data.kind.present ? data.kind.value : this.kind,
      codec: data.codec.present ? data.codec.value : this.codec,
      language: data.language.present ? data.language.value : this.language,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      fps: data.fps.present ? data.fps.value : this.fps,
      channels: data.channels.present ? data.channels.value : this.channels,
      sampleRate: data.sampleRate.present
          ? data.sampleRate.value
          : this.sampleRate,
      isExternal: data.isExternal.present
          ? data.isExternal.value
          : this.isExternal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaTrackRow(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('codec: $codec, ')
          ..write('language: $language, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('fps: $fps, ')
          ..write('channels: $channels, ')
          ..write('sampleRate: $sampleRate, ')
          ..write('isExternal: $isExternal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaId,
    kind,
    codec,
    language,
    width,
    height,
    fps,
    channels,
    sampleRate,
    isExternal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaTrackRow &&
          other.id == this.id &&
          other.mediaId == this.mediaId &&
          other.kind == this.kind &&
          other.codec == this.codec &&
          other.language == this.language &&
          other.width == this.width &&
          other.height == this.height &&
          other.fps == this.fps &&
          other.channels == this.channels &&
          other.sampleRate == this.sampleRate &&
          other.isExternal == this.isExternal);
}

class MediaTracksCompanion extends UpdateCompanion<MediaTrackRow> {
  final Value<int> id;
  final Value<int> mediaId;
  final Value<String> kind;
  final Value<String?> codec;
  final Value<String?> language;
  final Value<int?> width;
  final Value<int?> height;
  final Value<double?> fps;
  final Value<int?> channels;
  final Value<int?> sampleRate;
  final Value<bool> isExternal;
  const MediaTracksCompanion({
    this.id = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.kind = const Value.absent(),
    this.codec = const Value.absent(),
    this.language = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.fps = const Value.absent(),
    this.channels = const Value.absent(),
    this.sampleRate = const Value.absent(),
    this.isExternal = const Value.absent(),
  });
  MediaTracksCompanion.insert({
    this.id = const Value.absent(),
    required int mediaId,
    required String kind,
    this.codec = const Value.absent(),
    this.language = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.fps = const Value.absent(),
    this.channels = const Value.absent(),
    this.sampleRate = const Value.absent(),
    this.isExternal = const Value.absent(),
  }) : mediaId = Value(mediaId),
       kind = Value(kind);
  static Insertable<MediaTrackRow> custom({
    Expression<int>? id,
    Expression<int>? mediaId,
    Expression<String>? kind,
    Expression<String>? codec,
    Expression<String>? language,
    Expression<int>? width,
    Expression<int>? height,
    Expression<double>? fps,
    Expression<int>? channels,
    Expression<int>? sampleRate,
    Expression<bool>? isExternal,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaId != null) 'media_id': mediaId,
      if (kind != null) 'kind': kind,
      if (codec != null) 'codec': codec,
      if (language != null) 'language': language,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (fps != null) 'fps': fps,
      if (channels != null) 'channels': channels,
      if (sampleRate != null) 'sample_rate': sampleRate,
      if (isExternal != null) 'is_external': isExternal,
    });
  }

  MediaTracksCompanion copyWith({
    Value<int>? id,
    Value<int>? mediaId,
    Value<String>? kind,
    Value<String?>? codec,
    Value<String?>? language,
    Value<int?>? width,
    Value<int?>? height,
    Value<double?>? fps,
    Value<int?>? channels,
    Value<int?>? sampleRate,
    Value<bool>? isExternal,
  }) {
    return MediaTracksCompanion(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      kind: kind ?? this.kind,
      codec: codec ?? this.codec,
      language: language ?? this.language,
      width: width ?? this.width,
      height: height ?? this.height,
      fps: fps ?? this.fps,
      channels: channels ?? this.channels,
      sampleRate: sampleRate ?? this.sampleRate,
      isExternal: isExternal ?? this.isExternal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (codec.present) {
      map['codec'] = Variable<String>(codec.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (fps.present) {
      map['fps'] = Variable<double>(fps.value);
    }
    if (channels.present) {
      map['channels'] = Variable<int>(channels.value);
    }
    if (sampleRate.present) {
      map['sample_rate'] = Variable<int>(sampleRate.value);
    }
    if (isExternal.present) {
      map['is_external'] = Variable<bool>(isExternal.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaTracksCompanion(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('codec: $codec, ')
          ..write('language: $language, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('fps: $fps, ')
          ..write('channels: $channels, ')
          ..write('sampleRate: $sampleRate, ')
          ..write('isExternal: $isExternal')
          ..write(')'))
        .toString();
  }
}

class $SubtitleFilesTable extends SubtitleFiles
    with TableInfo<$SubtitleFilesTable, SubtitleFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubtitleFilesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _encodingMeta = const VerificationMeta(
    'encoding',
  );
  @override
  late final GeneratedColumn<String> encoding = GeneratedColumn<String>(
    'encoding',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaId,
    path,
    format,
    language,
    encoding,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtitle_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubtitleFileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('encoding')) {
      context.handle(
        _encodingMeta,
        encoding.isAcceptableOrUnknown(data['encoding']!, _encodingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubtitleFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubtitleFileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      ),
      encoding: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encoding'],
      ),
    );
  }

  @override
  $SubtitleFilesTable createAlias(String alias) {
    return $SubtitleFilesTable(attachedDatabase, alias);
  }
}

class SubtitleFileRow extends DataClass implements Insertable<SubtitleFileRow> {
  final int id;
  final int mediaId;
  final String path;
  final String? format;
  final String? language;
  final String? encoding;
  const SubtitleFileRow({
    required this.id,
    required this.mediaId,
    required this.path,
    this.format,
    this.language,
    this.encoding,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_id'] = Variable<int>(mediaId);
    map['path'] = Variable<String>(path);
    if (!nullToAbsent || format != null) {
      map['format'] = Variable<String>(format);
    }
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    if (!nullToAbsent || encoding != null) {
      map['encoding'] = Variable<String>(encoding);
    }
    return map;
  }

  SubtitleFilesCompanion toCompanion(bool nullToAbsent) {
    return SubtitleFilesCompanion(
      id: Value(id),
      mediaId: Value(mediaId),
      path: Value(path),
      format: format == null && nullToAbsent
          ? const Value.absent()
          : Value(format),
      language: language == null && nullToAbsent
          ? const Value.absent()
          : Value(language),
      encoding: encoding == null && nullToAbsent
          ? const Value.absent()
          : Value(encoding),
    );
  }

  factory SubtitleFileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubtitleFileRow(
      id: serializer.fromJson<int>(json['id']),
      mediaId: serializer.fromJson<int>(json['mediaId']),
      path: serializer.fromJson<String>(json['path']),
      format: serializer.fromJson<String?>(json['format']),
      language: serializer.fromJson<String?>(json['language']),
      encoding: serializer.fromJson<String?>(json['encoding']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaId': serializer.toJson<int>(mediaId),
      'path': serializer.toJson<String>(path),
      'format': serializer.toJson<String?>(format),
      'language': serializer.toJson<String?>(language),
      'encoding': serializer.toJson<String?>(encoding),
    };
  }

  SubtitleFileRow copyWith({
    int? id,
    int? mediaId,
    String? path,
    Value<String?> format = const Value.absent(),
    Value<String?> language = const Value.absent(),
    Value<String?> encoding = const Value.absent(),
  }) => SubtitleFileRow(
    id: id ?? this.id,
    mediaId: mediaId ?? this.mediaId,
    path: path ?? this.path,
    format: format.present ? format.value : this.format,
    language: language.present ? language.value : this.language,
    encoding: encoding.present ? encoding.value : this.encoding,
  );
  SubtitleFileRow copyWithCompanion(SubtitleFilesCompanion data) {
    return SubtitleFileRow(
      id: data.id.present ? data.id.value : this.id,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      path: data.path.present ? data.path.value : this.path,
      format: data.format.present ? data.format.value : this.format,
      language: data.language.present ? data.language.value : this.language,
      encoding: data.encoding.present ? data.encoding.value : this.encoding,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubtitleFileRow(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('path: $path, ')
          ..write('format: $format, ')
          ..write('language: $language, ')
          ..write('encoding: $encoding')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mediaId, path, format, language, encoding);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtitleFileRow &&
          other.id == this.id &&
          other.mediaId == this.mediaId &&
          other.path == this.path &&
          other.format == this.format &&
          other.language == this.language &&
          other.encoding == this.encoding);
}

class SubtitleFilesCompanion extends UpdateCompanion<SubtitleFileRow> {
  final Value<int> id;
  final Value<int> mediaId;
  final Value<String> path;
  final Value<String?> format;
  final Value<String?> language;
  final Value<String?> encoding;
  const SubtitleFilesCompanion({
    this.id = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.path = const Value.absent(),
    this.format = const Value.absent(),
    this.language = const Value.absent(),
    this.encoding = const Value.absent(),
  });
  SubtitleFilesCompanion.insert({
    this.id = const Value.absent(),
    required int mediaId,
    required String path,
    this.format = const Value.absent(),
    this.language = const Value.absent(),
    this.encoding = const Value.absent(),
  }) : mediaId = Value(mediaId),
       path = Value(path);
  static Insertable<SubtitleFileRow> custom({
    Expression<int>? id,
    Expression<int>? mediaId,
    Expression<String>? path,
    Expression<String>? format,
    Expression<String>? language,
    Expression<String>? encoding,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaId != null) 'media_id': mediaId,
      if (path != null) 'path': path,
      if (format != null) 'format': format,
      if (language != null) 'language': language,
      if (encoding != null) 'encoding': encoding,
    });
  }

  SubtitleFilesCompanion copyWith({
    Value<int>? id,
    Value<int>? mediaId,
    Value<String>? path,
    Value<String?>? format,
    Value<String?>? language,
    Value<String?>? encoding,
  }) {
    return SubtitleFilesCompanion(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      path: path ?? this.path,
      format: format ?? this.format,
      language: language ?? this.language,
      encoding: encoding ?? this.encoding,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (encoding.present) {
      map['encoding'] = Variable<String>(encoding.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtitleFilesCompanion(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('path: $path, ')
          ..write('format: $format, ')
          ..write('language: $language, ')
          ..write('encoding: $encoding')
          ..write(')'))
        .toString();
  }
}

class $SubtitleCuesTable extends SubtitleCues
    with TableInfo<$SubtitleCuesTable, SubtitleCueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubtitleCuesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _subtitleFileIdMeta = const VerificationMeta(
    'subtitleFileId',
  );
  @override
  late final GeneratedColumn<int> subtitleFileId = GeneratedColumn<int>(
    'subtitle_file_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES subtitle_files (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _cueTextMeta = const VerificationMeta(
    'cueText',
  );
  @override
  late final GeneratedColumn<String> cueText = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    subtitleFileId,
    startMs,
    endMs,
    cueText,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subtitle_cues';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubtitleCueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('subtitle_file_id')) {
      context.handle(
        _subtitleFileIdMeta,
        subtitleFileId.isAcceptableOrUnknown(
          data['subtitle_file_id']!,
          _subtitleFileIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subtitleFileIdMeta);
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
    if (data.containsKey('text')) {
      context.handle(
        _cueTextMeta,
        cueText.isAcceptableOrUnknown(data['text']!, _cueTextMeta),
      );
    } else if (isInserting) {
      context.missing(_cueTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubtitleCueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubtitleCueRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      subtitleFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtitle_file_id'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      cueText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
    );
  }

  @override
  $SubtitleCuesTable createAlias(String alias) {
    return $SubtitleCuesTable(attachedDatabase, alias);
  }
}

class SubtitleCueRow extends DataClass implements Insertable<SubtitleCueRow> {
  final int id;
  final int subtitleFileId;
  final int startMs;
  final int endMs;
  final String cueText;
  const SubtitleCueRow({
    required this.id,
    required this.subtitleFileId,
    required this.startMs,
    required this.endMs,
    required this.cueText,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['subtitle_file_id'] = Variable<int>(subtitleFileId);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    map['text'] = Variable<String>(cueText);
    return map;
  }

  SubtitleCuesCompanion toCompanion(bool nullToAbsent) {
    return SubtitleCuesCompanion(
      id: Value(id),
      subtitleFileId: Value(subtitleFileId),
      startMs: Value(startMs),
      endMs: Value(endMs),
      cueText: Value(cueText),
    );
  }

  factory SubtitleCueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubtitleCueRow(
      id: serializer.fromJson<int>(json['id']),
      subtitleFileId: serializer.fromJson<int>(json['subtitleFileId']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      cueText: serializer.fromJson<String>(json['cueText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'subtitleFileId': serializer.toJson<int>(subtitleFileId),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'cueText': serializer.toJson<String>(cueText),
    };
  }

  SubtitleCueRow copyWith({
    int? id,
    int? subtitleFileId,
    int? startMs,
    int? endMs,
    String? cueText,
  }) => SubtitleCueRow(
    id: id ?? this.id,
    subtitleFileId: subtitleFileId ?? this.subtitleFileId,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    cueText: cueText ?? this.cueText,
  );
  SubtitleCueRow copyWithCompanion(SubtitleCuesCompanion data) {
    return SubtitleCueRow(
      id: data.id.present ? data.id.value : this.id,
      subtitleFileId: data.subtitleFileId.present
          ? data.subtitleFileId.value
          : this.subtitleFileId,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      cueText: data.cueText.present ? data.cueText.value : this.cueText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubtitleCueRow(')
          ..write('id: $id, ')
          ..write('subtitleFileId: $subtitleFileId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('cueText: $cueText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, subtitleFileId, startMs, endMs, cueText);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtitleCueRow &&
          other.id == this.id &&
          other.subtitleFileId == this.subtitleFileId &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.cueText == this.cueText);
}

class SubtitleCuesCompanion extends UpdateCompanion<SubtitleCueRow> {
  final Value<int> id;
  final Value<int> subtitleFileId;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<String> cueText;
  const SubtitleCuesCompanion({
    this.id = const Value.absent(),
    this.subtitleFileId = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.cueText = const Value.absent(),
  });
  SubtitleCuesCompanion.insert({
    this.id = const Value.absent(),
    required int subtitleFileId,
    required int startMs,
    required int endMs,
    required String cueText,
  }) : subtitleFileId = Value(subtitleFileId),
       startMs = Value(startMs),
       endMs = Value(endMs),
       cueText = Value(cueText);
  static Insertable<SubtitleCueRow> custom({
    Expression<int>? id,
    Expression<int>? subtitleFileId,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? cueText,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (subtitleFileId != null) 'subtitle_file_id': subtitleFileId,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (cueText != null) 'text': cueText,
    });
  }

  SubtitleCuesCompanion copyWith({
    Value<int>? id,
    Value<int>? subtitleFileId,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<String>? cueText,
  }) {
    return SubtitleCuesCompanion(
      id: id ?? this.id,
      subtitleFileId: subtitleFileId ?? this.subtitleFileId,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      cueText: cueText ?? this.cueText,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (subtitleFileId.present) {
      map['subtitle_file_id'] = Variable<int>(subtitleFileId.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (cueText.present) {
      map['text'] = Variable<String>(cueText.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubtitleCuesCompanion(')
          ..write('id: $id, ')
          ..write('subtitleFileId: $subtitleFileId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('cueText: $cueText')
          ..write(')'))
        .toString();
  }
}

class $SceneMarkersTable extends SceneMarkers
    with TableInfo<$SceneMarkersTable, SceneMarkerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SceneMarkersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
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
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('chapter'),
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaId,
    startMs,
    endMs,
    title,
    source,
    thumbnailPath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scene_markers';
  @override
  VerificationContext validateIntegrity(
    Insertable<SceneMarkerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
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
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SceneMarkerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SceneMarkerRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
    );
  }

  @override
  $SceneMarkersTable createAlias(String alias) {
    return $SceneMarkersTable(attachedDatabase, alias);
  }
}

class SceneMarkerRow extends DataClass implements Insertable<SceneMarkerRow> {
  final int id;
  final int mediaId;
  final int startMs;
  final int? endMs;
  final String? title;

  /// 'chapter' (stored in the file) or 'auto' (detected by ZEB).
  final String source;
  final String? thumbnailPath;
  const SceneMarkerRow({
    required this.id,
    required this.mediaId,
    required this.startMs,
    this.endMs,
    this.title,
    required this.source,
    this.thumbnailPath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_id'] = Variable<int>(mediaId);
    map['start_ms'] = Variable<int>(startMs);
    if (!nullToAbsent || endMs != null) {
      map['end_ms'] = Variable<int>(endMs);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    return map;
  }

  SceneMarkersCompanion toCompanion(bool nullToAbsent) {
    return SceneMarkersCompanion(
      id: Value(id),
      mediaId: Value(mediaId),
      startMs: Value(startMs),
      endMs: endMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endMs),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      source: Value(source),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
    );
  }

  factory SceneMarkerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SceneMarkerRow(
      id: serializer.fromJson<int>(json['id']),
      mediaId: serializer.fromJson<int>(json['mediaId']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int?>(json['endMs']),
      title: serializer.fromJson<String?>(json['title']),
      source: serializer.fromJson<String>(json['source']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaId': serializer.toJson<int>(mediaId),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int?>(endMs),
      'title': serializer.toJson<String?>(title),
      'source': serializer.toJson<String>(source),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
    };
  }

  SceneMarkerRow copyWith({
    int? id,
    int? mediaId,
    int? startMs,
    Value<int?> endMs = const Value.absent(),
    Value<String?> title = const Value.absent(),
    String? source,
    Value<String?> thumbnailPath = const Value.absent(),
  }) => SceneMarkerRow(
    id: id ?? this.id,
    mediaId: mediaId ?? this.mediaId,
    startMs: startMs ?? this.startMs,
    endMs: endMs.present ? endMs.value : this.endMs,
    title: title.present ? title.value : this.title,
    source: source ?? this.source,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
  );
  SceneMarkerRow copyWithCompanion(SceneMarkersCompanion data) {
    return SceneMarkerRow(
      id: data.id.present ? data.id.value : this.id,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      title: data.title.present ? data.title.value : this.title,
      source: data.source.present ? data.source.value : this.source,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SceneMarkerRow(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('title: $title, ')
          ..write('source: $source, ')
          ..write('thumbnailPath: $thumbnailPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mediaId, startMs, endMs, title, source, thumbnailPath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SceneMarkerRow &&
          other.id == this.id &&
          other.mediaId == this.mediaId &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.title == this.title &&
          other.source == this.source &&
          other.thumbnailPath == this.thumbnailPath);
}

class SceneMarkersCompanion extends UpdateCompanion<SceneMarkerRow> {
  final Value<int> id;
  final Value<int> mediaId;
  final Value<int> startMs;
  final Value<int?> endMs;
  final Value<String?> title;
  final Value<String> source;
  final Value<String?> thumbnailPath;
  const SceneMarkersCompanion({
    this.id = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.title = const Value.absent(),
    this.source = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
  });
  SceneMarkersCompanion.insert({
    this.id = const Value.absent(),
    required int mediaId,
    required int startMs,
    this.endMs = const Value.absent(),
    this.title = const Value.absent(),
    this.source = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
  }) : mediaId = Value(mediaId),
       startMs = Value(startMs);
  static Insertable<SceneMarkerRow> custom({
    Expression<int>? id,
    Expression<int>? mediaId,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? title,
    Expression<String>? source,
    Expression<String>? thumbnailPath,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaId != null) 'media_id': mediaId,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (title != null) 'title': title,
      if (source != null) 'source': source,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
    });
  }

  SceneMarkersCompanion copyWith({
    Value<int>? id,
    Value<int>? mediaId,
    Value<int>? startMs,
    Value<int?>? endMs,
    Value<String?>? title,
    Value<String>? source,
    Value<String?>? thumbnailPath,
  }) {
    return SceneMarkersCompanion(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      title: title ?? this.title,
      source: source ?? this.source,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SceneMarkersCompanion(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('title: $title, ')
          ..write('source: $source, ')
          ..write('thumbnailPath: $thumbnailPath')
          ..write(')'))
        .toString();
  }
}

class $ThumbnailsTable extends Thumbnails
    with TableInfo<$ThumbnailsTable, ThumbnailRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThumbnailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generatedAtMeta = const VerificationMeta(
    'generatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> generatedAt = GeneratedColumn<DateTime>(
    'generated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [mediaId, kind, path, generatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thumbnails';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThumbnailRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('generated_at')) {
      context.handle(
        _generatedAtMeta,
        generatedAt.isAcceptableOrUnknown(
          data['generated_at']!,
          _generatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaId, kind};
  @override
  ThumbnailRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThumbnailRow(
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      generatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}generated_at'],
      )!,
    );
  }

  @override
  $ThumbnailsTable createAlias(String alias) {
    return $ThumbnailsTable(attachedDatabase, alias);
  }
}

class ThumbnailRow extends DataClass implements Insertable<ThumbnailRow> {
  final int mediaId;

  /// 'poster' or 'seek'.
  final String kind;

  /// File on disk. Images are never stored as blobs in the database.
  final String path;
  final DateTime generatedAt;
  const ThumbnailRow({
    required this.mediaId,
    required this.kind,
    required this.path,
    required this.generatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_id'] = Variable<int>(mediaId);
    map['kind'] = Variable<String>(kind);
    map['path'] = Variable<String>(path);
    map['generated_at'] = Variable<DateTime>(generatedAt);
    return map;
  }

  ThumbnailsCompanion toCompanion(bool nullToAbsent) {
    return ThumbnailsCompanion(
      mediaId: Value(mediaId),
      kind: Value(kind),
      path: Value(path),
      generatedAt: Value(generatedAt),
    );
  }

  factory ThumbnailRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThumbnailRow(
      mediaId: serializer.fromJson<int>(json['mediaId']),
      kind: serializer.fromJson<String>(json['kind']),
      path: serializer.fromJson<String>(json['path']),
      generatedAt: serializer.fromJson<DateTime>(json['generatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaId': serializer.toJson<int>(mediaId),
      'kind': serializer.toJson<String>(kind),
      'path': serializer.toJson<String>(path),
      'generatedAt': serializer.toJson<DateTime>(generatedAt),
    };
  }

  ThumbnailRow copyWith({
    int? mediaId,
    String? kind,
    String? path,
    DateTime? generatedAt,
  }) => ThumbnailRow(
    mediaId: mediaId ?? this.mediaId,
    kind: kind ?? this.kind,
    path: path ?? this.path,
    generatedAt: generatedAt ?? this.generatedAt,
  );
  ThumbnailRow copyWithCompanion(ThumbnailsCompanion data) {
    return ThumbnailRow(
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      kind: data.kind.present ? data.kind.value : this.kind,
      path: data.path.present ? data.path.value : this.path,
      generatedAt: data.generatedAt.present
          ? data.generatedAt.value
          : this.generatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThumbnailRow(')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('generatedAt: $generatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(mediaId, kind, path, generatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThumbnailRow &&
          other.mediaId == this.mediaId &&
          other.kind == this.kind &&
          other.path == this.path &&
          other.generatedAt == this.generatedAt);
}

class ThumbnailsCompanion extends UpdateCompanion<ThumbnailRow> {
  final Value<int> mediaId;
  final Value<String> kind;
  final Value<String> path;
  final Value<DateTime> generatedAt;
  final Value<int> rowid;
  const ThumbnailsCompanion({
    this.mediaId = const Value.absent(),
    this.kind = const Value.absent(),
    this.path = const Value.absent(),
    this.generatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThumbnailsCompanion.insert({
    required int mediaId,
    required String kind,
    required String path,
    this.generatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : mediaId = Value(mediaId),
       kind = Value(kind),
       path = Value(path);
  static Insertable<ThumbnailRow> custom({
    Expression<int>? mediaId,
    Expression<String>? kind,
    Expression<String>? path,
    Expression<DateTime>? generatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaId != null) 'media_id': mediaId,
      if (kind != null) 'kind': kind,
      if (path != null) 'path': path,
      if (generatedAt != null) 'generated_at': generatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThumbnailsCompanion copyWith({
    Value<int>? mediaId,
    Value<String>? kind,
    Value<String>? path,
    Value<DateTime>? generatedAt,
    Value<int>? rowid,
  }) {
    return ThumbnailsCompanion(
      mediaId: mediaId ?? this.mediaId,
      kind: kind ?? this.kind,
      path: path ?? this.path,
      generatedAt: generatedAt ?? this.generatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (generatedAt.present) {
      map['generated_at'] = Variable<DateTime>(generatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThumbnailsCompanion(')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ArtistsTable extends Artists with TableInfo<$ArtistsTable, ArtistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArtistsTable(this.attachedDatabase, [this._alias]);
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
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'artists';
  @override
  VerificationContext validateIntegrity(
    Insertable<ArtistRow> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArtistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArtistRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $ArtistsTable createAlias(String alias) {
    return $ArtistsTable(attachedDatabase, alias);
  }
}

class ArtistRow extends DataClass implements Insertable<ArtistRow> {
  final int id;
  final String name;
  const ArtistRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  ArtistsCompanion toCompanion(bool nullToAbsent) {
    return ArtistsCompanion(id: Value(id), name: Value(name));
  }

  factory ArtistRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArtistRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  ArtistRow copyWith({int? id, String? name}) =>
      ArtistRow(id: id ?? this.id, name: name ?? this.name);
  ArtistRow copyWithCompanion(ArtistsCompanion data) {
    return ArtistRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArtistRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArtistRow && other.id == this.id && other.name == this.name);
}

class ArtistsCompanion extends UpdateCompanion<ArtistRow> {
  final Value<int> id;
  final Value<String> name;
  const ArtistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  ArtistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
  }) : name = Value(name);
  static Insertable<ArtistRow> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  ArtistsCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return ArtistsCompanion(id: id ?? this.id, name: name ?? this.name);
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
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArtistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $GenresTable extends Genres with TableInfo<$GenresTable, GenreRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenresTable(this.attachedDatabase, [this._alias]);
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
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'genres';
  @override
  VerificationContext validateIntegrity(
    Insertable<GenreRow> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GenreRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenreRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $GenresTable createAlias(String alias) {
    return $GenresTable(attachedDatabase, alias);
  }
}

class GenreRow extends DataClass implements Insertable<GenreRow> {
  final int id;
  final String name;
  const GenreRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  GenresCompanion toCompanion(bool nullToAbsent) {
    return GenresCompanion(id: Value(id), name: Value(name));
  }

  factory GenreRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenreRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  GenreRow copyWith({int? id, String? name}) =>
      GenreRow(id: id ?? this.id, name: name ?? this.name);
  GenreRow copyWithCompanion(GenresCompanion data) {
    return GenreRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenreRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GenreRow && other.id == this.id && other.name == this.name);
}

class GenresCompanion extends UpdateCompanion<GenreRow> {
  final Value<int> id;
  final Value<String> name;
  const GenresCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  GenresCompanion.insert({this.id = const Value.absent(), required String name})
    : name = Value(name);
  static Insertable<GenreRow> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  GenresCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return GenresCompanion(id: id ?? this.id, name: name ?? this.name);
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
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenresCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $AlbumsTable extends Albums with TableInfo<$AlbumsTable, AlbumRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlbumsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistIdMeta = const VerificationMeta(
    'artistId',
  );
  @override
  late final GeneratedColumn<int> artistId = GeneratedColumn<int>(
    'artist_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES artists (id)',
    ),
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artworkPathMeta = const VerificationMeta(
    'artworkPath',
  );
  @override
  late final GeneratedColumn<String> artworkPath = GeneratedColumn<String>(
    'artwork_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    artistId,
    year,
    artworkPath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'albums';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlbumRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist_id')) {
      context.handle(
        _artistIdMeta,
        artistId.isAcceptableOrUnknown(data['artist_id']!, _artistIdMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('artwork_path')) {
      context.handle(
        _artworkPathMeta,
        artworkPath.isAcceptableOrUnknown(
          data['artwork_path']!,
          _artworkPathMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AlbumRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlbumRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}artist_id'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      artworkPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_path'],
      ),
    );
  }

  @override
  $AlbumsTable createAlias(String alias) {
    return $AlbumsTable(attachedDatabase, alias);
  }
}

class AlbumRow extends DataClass implements Insertable<AlbumRow> {
  final int id;
  final String title;
  final int? artistId;
  final int? year;
  final String? artworkPath;
  const AlbumRow({
    required this.id,
    required this.title,
    this.artistId,
    this.year,
    this.artworkPath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || artistId != null) {
      map['artist_id'] = Variable<int>(artistId);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || artworkPath != null) {
      map['artwork_path'] = Variable<String>(artworkPath);
    }
    return map;
  }

  AlbumsCompanion toCompanion(bool nullToAbsent) {
    return AlbumsCompanion(
      id: Value(id),
      title: Value(title),
      artistId: artistId == null && nullToAbsent
          ? const Value.absent()
          : Value(artistId),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      artworkPath: artworkPath == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkPath),
    );
  }

  factory AlbumRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlbumRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      artistId: serializer.fromJson<int?>(json['artistId']),
      year: serializer.fromJson<int?>(json['year']),
      artworkPath: serializer.fromJson<String?>(json['artworkPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'artistId': serializer.toJson<int?>(artistId),
      'year': serializer.toJson<int?>(year),
      'artworkPath': serializer.toJson<String?>(artworkPath),
    };
  }

  AlbumRow copyWith({
    int? id,
    String? title,
    Value<int?> artistId = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> artworkPath = const Value.absent(),
  }) => AlbumRow(
    id: id ?? this.id,
    title: title ?? this.title,
    artistId: artistId.present ? artistId.value : this.artistId,
    year: year.present ? year.value : this.year,
    artworkPath: artworkPath.present ? artworkPath.value : this.artworkPath,
  );
  AlbumRow copyWithCompanion(AlbumsCompanion data) {
    return AlbumRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      artistId: data.artistId.present ? data.artistId.value : this.artistId,
      year: data.year.present ? data.year.value : this.year,
      artworkPath: data.artworkPath.present
          ? data.artworkPath.value
          : this.artworkPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlbumRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artistId: $artistId, ')
          ..write('year: $year, ')
          ..write('artworkPath: $artworkPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, artistId, year, artworkPath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlbumRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.artistId == this.artistId &&
          other.year == this.year &&
          other.artworkPath == this.artworkPath);
}

class AlbumsCompanion extends UpdateCompanion<AlbumRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<int?> artistId;
  final Value<int?> year;
  final Value<String?> artworkPath;
  const AlbumsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.artistId = const Value.absent(),
    this.year = const Value.absent(),
    this.artworkPath = const Value.absent(),
  });
  AlbumsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.artistId = const Value.absent(),
    this.year = const Value.absent(),
    this.artworkPath = const Value.absent(),
  }) : title = Value(title);
  static Insertable<AlbumRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<int>? artistId,
    Expression<int>? year,
    Expression<String>? artworkPath,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (artistId != null) 'artist_id': artistId,
      if (year != null) 'year': year,
      if (artworkPath != null) 'artwork_path': artworkPath,
    });
  }

  AlbumsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<int?>? artistId,
    Value<int?>? year,
    Value<String?>? artworkPath,
  }) {
    return AlbumsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      artistId: artistId ?? this.artistId,
      year: year ?? this.year,
      artworkPath: artworkPath ?? this.artworkPath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artistId.present) {
      map['artist_id'] = Variable<int>(artistId.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (artworkPath.present) {
      map['artwork_path'] = Variable<String>(artworkPath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlbumsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artistId: $artistId, ')
          ..write('year: $year, ')
          ..write('artworkPath: $artworkPath')
          ..write(')'))
        .toString();
  }
}

class $SongsTable extends Songs with TableInfo<$SongsTable, SongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<int> albumId = GeneratedColumn<int>(
    'album_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES albums (id)',
    ),
  );
  static const VerificationMeta _artistIdMeta = const VerificationMeta(
    'artistId',
  );
  @override
  late final GeneratedColumn<int> artistId = GeneratedColumn<int>(
    'artist_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES artists (id)',
    ),
  );
  static const VerificationMeta _genreIdMeta = const VerificationMeta(
    'genreId',
  );
  @override
  late final GeneratedColumn<int> genreId = GeneratedColumn<int>(
    'genre_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES genres (id)',
    ),
  );
  static const VerificationMeta _trackNoMeta = const VerificationMeta(
    'trackNo',
  );
  @override
  late final GeneratedColumn<int> trackNo = GeneratedColumn<int>(
    'track_no',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discNoMeta = const VerificationMeta('discNo');
  @override
  late final GeneratedColumn<int> discNo = GeneratedColumn<int>(
    'disc_no',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artworkPathMeta = const VerificationMeta(
    'artworkPath',
  );
  @override
  late final GeneratedColumn<String> artworkPath = GeneratedColumn<String>(
    'artwork_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lyricsPathMeta = const VerificationMeta(
    'lyricsPath',
  );
  @override
  late final GeneratedColumn<String> lyricsPath = GeneratedColumn<String>(
    'lyrics_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaId,
    title,
    albumId,
    artistId,
    genreId,
    trackNo,
    discNo,
    year,
    artworkPath,
    lyricsPath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    }
    if (data.containsKey('artist_id')) {
      context.handle(
        _artistIdMeta,
        artistId.isAcceptableOrUnknown(data['artist_id']!, _artistIdMeta),
      );
    }
    if (data.containsKey('genre_id')) {
      context.handle(
        _genreIdMeta,
        genreId.isAcceptableOrUnknown(data['genre_id']!, _genreIdMeta),
      );
    }
    if (data.containsKey('track_no')) {
      context.handle(
        _trackNoMeta,
        trackNo.isAcceptableOrUnknown(data['track_no']!, _trackNoMeta),
      );
    }
    if (data.containsKey('disc_no')) {
      context.handle(
        _discNoMeta,
        discNo.isAcceptableOrUnknown(data['disc_no']!, _discNoMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('artwork_path')) {
      context.handle(
        _artworkPathMeta,
        artworkPath.isAcceptableOrUnknown(
          data['artwork_path']!,
          _artworkPathMeta,
        ),
      );
    }
    if (data.containsKey('lyrics_path')) {
      context.handle(
        _lyricsPathMeta,
        lyricsPath.isAcceptableOrUnknown(data['lyrics_path']!, _lyricsPathMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaId};
  @override
  SongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongRow(
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}album_id'],
      ),
      artistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}artist_id'],
      ),
      genreId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}genre_id'],
      ),
      trackNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_no'],
      ),
      discNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}disc_no'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      artworkPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_path'],
      ),
      lyricsPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lyrics_path'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }
}

class SongRow extends DataClass implements Insertable<SongRow> {
  final int mediaId;
  final String? title;
  final int? albumId;
  final int? artistId;
  final int? genreId;
  final int? trackNo;
  final int? discNo;
  final int? year;
  final String? artworkPath;
  final String? lyricsPath;
  const SongRow({
    required this.mediaId,
    this.title,
    this.albumId,
    this.artistId,
    this.genreId,
    this.trackNo,
    this.discNo,
    this.year,
    this.artworkPath,
    this.lyricsPath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_id'] = Variable<int>(mediaId);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || albumId != null) {
      map['album_id'] = Variable<int>(albumId);
    }
    if (!nullToAbsent || artistId != null) {
      map['artist_id'] = Variable<int>(artistId);
    }
    if (!nullToAbsent || genreId != null) {
      map['genre_id'] = Variable<int>(genreId);
    }
    if (!nullToAbsent || trackNo != null) {
      map['track_no'] = Variable<int>(trackNo);
    }
    if (!nullToAbsent || discNo != null) {
      map['disc_no'] = Variable<int>(discNo);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || artworkPath != null) {
      map['artwork_path'] = Variable<String>(artworkPath);
    }
    if (!nullToAbsent || lyricsPath != null) {
      map['lyrics_path'] = Variable<String>(lyricsPath);
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      mediaId: Value(mediaId),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      albumId: albumId == null && nullToAbsent
          ? const Value.absent()
          : Value(albumId),
      artistId: artistId == null && nullToAbsent
          ? const Value.absent()
          : Value(artistId),
      genreId: genreId == null && nullToAbsent
          ? const Value.absent()
          : Value(genreId),
      trackNo: trackNo == null && nullToAbsent
          ? const Value.absent()
          : Value(trackNo),
      discNo: discNo == null && nullToAbsent
          ? const Value.absent()
          : Value(discNo),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      artworkPath: artworkPath == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkPath),
      lyricsPath: lyricsPath == null && nullToAbsent
          ? const Value.absent()
          : Value(lyricsPath),
    );
  }

  factory SongRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongRow(
      mediaId: serializer.fromJson<int>(json['mediaId']),
      title: serializer.fromJson<String?>(json['title']),
      albumId: serializer.fromJson<int?>(json['albumId']),
      artistId: serializer.fromJson<int?>(json['artistId']),
      genreId: serializer.fromJson<int?>(json['genreId']),
      trackNo: serializer.fromJson<int?>(json['trackNo']),
      discNo: serializer.fromJson<int?>(json['discNo']),
      year: serializer.fromJson<int?>(json['year']),
      artworkPath: serializer.fromJson<String?>(json['artworkPath']),
      lyricsPath: serializer.fromJson<String?>(json['lyricsPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaId': serializer.toJson<int>(mediaId),
      'title': serializer.toJson<String?>(title),
      'albumId': serializer.toJson<int?>(albumId),
      'artistId': serializer.toJson<int?>(artistId),
      'genreId': serializer.toJson<int?>(genreId),
      'trackNo': serializer.toJson<int?>(trackNo),
      'discNo': serializer.toJson<int?>(discNo),
      'year': serializer.toJson<int?>(year),
      'artworkPath': serializer.toJson<String?>(artworkPath),
      'lyricsPath': serializer.toJson<String?>(lyricsPath),
    };
  }

  SongRow copyWith({
    int? mediaId,
    Value<String?> title = const Value.absent(),
    Value<int?> albumId = const Value.absent(),
    Value<int?> artistId = const Value.absent(),
    Value<int?> genreId = const Value.absent(),
    Value<int?> trackNo = const Value.absent(),
    Value<int?> discNo = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> artworkPath = const Value.absent(),
    Value<String?> lyricsPath = const Value.absent(),
  }) => SongRow(
    mediaId: mediaId ?? this.mediaId,
    title: title.present ? title.value : this.title,
    albumId: albumId.present ? albumId.value : this.albumId,
    artistId: artistId.present ? artistId.value : this.artistId,
    genreId: genreId.present ? genreId.value : this.genreId,
    trackNo: trackNo.present ? trackNo.value : this.trackNo,
    discNo: discNo.present ? discNo.value : this.discNo,
    year: year.present ? year.value : this.year,
    artworkPath: artworkPath.present ? artworkPath.value : this.artworkPath,
    lyricsPath: lyricsPath.present ? lyricsPath.value : this.lyricsPath,
  );
  SongRow copyWithCompanion(SongsCompanion data) {
    return SongRow(
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      title: data.title.present ? data.title.value : this.title,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      artistId: data.artistId.present ? data.artistId.value : this.artistId,
      genreId: data.genreId.present ? data.genreId.value : this.genreId,
      trackNo: data.trackNo.present ? data.trackNo.value : this.trackNo,
      discNo: data.discNo.present ? data.discNo.value : this.discNo,
      year: data.year.present ? data.year.value : this.year,
      artworkPath: data.artworkPath.present
          ? data.artworkPath.value
          : this.artworkPath,
      lyricsPath: data.lyricsPath.present
          ? data.lyricsPath.value
          : this.lyricsPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('albumId: $albumId, ')
          ..write('artistId: $artistId, ')
          ..write('genreId: $genreId, ')
          ..write('trackNo: $trackNo, ')
          ..write('discNo: $discNo, ')
          ..write('year: $year, ')
          ..write('artworkPath: $artworkPath, ')
          ..write('lyricsPath: $lyricsPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaId,
    title,
    albumId,
    artistId,
    genreId,
    trackNo,
    discNo,
    year,
    artworkPath,
    lyricsPath,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongRow &&
          other.mediaId == this.mediaId &&
          other.title == this.title &&
          other.albumId == this.albumId &&
          other.artistId == this.artistId &&
          other.genreId == this.genreId &&
          other.trackNo == this.trackNo &&
          other.discNo == this.discNo &&
          other.year == this.year &&
          other.artworkPath == this.artworkPath &&
          other.lyricsPath == this.lyricsPath);
}

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<int> mediaId;
  final Value<String?> title;
  final Value<int?> albumId;
  final Value<int?> artistId;
  final Value<int?> genreId;
  final Value<int?> trackNo;
  final Value<int?> discNo;
  final Value<int?> year;
  final Value<String?> artworkPath;
  final Value<String?> lyricsPath;
  const SongsCompanion({
    this.mediaId = const Value.absent(),
    this.title = const Value.absent(),
    this.albumId = const Value.absent(),
    this.artistId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.trackNo = const Value.absent(),
    this.discNo = const Value.absent(),
    this.year = const Value.absent(),
    this.artworkPath = const Value.absent(),
    this.lyricsPath = const Value.absent(),
  });
  SongsCompanion.insert({
    this.mediaId = const Value.absent(),
    this.title = const Value.absent(),
    this.albumId = const Value.absent(),
    this.artistId = const Value.absent(),
    this.genreId = const Value.absent(),
    this.trackNo = const Value.absent(),
    this.discNo = const Value.absent(),
    this.year = const Value.absent(),
    this.artworkPath = const Value.absent(),
    this.lyricsPath = const Value.absent(),
  });
  static Insertable<SongRow> custom({
    Expression<int>? mediaId,
    Expression<String>? title,
    Expression<int>? albumId,
    Expression<int>? artistId,
    Expression<int>? genreId,
    Expression<int>? trackNo,
    Expression<int>? discNo,
    Expression<int>? year,
    Expression<String>? artworkPath,
    Expression<String>? lyricsPath,
  }) {
    return RawValuesInsertable({
      if (mediaId != null) 'media_id': mediaId,
      if (title != null) 'title': title,
      if (albumId != null) 'album_id': albumId,
      if (artistId != null) 'artist_id': artistId,
      if (genreId != null) 'genre_id': genreId,
      if (trackNo != null) 'track_no': trackNo,
      if (discNo != null) 'disc_no': discNo,
      if (year != null) 'year': year,
      if (artworkPath != null) 'artwork_path': artworkPath,
      if (lyricsPath != null) 'lyrics_path': lyricsPath,
    });
  }

  SongsCompanion copyWith({
    Value<int>? mediaId,
    Value<String?>? title,
    Value<int?>? albumId,
    Value<int?>? artistId,
    Value<int?>? genreId,
    Value<int?>? trackNo,
    Value<int?>? discNo,
    Value<int?>? year,
    Value<String?>? artworkPath,
    Value<String?>? lyricsPath,
  }) {
    return SongsCompanion(
      mediaId: mediaId ?? this.mediaId,
      title: title ?? this.title,
      albumId: albumId ?? this.albumId,
      artistId: artistId ?? this.artistId,
      genreId: genreId ?? this.genreId,
      trackNo: trackNo ?? this.trackNo,
      discNo: discNo ?? this.discNo,
      year: year ?? this.year,
      artworkPath: artworkPath ?? this.artworkPath,
      lyricsPath: lyricsPath ?? this.lyricsPath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<int>(albumId.value);
    }
    if (artistId.present) {
      map['artist_id'] = Variable<int>(artistId.value);
    }
    if (genreId.present) {
      map['genre_id'] = Variable<int>(genreId.value);
    }
    if (trackNo.present) {
      map['track_no'] = Variable<int>(trackNo.value);
    }
    if (discNo.present) {
      map['disc_no'] = Variable<int>(discNo.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (artworkPath.present) {
      map['artwork_path'] = Variable<String>(artworkPath.value);
    }
    if (lyricsPath.present) {
      map['lyrics_path'] = Variable<String>(lyricsPath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('albumId: $albumId, ')
          ..write('artistId: $artistId, ')
          ..write('genreId: $genreId, ')
          ..write('trackNo: $trackNo, ')
          ..write('discNo: $discNo, ')
          ..write('year: $year, ')
          ..write('artworkPath: $artworkPath, ')
          ..write('lyricsPath: $lyricsPath')
          ..write(')'))
        .toString();
  }
}

class $LibraryMetaTable extends LibraryMeta
    with TableInfo<$LibraryMetaTable, LibraryMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryMetaTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'library_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryMetaRow> instance, {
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
  LibraryMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryMetaRow(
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
  $LibraryMetaTable createAlias(String alias) {
    return $LibraryMetaTable(attachedDatabase, alias);
  }
}

class LibraryMetaRow extends DataClass implements Insertable<LibraryMetaRow> {
  final String key;
  final String value;
  const LibraryMetaRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  LibraryMetaCompanion toCompanion(bool nullToAbsent) {
    return LibraryMetaCompanion(key: Value(key), value: Value(value));
  }

  factory LibraryMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryMetaRow(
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

  LibraryMetaRow copyWith({String? key, String? value}) =>
      LibraryMetaRow(key: key ?? this.key, value: value ?? this.value);
  LibraryMetaRow copyWithCompanion(LibraryMetaCompanion data) {
    return LibraryMetaRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryMetaRow(')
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
      (other is LibraryMetaRow &&
          other.key == this.key &&
          other.value == this.value);
}

class LibraryMetaCompanion extends UpdateCompanion<LibraryMetaRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const LibraryMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LibraryMetaRow> custom({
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

  LibraryMetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return LibraryMetaCompanion(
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
    return (StringBuffer('LibraryMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MusicTrackMetaTable extends MusicTrackMeta
    with TableInfo<$MusicTrackMetaTable, MusicTrackMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicTrackMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<int> mediaId = GeneratedColumn<int>(
    'media_id',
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
  static const VerificationMeta _albumArtistMeta = const VerificationMeta(
    'albumArtist',
  );
  @override
  late final GeneratedColumn<String> albumArtist = GeneratedColumn<String>(
    'album_artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _composerMeta = const VerificationMeta(
    'composer',
  );
  @override
  late final GeneratedColumn<String> composer = GeneratedColumn<String>(
    'composer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _codecMeta = const VerificationMeta('codec');
  @override
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sampleRateHzMeta = const VerificationMeta(
    'sampleRateHz',
  );
  @override
  late final GeneratedColumn<int> sampleRateHz = GeneratedColumn<int>(
    'sample_rate_hz',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bitDepthMeta = const VerificationMeta(
    'bitDepth',
  );
  @override
  late final GeneratedColumn<int> bitDepth = GeneratedColumn<int>(
    'bit_depth',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _channelsMeta = const VerificationMeta(
    'channels',
  );
  @override
  late final GeneratedColumn<int> channels = GeneratedColumn<int>(
    'channels',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _isLosslessMeta = const VerificationMeta(
    'isLossless',
  );
  @override
  late final GeneratedColumn<bool> isLossless = GeneratedColumn<bool>(
    'is_lossless',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_lossless" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isPlayableMeta = const VerificationMeta(
    'isPlayable',
  );
  @override
  late final GeneratedColumn<bool> isPlayable = GeneratedColumn<bool>(
    'is_playable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_playable" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _playabilityReasonMeta = const VerificationMeta(
    'playabilityReason',
  );
  @override
  late final GeneratedColumn<String> playabilityReason =
      GeneratedColumn<String>(
        'playability_reason',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _fingerprintLiteMeta = const VerificationMeta(
    'fingerprintLite',
  );
  @override
  late final GeneratedColumn<String> fingerprintLite = GeneratedColumn<String>(
    'fingerprint_lite',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _hasEmbeddedArtMeta = const VerificationMeta(
    'hasEmbeddedArt',
  );
  @override
  late final GeneratedColumn<bool> hasEmbeddedArt = GeneratedColumn<bool>(
    'has_embedded_art',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_embedded_art" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasLyricsMeta = const VerificationMeta(
    'hasLyrics',
  );
  @override
  late final GeneratedColumn<bool> hasLyrics = GeneratedColumn<bool>(
    'has_lyrics',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_lyrics" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isInVaultMeta = const VerificationMeta(
    'isInVault',
  );
  @override
  late final GeneratedColumn<bool> isInVault = GeneratedColumn<bool>(
    'is_in_vault',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_in_vault" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _mojibakeHintMeta = const VerificationMeta(
    'mojibakeHint',
  );
  @override
  late final GeneratedColumn<String> mojibakeHint = GeneratedColumn<String>(
    'mojibake_hint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    mediaId,
    mediaKey,
    albumArtist,
    composer,
    comment,
    codec,
    sampleRateHz,
    bitDepth,
    channels,
    isLossless,
    isPlayable,
    playabilityReason,
    fingerprintLite,
    hasEmbeddedArt,
    hasLyrics,
    isHidden,
    isInVault,
    mojibakeHint,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_track_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicTrackMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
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
    if (data.containsKey('album_artist')) {
      context.handle(
        _albumArtistMeta,
        albumArtist.isAcceptableOrUnknown(
          data['album_artist']!,
          _albumArtistMeta,
        ),
      );
    }
    if (data.containsKey('composer')) {
      context.handle(
        _composerMeta,
        composer.isAcceptableOrUnknown(data['composer']!, _composerMeta),
      );
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('codec')) {
      context.handle(
        _codecMeta,
        codec.isAcceptableOrUnknown(data['codec']!, _codecMeta),
      );
    }
    if (data.containsKey('sample_rate_hz')) {
      context.handle(
        _sampleRateHzMeta,
        sampleRateHz.isAcceptableOrUnknown(
          data['sample_rate_hz']!,
          _sampleRateHzMeta,
        ),
      );
    }
    if (data.containsKey('bit_depth')) {
      context.handle(
        _bitDepthMeta,
        bitDepth.isAcceptableOrUnknown(data['bit_depth']!, _bitDepthMeta),
      );
    }
    if (data.containsKey('channels')) {
      context.handle(
        _channelsMeta,
        channels.isAcceptableOrUnknown(data['channels']!, _channelsMeta),
      );
    }
    if (data.containsKey('is_lossless')) {
      context.handle(
        _isLosslessMeta,
        isLossless.isAcceptableOrUnknown(data['is_lossless']!, _isLosslessMeta),
      );
    }
    if (data.containsKey('is_playable')) {
      context.handle(
        _isPlayableMeta,
        isPlayable.isAcceptableOrUnknown(data['is_playable']!, _isPlayableMeta),
      );
    }
    if (data.containsKey('playability_reason')) {
      context.handle(
        _playabilityReasonMeta,
        playabilityReason.isAcceptableOrUnknown(
          data['playability_reason']!,
          _playabilityReasonMeta,
        ),
      );
    }
    if (data.containsKey('fingerprint_lite')) {
      context.handle(
        _fingerprintLiteMeta,
        fingerprintLite.isAcceptableOrUnknown(
          data['fingerprint_lite']!,
          _fingerprintLiteMeta,
        ),
      );
    }
    if (data.containsKey('has_embedded_art')) {
      context.handle(
        _hasEmbeddedArtMeta,
        hasEmbeddedArt.isAcceptableOrUnknown(
          data['has_embedded_art']!,
          _hasEmbeddedArtMeta,
        ),
      );
    }
    if (data.containsKey('has_lyrics')) {
      context.handle(
        _hasLyricsMeta,
        hasLyrics.isAcceptableOrUnknown(data['has_lyrics']!, _hasLyricsMeta),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    }
    if (data.containsKey('is_in_vault')) {
      context.handle(
        _isInVaultMeta,
        isInVault.isAcceptableOrUnknown(data['is_in_vault']!, _isInVaultMeta),
      );
    }
    if (data.containsKey('mojibake_hint')) {
      context.handle(
        _mojibakeHintMeta,
        mojibakeHint.isAcceptableOrUnknown(
          data['mojibake_hint']!,
          _mojibakeHintMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaId};
  @override
  MusicTrackMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicTrackMetaData(
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_id'],
      )!,
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      albumArtist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_artist'],
      )!,
      composer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}composer'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      )!,
      codec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codec'],
      )!,
      sampleRateHz: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sample_rate_hz'],
      )!,
      bitDepth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bit_depth'],
      )!,
      channels: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}channels'],
      )!,
      isLossless: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_lossless'],
      )!,
      isPlayable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_playable'],
      )!,
      playabilityReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playability_reason'],
      )!,
      fingerprintLite: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint_lite'],
      )!,
      hasEmbeddedArt: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_embedded_art'],
      )!,
      hasLyrics: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_lyrics'],
      )!,
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
      isInVault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_in_vault'],
      )!,
      mojibakeHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mojibake_hint'],
      )!,
    );
  }

  @override
  $MusicTrackMetaTable createAlias(String alias) {
    return $MusicTrackMetaTable(attachedDatabase, alias);
  }
}

class MusicTrackMetaData extends DataClass
    implements Insertable<MusicTrackMetaData> {
  final int mediaId;
  final String mediaKey;
  final String albumArtist;
  final String composer;
  final String comment;
  final String codec;
  final int sampleRateHz;
  final int bitDepth;
  final int channels;
  final bool isLossless;
  final bool isPlayable;
  final String playabilityReason;
  final String fingerprintLite;
  final bool hasEmbeddedArt;
  final bool hasLyrics;
  final bool isHidden;
  final bool isInVault;
  final String mojibakeHint;
  const MusicTrackMetaData({
    required this.mediaId,
    required this.mediaKey,
    required this.albumArtist,
    required this.composer,
    required this.comment,
    required this.codec,
    required this.sampleRateHz,
    required this.bitDepth,
    required this.channels,
    required this.isLossless,
    required this.isPlayable,
    required this.playabilityReason,
    required this.fingerprintLite,
    required this.hasEmbeddedArt,
    required this.hasLyrics,
    required this.isHidden,
    required this.isInVault,
    required this.mojibakeHint,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_id'] = Variable<int>(mediaId);
    map['media_key'] = Variable<String>(mediaKey);
    map['album_artist'] = Variable<String>(albumArtist);
    map['composer'] = Variable<String>(composer);
    map['comment'] = Variable<String>(comment);
    map['codec'] = Variable<String>(codec);
    map['sample_rate_hz'] = Variable<int>(sampleRateHz);
    map['bit_depth'] = Variable<int>(bitDepth);
    map['channels'] = Variable<int>(channels);
    map['is_lossless'] = Variable<bool>(isLossless);
    map['is_playable'] = Variable<bool>(isPlayable);
    map['playability_reason'] = Variable<String>(playabilityReason);
    map['fingerprint_lite'] = Variable<String>(fingerprintLite);
    map['has_embedded_art'] = Variable<bool>(hasEmbeddedArt);
    map['has_lyrics'] = Variable<bool>(hasLyrics);
    map['is_hidden'] = Variable<bool>(isHidden);
    map['is_in_vault'] = Variable<bool>(isInVault);
    map['mojibake_hint'] = Variable<String>(mojibakeHint);
    return map;
  }

  MusicTrackMetaCompanion toCompanion(bool nullToAbsent) {
    return MusicTrackMetaCompanion(
      mediaId: Value(mediaId),
      mediaKey: Value(mediaKey),
      albumArtist: Value(albumArtist),
      composer: Value(composer),
      comment: Value(comment),
      codec: Value(codec),
      sampleRateHz: Value(sampleRateHz),
      bitDepth: Value(bitDepth),
      channels: Value(channels),
      isLossless: Value(isLossless),
      isPlayable: Value(isPlayable),
      playabilityReason: Value(playabilityReason),
      fingerprintLite: Value(fingerprintLite),
      hasEmbeddedArt: Value(hasEmbeddedArt),
      hasLyrics: Value(hasLyrics),
      isHidden: Value(isHidden),
      isInVault: Value(isInVault),
      mojibakeHint: Value(mojibakeHint),
    );
  }

  factory MusicTrackMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicTrackMetaData(
      mediaId: serializer.fromJson<int>(json['mediaId']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      albumArtist: serializer.fromJson<String>(json['albumArtist']),
      composer: serializer.fromJson<String>(json['composer']),
      comment: serializer.fromJson<String>(json['comment']),
      codec: serializer.fromJson<String>(json['codec']),
      sampleRateHz: serializer.fromJson<int>(json['sampleRateHz']),
      bitDepth: serializer.fromJson<int>(json['bitDepth']),
      channels: serializer.fromJson<int>(json['channels']),
      isLossless: serializer.fromJson<bool>(json['isLossless']),
      isPlayable: serializer.fromJson<bool>(json['isPlayable']),
      playabilityReason: serializer.fromJson<String>(json['playabilityReason']),
      fingerprintLite: serializer.fromJson<String>(json['fingerprintLite']),
      hasEmbeddedArt: serializer.fromJson<bool>(json['hasEmbeddedArt']),
      hasLyrics: serializer.fromJson<bool>(json['hasLyrics']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
      isInVault: serializer.fromJson<bool>(json['isInVault']),
      mojibakeHint: serializer.fromJson<String>(json['mojibakeHint']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaId': serializer.toJson<int>(mediaId),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'albumArtist': serializer.toJson<String>(albumArtist),
      'composer': serializer.toJson<String>(composer),
      'comment': serializer.toJson<String>(comment),
      'codec': serializer.toJson<String>(codec),
      'sampleRateHz': serializer.toJson<int>(sampleRateHz),
      'bitDepth': serializer.toJson<int>(bitDepth),
      'channels': serializer.toJson<int>(channels),
      'isLossless': serializer.toJson<bool>(isLossless),
      'isPlayable': serializer.toJson<bool>(isPlayable),
      'playabilityReason': serializer.toJson<String>(playabilityReason),
      'fingerprintLite': serializer.toJson<String>(fingerprintLite),
      'hasEmbeddedArt': serializer.toJson<bool>(hasEmbeddedArt),
      'hasLyrics': serializer.toJson<bool>(hasLyrics),
      'isHidden': serializer.toJson<bool>(isHidden),
      'isInVault': serializer.toJson<bool>(isInVault),
      'mojibakeHint': serializer.toJson<String>(mojibakeHint),
    };
  }

  MusicTrackMetaData copyWith({
    int? mediaId,
    String? mediaKey,
    String? albumArtist,
    String? composer,
    String? comment,
    String? codec,
    int? sampleRateHz,
    int? bitDepth,
    int? channels,
    bool? isLossless,
    bool? isPlayable,
    String? playabilityReason,
    String? fingerprintLite,
    bool? hasEmbeddedArt,
    bool? hasLyrics,
    bool? isHidden,
    bool? isInVault,
    String? mojibakeHint,
  }) => MusicTrackMetaData(
    mediaId: mediaId ?? this.mediaId,
    mediaKey: mediaKey ?? this.mediaKey,
    albumArtist: albumArtist ?? this.albumArtist,
    composer: composer ?? this.composer,
    comment: comment ?? this.comment,
    codec: codec ?? this.codec,
    sampleRateHz: sampleRateHz ?? this.sampleRateHz,
    bitDepth: bitDepth ?? this.bitDepth,
    channels: channels ?? this.channels,
    isLossless: isLossless ?? this.isLossless,
    isPlayable: isPlayable ?? this.isPlayable,
    playabilityReason: playabilityReason ?? this.playabilityReason,
    fingerprintLite: fingerprintLite ?? this.fingerprintLite,
    hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
    hasLyrics: hasLyrics ?? this.hasLyrics,
    isHidden: isHidden ?? this.isHidden,
    isInVault: isInVault ?? this.isInVault,
    mojibakeHint: mojibakeHint ?? this.mojibakeHint,
  );
  MusicTrackMetaData copyWithCompanion(MusicTrackMetaCompanion data) {
    return MusicTrackMetaData(
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      albumArtist: data.albumArtist.present
          ? data.albumArtist.value
          : this.albumArtist,
      composer: data.composer.present ? data.composer.value : this.composer,
      comment: data.comment.present ? data.comment.value : this.comment,
      codec: data.codec.present ? data.codec.value : this.codec,
      sampleRateHz: data.sampleRateHz.present
          ? data.sampleRateHz.value
          : this.sampleRateHz,
      bitDepth: data.bitDepth.present ? data.bitDepth.value : this.bitDepth,
      channels: data.channels.present ? data.channels.value : this.channels,
      isLossless: data.isLossless.present
          ? data.isLossless.value
          : this.isLossless,
      isPlayable: data.isPlayable.present
          ? data.isPlayable.value
          : this.isPlayable,
      playabilityReason: data.playabilityReason.present
          ? data.playabilityReason.value
          : this.playabilityReason,
      fingerprintLite: data.fingerprintLite.present
          ? data.fingerprintLite.value
          : this.fingerprintLite,
      hasEmbeddedArt: data.hasEmbeddedArt.present
          ? data.hasEmbeddedArt.value
          : this.hasEmbeddedArt,
      hasLyrics: data.hasLyrics.present ? data.hasLyrics.value : this.hasLyrics,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
      isInVault: data.isInVault.present ? data.isInVault.value : this.isInVault,
      mojibakeHint: data.mojibakeHint.present
          ? data.mojibakeHint.value
          : this.mojibakeHint,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicTrackMetaData(')
          ..write('mediaId: $mediaId, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('composer: $composer, ')
          ..write('comment: $comment, ')
          ..write('codec: $codec, ')
          ..write('sampleRateHz: $sampleRateHz, ')
          ..write('bitDepth: $bitDepth, ')
          ..write('channels: $channels, ')
          ..write('isLossless: $isLossless, ')
          ..write('isPlayable: $isPlayable, ')
          ..write('playabilityReason: $playabilityReason, ')
          ..write('fingerprintLite: $fingerprintLite, ')
          ..write('hasEmbeddedArt: $hasEmbeddedArt, ')
          ..write('hasLyrics: $hasLyrics, ')
          ..write('isHidden: $isHidden, ')
          ..write('isInVault: $isInVault, ')
          ..write('mojibakeHint: $mojibakeHint')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaId,
    mediaKey,
    albumArtist,
    composer,
    comment,
    codec,
    sampleRateHz,
    bitDepth,
    channels,
    isLossless,
    isPlayable,
    playabilityReason,
    fingerprintLite,
    hasEmbeddedArt,
    hasLyrics,
    isHidden,
    isInVault,
    mojibakeHint,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicTrackMetaData &&
          other.mediaId == this.mediaId &&
          other.mediaKey == this.mediaKey &&
          other.albumArtist == this.albumArtist &&
          other.composer == this.composer &&
          other.comment == this.comment &&
          other.codec == this.codec &&
          other.sampleRateHz == this.sampleRateHz &&
          other.bitDepth == this.bitDepth &&
          other.channels == this.channels &&
          other.isLossless == this.isLossless &&
          other.isPlayable == this.isPlayable &&
          other.playabilityReason == this.playabilityReason &&
          other.fingerprintLite == this.fingerprintLite &&
          other.hasEmbeddedArt == this.hasEmbeddedArt &&
          other.hasLyrics == this.hasLyrics &&
          other.isHidden == this.isHidden &&
          other.isInVault == this.isInVault &&
          other.mojibakeHint == this.mojibakeHint);
}

class MusicTrackMetaCompanion extends UpdateCompanion<MusicTrackMetaData> {
  final Value<int> mediaId;
  final Value<String> mediaKey;
  final Value<String> albumArtist;
  final Value<String> composer;
  final Value<String> comment;
  final Value<String> codec;
  final Value<int> sampleRateHz;
  final Value<int> bitDepth;
  final Value<int> channels;
  final Value<bool> isLossless;
  final Value<bool> isPlayable;
  final Value<String> playabilityReason;
  final Value<String> fingerprintLite;
  final Value<bool> hasEmbeddedArt;
  final Value<bool> hasLyrics;
  final Value<bool> isHidden;
  final Value<bool> isInVault;
  final Value<String> mojibakeHint;
  const MusicTrackMetaCompanion({
    this.mediaId = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.albumArtist = const Value.absent(),
    this.composer = const Value.absent(),
    this.comment = const Value.absent(),
    this.codec = const Value.absent(),
    this.sampleRateHz = const Value.absent(),
    this.bitDepth = const Value.absent(),
    this.channels = const Value.absent(),
    this.isLossless = const Value.absent(),
    this.isPlayable = const Value.absent(),
    this.playabilityReason = const Value.absent(),
    this.fingerprintLite = const Value.absent(),
    this.hasEmbeddedArt = const Value.absent(),
    this.hasLyrics = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.isInVault = const Value.absent(),
    this.mojibakeHint = const Value.absent(),
  });
  MusicTrackMetaCompanion.insert({
    this.mediaId = const Value.absent(),
    required String mediaKey,
    this.albumArtist = const Value.absent(),
    this.composer = const Value.absent(),
    this.comment = const Value.absent(),
    this.codec = const Value.absent(),
    this.sampleRateHz = const Value.absent(),
    this.bitDepth = const Value.absent(),
    this.channels = const Value.absent(),
    this.isLossless = const Value.absent(),
    this.isPlayable = const Value.absent(),
    this.playabilityReason = const Value.absent(),
    this.fingerprintLite = const Value.absent(),
    this.hasEmbeddedArt = const Value.absent(),
    this.hasLyrics = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.isInVault = const Value.absent(),
    this.mojibakeHint = const Value.absent(),
  }) : mediaKey = Value(mediaKey);
  static Insertable<MusicTrackMetaData> custom({
    Expression<int>? mediaId,
    Expression<String>? mediaKey,
    Expression<String>? albumArtist,
    Expression<String>? composer,
    Expression<String>? comment,
    Expression<String>? codec,
    Expression<int>? sampleRateHz,
    Expression<int>? bitDepth,
    Expression<int>? channels,
    Expression<bool>? isLossless,
    Expression<bool>? isPlayable,
    Expression<String>? playabilityReason,
    Expression<String>? fingerprintLite,
    Expression<bool>? hasEmbeddedArt,
    Expression<bool>? hasLyrics,
    Expression<bool>? isHidden,
    Expression<bool>? isInVault,
    Expression<String>? mojibakeHint,
  }) {
    return RawValuesInsertable({
      if (mediaId != null) 'media_id': mediaId,
      if (mediaKey != null) 'media_key': mediaKey,
      if (albumArtist != null) 'album_artist': albumArtist,
      if (composer != null) 'composer': composer,
      if (comment != null) 'comment': comment,
      if (codec != null) 'codec': codec,
      if (sampleRateHz != null) 'sample_rate_hz': sampleRateHz,
      if (bitDepth != null) 'bit_depth': bitDepth,
      if (channels != null) 'channels': channels,
      if (isLossless != null) 'is_lossless': isLossless,
      if (isPlayable != null) 'is_playable': isPlayable,
      if (playabilityReason != null) 'playability_reason': playabilityReason,
      if (fingerprintLite != null) 'fingerprint_lite': fingerprintLite,
      if (hasEmbeddedArt != null) 'has_embedded_art': hasEmbeddedArt,
      if (hasLyrics != null) 'has_lyrics': hasLyrics,
      if (isHidden != null) 'is_hidden': isHidden,
      if (isInVault != null) 'is_in_vault': isInVault,
      if (mojibakeHint != null) 'mojibake_hint': mojibakeHint,
    });
  }

  MusicTrackMetaCompanion copyWith({
    Value<int>? mediaId,
    Value<String>? mediaKey,
    Value<String>? albumArtist,
    Value<String>? composer,
    Value<String>? comment,
    Value<String>? codec,
    Value<int>? sampleRateHz,
    Value<int>? bitDepth,
    Value<int>? channels,
    Value<bool>? isLossless,
    Value<bool>? isPlayable,
    Value<String>? playabilityReason,
    Value<String>? fingerprintLite,
    Value<bool>? hasEmbeddedArt,
    Value<bool>? hasLyrics,
    Value<bool>? isHidden,
    Value<bool>? isInVault,
    Value<String>? mojibakeHint,
  }) {
    return MusicTrackMetaCompanion(
      mediaId: mediaId ?? this.mediaId,
      mediaKey: mediaKey ?? this.mediaKey,
      albumArtist: albumArtist ?? this.albumArtist,
      composer: composer ?? this.composer,
      comment: comment ?? this.comment,
      codec: codec ?? this.codec,
      sampleRateHz: sampleRateHz ?? this.sampleRateHz,
      bitDepth: bitDepth ?? this.bitDepth,
      channels: channels ?? this.channels,
      isLossless: isLossless ?? this.isLossless,
      isPlayable: isPlayable ?? this.isPlayable,
      playabilityReason: playabilityReason ?? this.playabilityReason,
      fingerprintLite: fingerprintLite ?? this.fingerprintLite,
      hasEmbeddedArt: hasEmbeddedArt ?? this.hasEmbeddedArt,
      hasLyrics: hasLyrics ?? this.hasLyrics,
      isHidden: isHidden ?? this.isHidden,
      isInVault: isInVault ?? this.isInVault,
      mojibakeHint: mojibakeHint ?? this.mojibakeHint,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaId.present) {
      map['media_id'] = Variable<int>(mediaId.value);
    }
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (albumArtist.present) {
      map['album_artist'] = Variable<String>(albumArtist.value);
    }
    if (composer.present) {
      map['composer'] = Variable<String>(composer.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (codec.present) {
      map['codec'] = Variable<String>(codec.value);
    }
    if (sampleRateHz.present) {
      map['sample_rate_hz'] = Variable<int>(sampleRateHz.value);
    }
    if (bitDepth.present) {
      map['bit_depth'] = Variable<int>(bitDepth.value);
    }
    if (channels.present) {
      map['channels'] = Variable<int>(channels.value);
    }
    if (isLossless.present) {
      map['is_lossless'] = Variable<bool>(isLossless.value);
    }
    if (isPlayable.present) {
      map['is_playable'] = Variable<bool>(isPlayable.value);
    }
    if (playabilityReason.present) {
      map['playability_reason'] = Variable<String>(playabilityReason.value);
    }
    if (fingerprintLite.present) {
      map['fingerprint_lite'] = Variable<String>(fingerprintLite.value);
    }
    if (hasEmbeddedArt.present) {
      map['has_embedded_art'] = Variable<bool>(hasEmbeddedArt.value);
    }
    if (hasLyrics.present) {
      map['has_lyrics'] = Variable<bool>(hasLyrics.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (isInVault.present) {
      map['is_in_vault'] = Variable<bool>(isInVault.value);
    }
    if (mojibakeHint.present) {
      map['mojibake_hint'] = Variable<String>(mojibakeHint.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicTrackMetaCompanion(')
          ..write('mediaId: $mediaId, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('composer: $composer, ')
          ..write('comment: $comment, ')
          ..write('codec: $codec, ')
          ..write('sampleRateHz: $sampleRateHz, ')
          ..write('bitDepth: $bitDepth, ')
          ..write('channels: $channels, ')
          ..write('isLossless: $isLossless, ')
          ..write('isPlayable: $isPlayable, ')
          ..write('playabilityReason: $playabilityReason, ')
          ..write('fingerprintLite: $fingerprintLite, ')
          ..write('hasEmbeddedArt: $hasEmbeddedArt, ')
          ..write('hasLyrics: $hasLyrics, ')
          ..write('isHidden: $isHidden, ')
          ..write('isInVault: $isInVault, ')
          ..write('mojibakeHint: $mojibakeHint')
          ..write(')'))
        .toString();
  }
}

class $CueSheetsTable extends CueSheets
    with TableInfo<$CueSheetsTable, CueSheet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CueSheetsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _cuePathMeta = const VerificationMeta(
    'cuePath',
  );
  @override
  late final GeneratedColumn<String> cuePath = GeneratedColumn<String>(
    'cue_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _audioPathMeta = const VerificationMeta(
    'audioPath',
  );
  @override
  late final GeneratedColumn<String> audioPath = GeneratedColumn<String>(
    'audio_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumTitleMeta = const VerificationMeta(
    'albumTitle',
  );
  @override
  late final GeneratedColumn<String> albumTitle = GeneratedColumn<String>(
    'album_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _albumPerformerMeta = const VerificationMeta(
    'albumPerformer',
  );
  @override
  late final GeneratedColumn<String> albumPerformer = GeneratedColumn<String>(
    'album_performer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cuePath,
    audioPath,
    albumTitle,
    albumPerformer,
    year,
    genre,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cue_sheets';
  @override
  VerificationContext validateIntegrity(
    Insertable<CueSheet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('cue_path')) {
      context.handle(
        _cuePathMeta,
        cuePath.isAcceptableOrUnknown(data['cue_path']!, _cuePathMeta),
      );
    } else if (isInserting) {
      context.missing(_cuePathMeta);
    }
    if (data.containsKey('audio_path')) {
      context.handle(
        _audioPathMeta,
        audioPath.isAcceptableOrUnknown(data['audio_path']!, _audioPathMeta),
      );
    } else if (isInserting) {
      context.missing(_audioPathMeta);
    }
    if (data.containsKey('album_title')) {
      context.handle(
        _albumTitleMeta,
        albumTitle.isAcceptableOrUnknown(data['album_title']!, _albumTitleMeta),
      );
    }
    if (data.containsKey('album_performer')) {
      context.handle(
        _albumPerformerMeta,
        albumPerformer.isAcceptableOrUnknown(
          data['album_performer']!,
          _albumPerformerMeta,
        ),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CueSheet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CueSheet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cuePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cue_path'],
      )!,
      audioPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_path'],
      )!,
      albumTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_title'],
      )!,
      albumPerformer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_performer'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      )!,
    );
  }

  @override
  $CueSheetsTable createAlias(String alias) {
    return $CueSheetsTable(attachedDatabase, alias);
  }
}

class CueSheet extends DataClass implements Insertable<CueSheet> {
  final int id;
  final String cuePath;
  final String audioPath;
  final String albumTitle;
  final String albumPerformer;
  final int year;
  final String genre;
  const CueSheet({
    required this.id,
    required this.cuePath,
    required this.audioPath,
    required this.albumTitle,
    required this.albumPerformer,
    required this.year,
    required this.genre,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['cue_path'] = Variable<String>(cuePath);
    map['audio_path'] = Variable<String>(audioPath);
    map['album_title'] = Variable<String>(albumTitle);
    map['album_performer'] = Variable<String>(albumPerformer);
    map['year'] = Variable<int>(year);
    map['genre'] = Variable<String>(genre);
    return map;
  }

  CueSheetsCompanion toCompanion(bool nullToAbsent) {
    return CueSheetsCompanion(
      id: Value(id),
      cuePath: Value(cuePath),
      audioPath: Value(audioPath),
      albumTitle: Value(albumTitle),
      albumPerformer: Value(albumPerformer),
      year: Value(year),
      genre: Value(genre),
    );
  }

  factory CueSheet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CueSheet(
      id: serializer.fromJson<int>(json['id']),
      cuePath: serializer.fromJson<String>(json['cuePath']),
      audioPath: serializer.fromJson<String>(json['audioPath']),
      albumTitle: serializer.fromJson<String>(json['albumTitle']),
      albumPerformer: serializer.fromJson<String>(json['albumPerformer']),
      year: serializer.fromJson<int>(json['year']),
      genre: serializer.fromJson<String>(json['genre']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cuePath': serializer.toJson<String>(cuePath),
      'audioPath': serializer.toJson<String>(audioPath),
      'albumTitle': serializer.toJson<String>(albumTitle),
      'albumPerformer': serializer.toJson<String>(albumPerformer),
      'year': serializer.toJson<int>(year),
      'genre': serializer.toJson<String>(genre),
    };
  }

  CueSheet copyWith({
    int? id,
    String? cuePath,
    String? audioPath,
    String? albumTitle,
    String? albumPerformer,
    int? year,
    String? genre,
  }) => CueSheet(
    id: id ?? this.id,
    cuePath: cuePath ?? this.cuePath,
    audioPath: audioPath ?? this.audioPath,
    albumTitle: albumTitle ?? this.albumTitle,
    albumPerformer: albumPerformer ?? this.albumPerformer,
    year: year ?? this.year,
    genre: genre ?? this.genre,
  );
  CueSheet copyWithCompanion(CueSheetsCompanion data) {
    return CueSheet(
      id: data.id.present ? data.id.value : this.id,
      cuePath: data.cuePath.present ? data.cuePath.value : this.cuePath,
      audioPath: data.audioPath.present ? data.audioPath.value : this.audioPath,
      albumTitle: data.albumTitle.present
          ? data.albumTitle.value
          : this.albumTitle,
      albumPerformer: data.albumPerformer.present
          ? data.albumPerformer.value
          : this.albumPerformer,
      year: data.year.present ? data.year.value : this.year,
      genre: data.genre.present ? data.genre.value : this.genre,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CueSheet(')
          ..write('id: $id, ')
          ..write('cuePath: $cuePath, ')
          ..write('audioPath: $audioPath, ')
          ..write('albumTitle: $albumTitle, ')
          ..write('albumPerformer: $albumPerformer, ')
          ..write('year: $year, ')
          ..write('genre: $genre')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cuePath,
    audioPath,
    albumTitle,
    albumPerformer,
    year,
    genre,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CueSheet &&
          other.id == this.id &&
          other.cuePath == this.cuePath &&
          other.audioPath == this.audioPath &&
          other.albumTitle == this.albumTitle &&
          other.albumPerformer == this.albumPerformer &&
          other.year == this.year &&
          other.genre == this.genre);
}

class CueSheetsCompanion extends UpdateCompanion<CueSheet> {
  final Value<int> id;
  final Value<String> cuePath;
  final Value<String> audioPath;
  final Value<String> albumTitle;
  final Value<String> albumPerformer;
  final Value<int> year;
  final Value<String> genre;
  const CueSheetsCompanion({
    this.id = const Value.absent(),
    this.cuePath = const Value.absent(),
    this.audioPath = const Value.absent(),
    this.albumTitle = const Value.absent(),
    this.albumPerformer = const Value.absent(),
    this.year = const Value.absent(),
    this.genre = const Value.absent(),
  });
  CueSheetsCompanion.insert({
    this.id = const Value.absent(),
    required String cuePath,
    required String audioPath,
    this.albumTitle = const Value.absent(),
    this.albumPerformer = const Value.absent(),
    this.year = const Value.absent(),
    this.genre = const Value.absent(),
  }) : cuePath = Value(cuePath),
       audioPath = Value(audioPath);
  static Insertable<CueSheet> custom({
    Expression<int>? id,
    Expression<String>? cuePath,
    Expression<String>? audioPath,
    Expression<String>? albumTitle,
    Expression<String>? albumPerformer,
    Expression<int>? year,
    Expression<String>? genre,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cuePath != null) 'cue_path': cuePath,
      if (audioPath != null) 'audio_path': audioPath,
      if (albumTitle != null) 'album_title': albumTitle,
      if (albumPerformer != null) 'album_performer': albumPerformer,
      if (year != null) 'year': year,
      if (genre != null) 'genre': genre,
    });
  }

  CueSheetsCompanion copyWith({
    Value<int>? id,
    Value<String>? cuePath,
    Value<String>? audioPath,
    Value<String>? albumTitle,
    Value<String>? albumPerformer,
    Value<int>? year,
    Value<String>? genre,
  }) {
    return CueSheetsCompanion(
      id: id ?? this.id,
      cuePath: cuePath ?? this.cuePath,
      audioPath: audioPath ?? this.audioPath,
      albumTitle: albumTitle ?? this.albumTitle,
      albumPerformer: albumPerformer ?? this.albumPerformer,
      year: year ?? this.year,
      genre: genre ?? this.genre,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cuePath.present) {
      map['cue_path'] = Variable<String>(cuePath.value);
    }
    if (audioPath.present) {
      map['audio_path'] = Variable<String>(audioPath.value);
    }
    if (albumTitle.present) {
      map['album_title'] = Variable<String>(albumTitle.value);
    }
    if (albumPerformer.present) {
      map['album_performer'] = Variable<String>(albumPerformer.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CueSheetsCompanion(')
          ..write('id: $id, ')
          ..write('cuePath: $cuePath, ')
          ..write('audioPath: $audioPath, ')
          ..write('albumTitle: $albumTitle, ')
          ..write('albumPerformer: $albumPerformer, ')
          ..write('year: $year, ')
          ..write('genre: $genre')
          ..write(')'))
        .toString();
  }
}

class $CueTracksTable extends CueTracks
    with TableInfo<$CueTracksTable, CueTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CueTracksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _cueSheetIdMeta = const VerificationMeta(
    'cueSheetId',
  );
  @override
  late final GeneratedColumn<int> cueSheetId = GeneratedColumn<int>(
    'cue_sheet_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackNumberMeta = const VerificationMeta(
    'trackNumber',
  );
  @override
  late final GeneratedColumn<int> trackNumber = GeneratedColumn<int>(
    'track_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _performerMeta = const VerificationMeta(
    'performer',
  );
  @override
  late final GeneratedColumn<String> performer = GeneratedColumn<String>(
    'performer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cueSheetId,
    trackNumber,
    title,
    performer,
    startMs,
    endMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cue_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<CueTrack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('cue_sheet_id')) {
      context.handle(
        _cueSheetIdMeta,
        cueSheetId.isAcceptableOrUnknown(
          data['cue_sheet_id']!,
          _cueSheetIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cueSheetIdMeta);
    }
    if (data.containsKey('track_number')) {
      context.handle(
        _trackNumberMeta,
        trackNumber.isAcceptableOrUnknown(
          data['track_number']!,
          _trackNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackNumberMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('performer')) {
      context.handle(
        _performerMeta,
        performer.isAcceptableOrUnknown(data['performer']!, _performerMeta),
      );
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
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CueTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CueTrack(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cueSheetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cue_sheet_id'],
      )!,
      trackNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_number'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      performer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}performer'],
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
  $CueTracksTable createAlias(String alias) {
    return $CueTracksTable(attachedDatabase, alias);
  }
}

class CueTrack extends DataClass implements Insertable<CueTrack> {
  final int id;
  final int cueSheetId;
  final int trackNumber;
  final String title;
  final String performer;
  final int startMs;
  final int endMs;
  const CueTrack({
    required this.id,
    required this.cueSheetId,
    required this.trackNumber,
    required this.title,
    required this.performer,
    required this.startMs,
    required this.endMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['cue_sheet_id'] = Variable<int>(cueSheetId);
    map['track_number'] = Variable<int>(trackNumber);
    map['title'] = Variable<String>(title);
    map['performer'] = Variable<String>(performer);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    return map;
  }

  CueTracksCompanion toCompanion(bool nullToAbsent) {
    return CueTracksCompanion(
      id: Value(id),
      cueSheetId: Value(cueSheetId),
      trackNumber: Value(trackNumber),
      title: Value(title),
      performer: Value(performer),
      startMs: Value(startMs),
      endMs: Value(endMs),
    );
  }

  factory CueTrack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CueTrack(
      id: serializer.fromJson<int>(json['id']),
      cueSheetId: serializer.fromJson<int>(json['cueSheetId']),
      trackNumber: serializer.fromJson<int>(json['trackNumber']),
      title: serializer.fromJson<String>(json['title']),
      performer: serializer.fromJson<String>(json['performer']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cueSheetId': serializer.toJson<int>(cueSheetId),
      'trackNumber': serializer.toJson<int>(trackNumber),
      'title': serializer.toJson<String>(title),
      'performer': serializer.toJson<String>(performer),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
    };
  }

  CueTrack copyWith({
    int? id,
    int? cueSheetId,
    int? trackNumber,
    String? title,
    String? performer,
    int? startMs,
    int? endMs,
  }) => CueTrack(
    id: id ?? this.id,
    cueSheetId: cueSheetId ?? this.cueSheetId,
    trackNumber: trackNumber ?? this.trackNumber,
    title: title ?? this.title,
    performer: performer ?? this.performer,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
  );
  CueTrack copyWithCompanion(CueTracksCompanion data) {
    return CueTrack(
      id: data.id.present ? data.id.value : this.id,
      cueSheetId: data.cueSheetId.present
          ? data.cueSheetId.value
          : this.cueSheetId,
      trackNumber: data.trackNumber.present
          ? data.trackNumber.value
          : this.trackNumber,
      title: data.title.present ? data.title.value : this.title,
      performer: data.performer.present ? data.performer.value : this.performer,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CueTrack(')
          ..write('id: $id, ')
          ..write('cueSheetId: $cueSheetId, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('title: $title, ')
          ..write('performer: $performer, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cueSheetId,
    trackNumber,
    title,
    performer,
    startMs,
    endMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CueTrack &&
          other.id == this.id &&
          other.cueSheetId == this.cueSheetId &&
          other.trackNumber == this.trackNumber &&
          other.title == this.title &&
          other.performer == this.performer &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs);
}

class CueTracksCompanion extends UpdateCompanion<CueTrack> {
  final Value<int> id;
  final Value<int> cueSheetId;
  final Value<int> trackNumber;
  final Value<String> title;
  final Value<String> performer;
  final Value<int> startMs;
  final Value<int> endMs;
  const CueTracksCompanion({
    this.id = const Value.absent(),
    this.cueSheetId = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.title = const Value.absent(),
    this.performer = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
  });
  CueTracksCompanion.insert({
    this.id = const Value.absent(),
    required int cueSheetId,
    required int trackNumber,
    required String title,
    this.performer = const Value.absent(),
    required int startMs,
    this.endMs = const Value.absent(),
  }) : cueSheetId = Value(cueSheetId),
       trackNumber = Value(trackNumber),
       title = Value(title),
       startMs = Value(startMs);
  static Insertable<CueTrack> custom({
    Expression<int>? id,
    Expression<int>? cueSheetId,
    Expression<int>? trackNumber,
    Expression<String>? title,
    Expression<String>? performer,
    Expression<int>? startMs,
    Expression<int>? endMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cueSheetId != null) 'cue_sheet_id': cueSheetId,
      if (trackNumber != null) 'track_number': trackNumber,
      if (title != null) 'title': title,
      if (performer != null) 'performer': performer,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
    });
  }

  CueTracksCompanion copyWith({
    Value<int>? id,
    Value<int>? cueSheetId,
    Value<int>? trackNumber,
    Value<String>? title,
    Value<String>? performer,
    Value<int>? startMs,
    Value<int>? endMs,
  }) {
    return CueTracksCompanion(
      id: id ?? this.id,
      cueSheetId: cueSheetId ?? this.cueSheetId,
      trackNumber: trackNumber ?? this.trackNumber,
      title: title ?? this.title,
      performer: performer ?? this.performer,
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
    if (cueSheetId.present) {
      map['cue_sheet_id'] = Variable<int>(cueSheetId.value);
    }
    if (trackNumber.present) {
      map['track_number'] = Variable<int>(trackNumber.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (performer.present) {
      map['performer'] = Variable<String>(performer.value);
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
    return (StringBuffer('CueTracksCompanion(')
          ..write('id: $id, ')
          ..write('cueSheetId: $cueSheetId, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('title: $title, ')
          ..write('performer: $performer, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }
}

class $WaveformPeaksTable extends WaveformPeaks
    with TableInfo<$WaveformPeaksTable, WaveformPeak> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaveformPeaksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _peaksCsvMeta = const VerificationMeta(
    'peaksCsv',
  );
  @override
  late final GeneratedColumn<String> peaksCsv = GeneratedColumn<String>(
    'peaks_csv',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  List<GeneratedColumn> get $columns => [mediaKey, peaksCsv, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'waveform_peaks';
  @override
  VerificationContext validateIntegrity(
    Insertable<WaveformPeak> instance, {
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
    if (data.containsKey('peaks_csv')) {
      context.handle(
        _peaksCsvMeta,
        peaksCsv.isAcceptableOrUnknown(data['peaks_csv']!, _peaksCsvMeta),
      );
    } else if (isInserting) {
      context.missing(_peaksCsvMeta);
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
  Set<GeneratedColumn> get $primaryKey => {mediaKey};
  @override
  WaveformPeak map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WaveformPeak(
      mediaKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_key'],
      )!,
      peaksCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peaks_csv'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $WaveformPeaksTable createAlias(String alias) {
    return $WaveformPeaksTable(attachedDatabase, alias);
  }
}

class WaveformPeak extends DataClass implements Insertable<WaveformPeak> {
  final String mediaKey;
  final String peaksCsv;
  final int updatedAt;
  const WaveformPeak({
    required this.mediaKey,
    required this.peaksCsv,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_key'] = Variable<String>(mediaKey);
    map['peaks_csv'] = Variable<String>(peaksCsv);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  WaveformPeaksCompanion toCompanion(bool nullToAbsent) {
    return WaveformPeaksCompanion(
      mediaKey: Value(mediaKey),
      peaksCsv: Value(peaksCsv),
      updatedAt: Value(updatedAt),
    );
  }

  factory WaveformPeak.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WaveformPeak(
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      peaksCsv: serializer.fromJson<String>(json['peaksCsv']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaKey': serializer.toJson<String>(mediaKey),
      'peaksCsv': serializer.toJson<String>(peaksCsv),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  WaveformPeak copyWith({String? mediaKey, String? peaksCsv, int? updatedAt}) =>
      WaveformPeak(
        mediaKey: mediaKey ?? this.mediaKey,
        peaksCsv: peaksCsv ?? this.peaksCsv,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  WaveformPeak copyWithCompanion(WaveformPeaksCompanion data) {
    return WaveformPeak(
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      peaksCsv: data.peaksCsv.present ? data.peaksCsv.value : this.peaksCsv,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WaveformPeak(')
          ..write('mediaKey: $mediaKey, ')
          ..write('peaksCsv: $peaksCsv, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(mediaKey, peaksCsv, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WaveformPeak &&
          other.mediaKey == this.mediaKey &&
          other.peaksCsv == this.peaksCsv &&
          other.updatedAt == this.updatedAt);
}

class WaveformPeaksCompanion extends UpdateCompanion<WaveformPeak> {
  final Value<String> mediaKey;
  final Value<String> peaksCsv;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const WaveformPeaksCompanion({
    this.mediaKey = const Value.absent(),
    this.peaksCsv = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WaveformPeaksCompanion.insert({
    required String mediaKey,
    required String peaksCsv,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : mediaKey = Value(mediaKey),
       peaksCsv = Value(peaksCsv),
       updatedAt = Value(updatedAt);
  static Insertable<WaveformPeak> custom({
    Expression<String>? mediaKey,
    Expression<String>? peaksCsv,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaKey != null) 'media_key': mediaKey,
      if (peaksCsv != null) 'peaks_csv': peaksCsv,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WaveformPeaksCompanion copyWith({
    Value<String>? mediaKey,
    Value<String>? peaksCsv,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return WaveformPeaksCompanion(
      mediaKey: mediaKey ?? this.mediaKey,
      peaksCsv: peaksCsv ?? this.peaksCsv,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaKey.present) {
      map['media_key'] = Variable<String>(mediaKey.value);
    }
    if (peaksCsv.present) {
      map['peaks_csv'] = Variable<String>(peaksCsv.value);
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
    return (StringBuffer('WaveformPeaksCompanion(')
          ..write('mediaKey: $mediaKey, ')
          ..write('peaksCsv: $peaksCsv, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibraryHealthIssuesTable extends LibraryHealthIssues
    with TableInfo<$LibraryHealthIssuesTable, LibraryHealthIssue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryHealthIssuesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _issueTypeMeta = const VerificationMeta(
    'issueType',
  );
  @override
  late final GeneratedColumn<String> issueType = GeneratedColumn<String>(
    'issue_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  @override
  late final GeneratedColumn<int> detectedAt = GeneratedColumn<int>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaKey,
    filePath,
    issueType,
    detail,
    detectedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_health_issues';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryHealthIssue> instance, {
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
    if (data.containsKey('issue_type')) {
      context.handle(
        _issueTypeMeta,
        issueType.isAcceptableOrUnknown(data['issue_type']!, _issueTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_issueTypeMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    } else if (isInserting) {
      context.missing(_detailMeta);
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LibraryHealthIssue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryHealthIssue(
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
      issueType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issue_type'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      )!,
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}detected_at'],
      )!,
    );
  }

  @override
  $LibraryHealthIssuesTable createAlias(String alias) {
    return $LibraryHealthIssuesTable(attachedDatabase, alias);
  }
}

class LibraryHealthIssue extends DataClass
    implements Insertable<LibraryHealthIssue> {
  final int id;
  final String mediaKey;
  final String filePath;
  final String issueType;
  final String detail;
  final int detectedAt;
  const LibraryHealthIssue({
    required this.id,
    required this.mediaKey,
    required this.filePath,
    required this.issueType,
    required this.detail,
    required this.detectedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_key'] = Variable<String>(mediaKey);
    map['file_path'] = Variable<String>(filePath);
    map['issue_type'] = Variable<String>(issueType);
    map['detail'] = Variable<String>(detail);
    map['detected_at'] = Variable<int>(detectedAt);
    return map;
  }

  LibraryHealthIssuesCompanion toCompanion(bool nullToAbsent) {
    return LibraryHealthIssuesCompanion(
      id: Value(id),
      mediaKey: Value(mediaKey),
      filePath: Value(filePath),
      issueType: Value(issueType),
      detail: Value(detail),
      detectedAt: Value(detectedAt),
    );
  }

  factory LibraryHealthIssue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryHealthIssue(
      id: serializer.fromJson<int>(json['id']),
      mediaKey: serializer.fromJson<String>(json['mediaKey']),
      filePath: serializer.fromJson<String>(json['filePath']),
      issueType: serializer.fromJson<String>(json['issueType']),
      detail: serializer.fromJson<String>(json['detail']),
      detectedAt: serializer.fromJson<int>(json['detectedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaKey': serializer.toJson<String>(mediaKey),
      'filePath': serializer.toJson<String>(filePath),
      'issueType': serializer.toJson<String>(issueType),
      'detail': serializer.toJson<String>(detail),
      'detectedAt': serializer.toJson<int>(detectedAt),
    };
  }

  LibraryHealthIssue copyWith({
    int? id,
    String? mediaKey,
    String? filePath,
    String? issueType,
    String? detail,
    int? detectedAt,
  }) => LibraryHealthIssue(
    id: id ?? this.id,
    mediaKey: mediaKey ?? this.mediaKey,
    filePath: filePath ?? this.filePath,
    issueType: issueType ?? this.issueType,
    detail: detail ?? this.detail,
    detectedAt: detectedAt ?? this.detectedAt,
  );
  LibraryHealthIssue copyWithCompanion(LibraryHealthIssuesCompanion data) {
    return LibraryHealthIssue(
      id: data.id.present ? data.id.value : this.id,
      mediaKey: data.mediaKey.present ? data.mediaKey.value : this.mediaKey,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      issueType: data.issueType.present ? data.issueType.value : this.issueType,
      detail: data.detail.present ? data.detail.value : this.detail,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryHealthIssue(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('filePath: $filePath, ')
          ..write('issueType: $issueType, ')
          ..write('detail: $detail, ')
          ..write('detectedAt: $detectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mediaKey, filePath, issueType, detail, detectedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryHealthIssue &&
          other.id == this.id &&
          other.mediaKey == this.mediaKey &&
          other.filePath == this.filePath &&
          other.issueType == this.issueType &&
          other.detail == this.detail &&
          other.detectedAt == this.detectedAt);
}

class LibraryHealthIssuesCompanion extends UpdateCompanion<LibraryHealthIssue> {
  final Value<int> id;
  final Value<String> mediaKey;
  final Value<String> filePath;
  final Value<String> issueType;
  final Value<String> detail;
  final Value<int> detectedAt;
  const LibraryHealthIssuesCompanion({
    this.id = const Value.absent(),
    this.mediaKey = const Value.absent(),
    this.filePath = const Value.absent(),
    this.issueType = const Value.absent(),
    this.detail = const Value.absent(),
    this.detectedAt = const Value.absent(),
  });
  LibraryHealthIssuesCompanion.insert({
    this.id = const Value.absent(),
    required String mediaKey,
    required String filePath,
    required String issueType,
    required String detail,
    required int detectedAt,
  }) : mediaKey = Value(mediaKey),
       filePath = Value(filePath),
       issueType = Value(issueType),
       detail = Value(detail),
       detectedAt = Value(detectedAt);
  static Insertable<LibraryHealthIssue> custom({
    Expression<int>? id,
    Expression<String>? mediaKey,
    Expression<String>? filePath,
    Expression<String>? issueType,
    Expression<String>? detail,
    Expression<int>? detectedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaKey != null) 'media_key': mediaKey,
      if (filePath != null) 'file_path': filePath,
      if (issueType != null) 'issue_type': issueType,
      if (detail != null) 'detail': detail,
      if (detectedAt != null) 'detected_at': detectedAt,
    });
  }

  LibraryHealthIssuesCompanion copyWith({
    Value<int>? id,
    Value<String>? mediaKey,
    Value<String>? filePath,
    Value<String>? issueType,
    Value<String>? detail,
    Value<int>? detectedAt,
  }) {
    return LibraryHealthIssuesCompanion(
      id: id ?? this.id,
      mediaKey: mediaKey ?? this.mediaKey,
      filePath: filePath ?? this.filePath,
      issueType: issueType ?? this.issueType,
      detail: detail ?? this.detail,
      detectedAt: detectedAt ?? this.detectedAt,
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
    if (issueType.present) {
      map['issue_type'] = Variable<String>(issueType.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<int>(detectedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryHealthIssuesCompanion(')
          ..write('id: $id, ')
          ..write('mediaKey: $mediaKey, ')
          ..write('filePath: $filePath, ')
          ..write('issueType: $issueType, ')
          ..write('detail: $detail, ')
          ..write('detectedAt: $detectedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$LibraryDatabase extends GeneratedDatabase {
  _$LibraryDatabase(QueryExecutor e) : super(e);
  $LibraryDatabaseManager get managers => $LibraryDatabaseManager(this);
  late final $FoldersTable folders = $FoldersTable(this);
  late final $MediaItemsTable mediaItems = $MediaItemsTable(this);
  late final $MediaTracksTable mediaTracks = $MediaTracksTable(this);
  late final $SubtitleFilesTable subtitleFiles = $SubtitleFilesTable(this);
  late final $SubtitleCuesTable subtitleCues = $SubtitleCuesTable(this);
  late final $SceneMarkersTable sceneMarkers = $SceneMarkersTable(this);
  late final $ThumbnailsTable thumbnails = $ThumbnailsTable(this);
  late final $ArtistsTable artists = $ArtistsTable(this);
  late final $GenresTable genres = $GenresTable(this);
  late final $AlbumsTable albums = $AlbumsTable(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $LibraryMetaTable libraryMeta = $LibraryMetaTable(this);
  late final $MusicTrackMetaTable musicTrackMeta = $MusicTrackMetaTable(this);
  late final $CueSheetsTable cueSheets = $CueSheetsTable(this);
  late final $CueTracksTable cueTracks = $CueTracksTable(this);
  late final $WaveformPeaksTable waveformPeaks = $WaveformPeaksTable(this);
  late final $LibraryHealthIssuesTable libraryHealthIssues =
      $LibraryHealthIssuesTable(this);
  late final Index idxFoldersParent = Index(
    'idx_folders_parent',
    'CREATE INDEX idx_folders_parent ON folders (parent_id)',
  );
  late final Index idxMediaKey = Index(
    'idx_media_key',
    'CREATE INDEX idx_media_key ON media_items (media_key)',
  );
  late final Index idxMediaFolder = Index(
    'idx_media_folder',
    'CREATE INDEX idx_media_folder ON media_items (folder_id)',
  );
  late final Index idxMediaAdded = Index(
    'idx_media_added',
    'CREATE INDEX idx_media_added ON media_items (added_at)',
  );
  late final Index idxMediaName = Index(
    'idx_media_name',
    'CREATE INDEX idx_media_name ON media_items (file_name)',
  );
  late final Index idxMediaTypeMissing = Index(
    'idx_media_type_missing',
    'CREATE INDEX idx_media_type_missing ON media_items (type, is_missing)',
  );
  late final Index idxTracksMedia = Index(
    'idx_tracks_media',
    'CREATE INDEX idx_tracks_media ON media_tracks (media_id)',
  );
  late final Index idxSubfilesMedia = Index(
    'idx_subfiles_media',
    'CREATE INDEX idx_subfiles_media ON subtitle_files (media_id)',
  );
  late final Index idxCuesFileStart = Index(
    'idx_cues_file_start',
    'CREATE INDEX idx_cues_file_start ON subtitle_cues (subtitle_file_id, start_ms)',
  );
  late final Index idxScenesMedia = Index(
    'idx_scenes_media',
    'CREATE INDEX idx_scenes_media ON scene_markers (media_id, start_ms)',
  );
  late final Index idxAlbumsArtist = Index(
    'idx_albums_artist',
    'CREATE INDEX idx_albums_artist ON albums (artist_id)',
  );
  late final Index idxSongsAlbum = Index(
    'idx_songs_album',
    'CREATE INDEX idx_songs_album ON songs (album_id)',
  );
  late final Index idxSongsArtist = Index(
    'idx_songs_artist',
    'CREATE INDEX idx_songs_artist ON songs (artist_id)',
  );
  late final Index idxSongsGenre = Index(
    'idx_songs_genre',
    'CREATE INDEX idx_songs_genre ON songs (genre_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    folders,
    mediaItems,
    mediaTracks,
    subtitleFiles,
    subtitleCues,
    sceneMarkers,
    thumbnails,
    artists,
    genres,
    albums,
    songs,
    libraryMeta,
    musicTrackMeta,
    cueSheets,
    cueTracks,
    waveformPeaks,
    libraryHealthIssues,
    idxFoldersParent,
    idxMediaKey,
    idxMediaFolder,
    idxMediaAdded,
    idxMediaName,
    idxMediaTypeMissing,
    idxTracksMedia,
    idxSubfilesMedia,
    idxCuesFileStart,
    idxScenesMedia,
    idxAlbumsArtist,
    idxSongsAlbum,
    idxSongsArtist,
    idxSongsGenre,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('media_tracks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('subtitle_files', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'subtitle_files',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('subtitle_cues', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scene_markers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('thumbnails', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('songs', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$FoldersTableCreateCompanionBuilder =
    FoldersCompanion Function({
      Value<int> id,
      required String path,
      required String name,
      Value<int?> parentId,
      Value<int> itemCount,
      Value<bool> isHidden,
    });
typedef $$FoldersTableUpdateCompanionBuilder =
    FoldersCompanion Function({
      Value<int> id,
      Value<String> path,
      Value<String> name,
      Value<int?> parentId,
      Value<int> itemCount,
      Value<bool> isHidden,
    });

final class $$FoldersTableReferences
    extends BaseReferences<_$LibraryDatabase, $FoldersTable, FolderRow> {
  $$FoldersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MediaItemsTable, List<MediaItemRow>>
  _mediaItemsRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.mediaItems,
    aliasName: $_aliasNameGenerator(db.folders.id, db.mediaItems.folderId),
  );

  $$MediaItemsTableProcessedTableManager get mediaItemsRefs {
    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.folderId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_mediaItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FoldersTableFilterComposer
    extends Composer<_$LibraryDatabase, $FoldersTable> {
  $$FoldersTableFilterComposer({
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

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> mediaItemsRefs(
    Expression<bool> Function($$MediaItemsTableFilterComposer f) f,
  ) {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoldersTableOrderingComposer
    extends Composer<_$LibraryDatabase, $FoldersTable> {
  $$FoldersTableOrderingComposer({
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

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FoldersTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $FoldersTable> {
  $$FoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<int> get itemCount =>
      $composableBuilder(column: $table.itemCount, builder: (column) => column);

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  Expression<T> mediaItemsRefs<T extends Object>(
    Expression<T> Function($$MediaItemsTableAnnotationComposer a) f,
  ) {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoldersTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $FoldersTable,
          FolderRow,
          $$FoldersTableFilterComposer,
          $$FoldersTableOrderingComposer,
          $$FoldersTableAnnotationComposer,
          $$FoldersTableCreateCompanionBuilder,
          $$FoldersTableUpdateCompanionBuilder,
          (FolderRow, $$FoldersTableReferences),
          FolderRow,
          PrefetchHooks Function({bool mediaItemsRefs})
        > {
  $$FoldersTableTableManager(_$LibraryDatabase db, $FoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<int> itemCount = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
              }) => FoldersCompanion(
                id: id,
                path: path,
                name: name,
                parentId: parentId,
                itemCount: itemCount,
                isHidden: isHidden,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String path,
                required String name,
                Value<int?> parentId = const Value.absent(),
                Value<int> itemCount = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
              }) => FoldersCompanion.insert(
                id: id,
                path: path,
                name: name,
                parentId: parentId,
                itemCount: itemCount,
                isHidden: isHidden,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$FoldersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (mediaItemsRefs) db.mediaItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (mediaItemsRefs)
                    await $_getPrefetchedData<
                      FolderRow,
                      $FoldersTable,
                      MediaItemRow
                    >(
                      currentTable: table,
                      referencedTable: $$FoldersTableReferences
                          ._mediaItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$FoldersTableReferences(
                        db,
                        table,
                        p0,
                      ).mediaItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.folderId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $FoldersTable,
      FolderRow,
      $$FoldersTableFilterComposer,
      $$FoldersTableOrderingComposer,
      $$FoldersTableAnnotationComposer,
      $$FoldersTableCreateCompanionBuilder,
      $$FoldersTableUpdateCompanionBuilder,
      (FolderRow, $$FoldersTableReferences),
      FolderRow,
      PrefetchHooks Function({bool mediaItemsRefs})
    >;
typedef $$MediaItemsTableCreateCompanionBuilder =
    MediaItemsCompanion Function({
      Value<int> id,
      required String mediaKey,
      required String uri,
      required String fileName,
      Value<int?> folderId,
      Value<String> type,
      Value<int> size,
      Value<int> durationMs,
      Value<int> modifiedAt,
      Value<DateTime> addedAt,
      Value<String?> mime,
      Value<String?> container,
      Value<int?> bitrate,
      Value<bool> isMissing,
      Value<bool> isNew,
    });
typedef $$MediaItemsTableUpdateCompanionBuilder =
    MediaItemsCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<String> uri,
      Value<String> fileName,
      Value<int?> folderId,
      Value<String> type,
      Value<int> size,
      Value<int> durationMs,
      Value<int> modifiedAt,
      Value<DateTime> addedAt,
      Value<String?> mime,
      Value<String?> container,
      Value<int?> bitrate,
      Value<bool> isMissing,
      Value<bool> isNew,
    });

final class $$MediaItemsTableReferences
    extends BaseReferences<_$LibraryDatabase, $MediaItemsTable, MediaItemRow> {
  $$MediaItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FoldersTable _folderIdTable(_$LibraryDatabase db) => db.folders
      .createAlias($_aliasNameGenerator(db.mediaItems.folderId, db.folders.id));

  $$FoldersTableProcessedTableManager? get folderId {
    final $_column = $_itemColumn<int>('folder_id');
    if ($_column == null) return null;
    final manager = $$FoldersTableTableManager(
      $_db,
      $_db.folders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_folderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MediaTracksTable, List<MediaTrackRow>>
  _mediaTracksRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.mediaTracks,
    aliasName: $_aliasNameGenerator(db.mediaItems.id, db.mediaTracks.mediaId),
  );

  $$MediaTracksTableProcessedTableManager get mediaTracksRefs {
    final manager = $$MediaTracksTableTableManager(
      $_db,
      $_db.mediaTracks,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_mediaTracksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SubtitleFilesTable, List<SubtitleFileRow>>
  _subtitleFilesRefsTable(_$LibraryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.subtitleFiles,
        aliasName: $_aliasNameGenerator(
          db.mediaItems.id,
          db.subtitleFiles.mediaId,
        ),
      );

  $$SubtitleFilesTableProcessedTableManager get subtitleFilesRefs {
    final manager = $$SubtitleFilesTableTableManager(
      $_db,
      $_db.subtitleFiles,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_subtitleFilesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SceneMarkersTable, List<SceneMarkerRow>>
  _sceneMarkersRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.sceneMarkers,
    aliasName: $_aliasNameGenerator(db.mediaItems.id, db.sceneMarkers.mediaId),
  );

  $$SceneMarkersTableProcessedTableManager get sceneMarkersRefs {
    final manager = $$SceneMarkersTableTableManager(
      $_db,
      $_db.sceneMarkers,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sceneMarkersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ThumbnailsTable, List<ThumbnailRow>>
  _thumbnailsRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.thumbnails,
    aliasName: $_aliasNameGenerator(db.mediaItems.id, db.thumbnails.mediaId),
  );

  $$ThumbnailsTableProcessedTableManager get thumbnailsRefs {
    final manager = $$ThumbnailsTableTableManager(
      $_db,
      $_db.thumbnails,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_thumbnailsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongsTable, List<SongRow>> _songsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.songs,
    aliasName: $_aliasNameGenerator(db.mediaItems.id, db.songs.mediaId),
  );

  $$SongsTableProcessedTableManager get songsRefs {
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MediaItemsTableFilterComposer
    extends Composer<_$LibraryDatabase, $MediaItemsTable> {
  $$MediaItemsTableFilterComposer({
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

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get size => $composableBuilder(
    column: $table.size,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get container => $composableBuilder(
    column: $table.container,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bitrate => $composableBuilder(
    column: $table.bitrate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isNew => $composableBuilder(
    column: $table.isNew,
    builder: (column) => ColumnFilters(column),
  );

  $$FoldersTableFilterComposer get folderId {
    final $$FoldersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableFilterComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> mediaTracksRefs(
    Expression<bool> Function($$MediaTracksTableFilterComposer f) f,
  ) {
    final $$MediaTracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mediaTracks,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaTracksTableFilterComposer(
            $db: $db,
            $table: $db.mediaTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> subtitleFilesRefs(
    Expression<bool> Function($$SubtitleFilesTableFilterComposer f) f,
  ) {
    final $$SubtitleFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtitleFiles,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleFilesTableFilterComposer(
            $db: $db,
            $table: $db.subtitleFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sceneMarkersRefs(
    Expression<bool> Function($$SceneMarkersTableFilterComposer f) f,
  ) {
    final $$SceneMarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sceneMarkers,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SceneMarkersTableFilterComposer(
            $db: $db,
            $table: $db.sceneMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> thumbnailsRefs(
    Expression<bool> Function($$ThumbnailsTableFilterComposer f) f,
  ) {
    final $$ThumbnailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.thumbnails,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThumbnailsTableFilterComposer(
            $db: $db,
            $table: $db.thumbnails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songsRefs(
    Expression<bool> Function($$SongsTableFilterComposer f) f,
  ) {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaItemsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $MediaItemsTable> {
  $$MediaItemsTableOrderingComposer({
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

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get size => $composableBuilder(
    column: $table.size,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get container => $composableBuilder(
    column: $table.container,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bitrate => $composableBuilder(
    column: $table.bitrate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isNew => $composableBuilder(
    column: $table.isNew,
    builder: (column) => ColumnOrderings(column),
  );

  $$FoldersTableOrderingComposer get folderId {
    final $$FoldersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableOrderingComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MediaItemsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $MediaItemsTable> {
  $$MediaItemsTableAnnotationComposer({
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

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<String> get container =>
      $composableBuilder(column: $table.container, builder: (column) => column);

  GeneratedColumn<int> get bitrate =>
      $composableBuilder(column: $table.bitrate, builder: (column) => column);

  GeneratedColumn<bool> get isMissing =>
      $composableBuilder(column: $table.isMissing, builder: (column) => column);

  GeneratedColumn<bool> get isNew =>
      $composableBuilder(column: $table.isNew, builder: (column) => column);

  $$FoldersTableAnnotationComposer get folderId {
    final $$FoldersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableAnnotationComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> mediaTracksRefs<T extends Object>(
    Expression<T> Function($$MediaTracksTableAnnotationComposer a) f,
  ) {
    final $$MediaTracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mediaTracks,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaTracksTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> subtitleFilesRefs<T extends Object>(
    Expression<T> Function($$SubtitleFilesTableAnnotationComposer a) f,
  ) {
    final $$SubtitleFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtitleFiles,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.subtitleFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sceneMarkersRefs<T extends Object>(
    Expression<T> Function($$SceneMarkersTableAnnotationComposer a) f,
  ) {
    final $$SceneMarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sceneMarkers,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SceneMarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.sceneMarkers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> thumbnailsRefs<T extends Object>(
    Expression<T> Function($$ThumbnailsTableAnnotationComposer a) f,
  ) {
    final $$ThumbnailsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.thumbnails,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThumbnailsTableAnnotationComposer(
            $db: $db,
            $table: $db.thumbnails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songsRefs<T extends Object>(
    Expression<T> Function($$SongsTableAnnotationComposer a) f,
  ) {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaItemsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $MediaItemsTable,
          MediaItemRow,
          $$MediaItemsTableFilterComposer,
          $$MediaItemsTableOrderingComposer,
          $$MediaItemsTableAnnotationComposer,
          $$MediaItemsTableCreateCompanionBuilder,
          $$MediaItemsTableUpdateCompanionBuilder,
          (MediaItemRow, $$MediaItemsTableReferences),
          MediaItemRow,
          PrefetchHooks Function({
            bool folderId,
            bool mediaTracksRefs,
            bool subtitleFilesRefs,
            bool sceneMarkersRefs,
            bool thumbnailsRefs,
            bool songsRefs,
          })
        > {
  $$MediaItemsTableTableManager(_$LibraryDatabase db, $MediaItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int?> folderId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> modifiedAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> container = const Value.absent(),
                Value<int?> bitrate = const Value.absent(),
                Value<bool> isMissing = const Value.absent(),
                Value<bool> isNew = const Value.absent(),
              }) => MediaItemsCompanion(
                id: id,
                mediaKey: mediaKey,
                uri: uri,
                fileName: fileName,
                folderId: folderId,
                type: type,
                size: size,
                durationMs: durationMs,
                modifiedAt: modifiedAt,
                addedAt: addedAt,
                mime: mime,
                container: container,
                bitrate: bitrate,
                isMissing: isMissing,
                isNew: isNew,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required String uri,
                required String fileName,
                Value<int?> folderId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> modifiedAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<String?> container = const Value.absent(),
                Value<int?> bitrate = const Value.absent(),
                Value<bool> isMissing = const Value.absent(),
                Value<bool> isNew = const Value.absent(),
              }) => MediaItemsCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                uri: uri,
                fileName: fileName,
                folderId: folderId,
                type: type,
                size: size,
                durationMs: durationMs,
                modifiedAt: modifiedAt,
                addedAt: addedAt,
                mime: mime,
                container: container,
                bitrate: bitrate,
                isMissing: isMissing,
                isNew: isNew,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MediaItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                folderId = false,
                mediaTracksRefs = false,
                subtitleFilesRefs = false,
                sceneMarkersRefs = false,
                thumbnailsRefs = false,
                songsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (mediaTracksRefs) db.mediaTracks,
                    if (subtitleFilesRefs) db.subtitleFiles,
                    if (sceneMarkersRefs) db.sceneMarkers,
                    if (thumbnailsRefs) db.thumbnails,
                    if (songsRefs) db.songs,
                  ],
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
                        if (folderId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.folderId,
                                    referencedTable: $$MediaItemsTableReferences
                                        ._folderIdTable(db),
                                    referencedColumn:
                                        $$MediaItemsTableReferences
                                            ._folderIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (mediaTracksRefs)
                        await $_getPrefetchedData<
                          MediaItemRow,
                          $MediaItemsTable,
                          MediaTrackRow
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._mediaTracksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).mediaTracksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.mediaId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (subtitleFilesRefs)
                        await $_getPrefetchedData<
                          MediaItemRow,
                          $MediaItemsTable,
                          SubtitleFileRow
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._subtitleFilesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).subtitleFilesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.mediaId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (sceneMarkersRefs)
                        await $_getPrefetchedData<
                          MediaItemRow,
                          $MediaItemsTable,
                          SceneMarkerRow
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._sceneMarkersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).sceneMarkersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.mediaId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (thumbnailsRefs)
                        await $_getPrefetchedData<
                          MediaItemRow,
                          $MediaItemsTable,
                          ThumbnailRow
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._thumbnailsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).thumbnailsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.mediaId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (songsRefs)
                        await $_getPrefetchedData<
                          MediaItemRow,
                          $MediaItemsTable,
                          SongRow
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._songsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).songsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.mediaId == item.id,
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

typedef $$MediaItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $MediaItemsTable,
      MediaItemRow,
      $$MediaItemsTableFilterComposer,
      $$MediaItemsTableOrderingComposer,
      $$MediaItemsTableAnnotationComposer,
      $$MediaItemsTableCreateCompanionBuilder,
      $$MediaItemsTableUpdateCompanionBuilder,
      (MediaItemRow, $$MediaItemsTableReferences),
      MediaItemRow,
      PrefetchHooks Function({
        bool folderId,
        bool mediaTracksRefs,
        bool subtitleFilesRefs,
        bool sceneMarkersRefs,
        bool thumbnailsRefs,
        bool songsRefs,
      })
    >;
typedef $$MediaTracksTableCreateCompanionBuilder =
    MediaTracksCompanion Function({
      Value<int> id,
      required int mediaId,
      required String kind,
      Value<String?> codec,
      Value<String?> language,
      Value<int?> width,
      Value<int?> height,
      Value<double?> fps,
      Value<int?> channels,
      Value<int?> sampleRate,
      Value<bool> isExternal,
    });
typedef $$MediaTracksTableUpdateCompanionBuilder =
    MediaTracksCompanion Function({
      Value<int> id,
      Value<int> mediaId,
      Value<String> kind,
      Value<String?> codec,
      Value<String?> language,
      Value<int?> width,
      Value<int?> height,
      Value<double?> fps,
      Value<int?> channels,
      Value<int?> sampleRate,
      Value<bool> isExternal,
    });

final class $$MediaTracksTableReferences
    extends
        BaseReferences<_$LibraryDatabase, $MediaTracksTable, MediaTrackRow> {
  $$MediaTracksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MediaItemsTable _mediaIdTable(_$LibraryDatabase db) =>
      db.mediaItems.createAlias(
        $_aliasNameGenerator(db.mediaTracks.mediaId, db.mediaItems.id),
      );

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MediaTracksTableFilterComposer
    extends Composer<_$LibraryDatabase, $MediaTracksTable> {
  $$MediaTracksTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fps => $composableBuilder(
    column: $table.fps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isExternal => $composableBuilder(
    column: $table.isExternal,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MediaTracksTableOrderingComposer
    extends Composer<_$LibraryDatabase, $MediaTracksTable> {
  $$MediaTracksTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fps => $composableBuilder(
    column: $table.fps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isExternal => $composableBuilder(
    column: $table.isExternal,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MediaTracksTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $MediaTracksTable> {
  $$MediaTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<double> get fps =>
      $composableBuilder(column: $table.fps, builder: (column) => column);

  GeneratedColumn<int> get channels =>
      $composableBuilder(column: $table.channels, builder: (column) => column);

  GeneratedColumn<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isExternal => $composableBuilder(
    column: $table.isExternal,
    builder: (column) => column,
  );

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MediaTracksTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $MediaTracksTable,
          MediaTrackRow,
          $$MediaTracksTableFilterComposer,
          $$MediaTracksTableOrderingComposer,
          $$MediaTracksTableAnnotationComposer,
          $$MediaTracksTableCreateCompanionBuilder,
          $$MediaTracksTableUpdateCompanionBuilder,
          (MediaTrackRow, $$MediaTracksTableReferences),
          MediaTrackRow,
          PrefetchHooks Function({bool mediaId})
        > {
  $$MediaTracksTableTableManager(_$LibraryDatabase db, $MediaTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mediaId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> codec = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<double?> fps = const Value.absent(),
                Value<int?> channels = const Value.absent(),
                Value<int?> sampleRate = const Value.absent(),
                Value<bool> isExternal = const Value.absent(),
              }) => MediaTracksCompanion(
                id: id,
                mediaId: mediaId,
                kind: kind,
                codec: codec,
                language: language,
                width: width,
                height: height,
                fps: fps,
                channels: channels,
                sampleRate: sampleRate,
                isExternal: isExternal,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mediaId,
                required String kind,
                Value<String?> codec = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<double?> fps = const Value.absent(),
                Value<int?> channels = const Value.absent(),
                Value<int?> sampleRate = const Value.absent(),
                Value<bool> isExternal = const Value.absent(),
              }) => MediaTracksCompanion.insert(
                id: id,
                mediaId: mediaId,
                kind: kind,
                codec: codec,
                language: language,
                width: width,
                height: height,
                fps: fps,
                channels: channels,
                sampleRate: sampleRate,
                isExternal: isExternal,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MediaTracksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false}) {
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
                    if (mediaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.mediaId,
                                referencedTable: $$MediaTracksTableReferences
                                    ._mediaIdTable(db),
                                referencedColumn: $$MediaTracksTableReferences
                                    ._mediaIdTable(db)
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

typedef $$MediaTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $MediaTracksTable,
      MediaTrackRow,
      $$MediaTracksTableFilterComposer,
      $$MediaTracksTableOrderingComposer,
      $$MediaTracksTableAnnotationComposer,
      $$MediaTracksTableCreateCompanionBuilder,
      $$MediaTracksTableUpdateCompanionBuilder,
      (MediaTrackRow, $$MediaTracksTableReferences),
      MediaTrackRow,
      PrefetchHooks Function({bool mediaId})
    >;
typedef $$SubtitleFilesTableCreateCompanionBuilder =
    SubtitleFilesCompanion Function({
      Value<int> id,
      required int mediaId,
      required String path,
      Value<String?> format,
      Value<String?> language,
      Value<String?> encoding,
    });
typedef $$SubtitleFilesTableUpdateCompanionBuilder =
    SubtitleFilesCompanion Function({
      Value<int> id,
      Value<int> mediaId,
      Value<String> path,
      Value<String?> format,
      Value<String?> language,
      Value<String?> encoding,
    });

final class $$SubtitleFilesTableReferences
    extends
        BaseReferences<
          _$LibraryDatabase,
          $SubtitleFilesTable,
          SubtitleFileRow
        > {
  $$SubtitleFilesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MediaItemsTable _mediaIdTable(_$LibraryDatabase db) =>
      db.mediaItems.createAlias(
        $_aliasNameGenerator(db.subtitleFiles.mediaId, db.mediaItems.id),
      );

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SubtitleCuesTable, List<SubtitleCueRow>>
  _subtitleCuesRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.subtitleCues,
    aliasName: $_aliasNameGenerator(
      db.subtitleFiles.id,
      db.subtitleCues.subtitleFileId,
    ),
  );

  $$SubtitleCuesTableProcessedTableManager get subtitleCuesRefs {
    final manager = $$SubtitleCuesTableTableManager(
      $_db,
      $_db.subtitleCues,
    ).filter((f) => f.subtitleFileId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_subtitleCuesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SubtitleFilesTableFilterComposer
    extends Composer<_$LibraryDatabase, $SubtitleFilesTable> {
  $$SubtitleFilesTableFilterComposer({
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

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encoding => $composableBuilder(
    column: $table.encoding,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> subtitleCuesRefs(
    Expression<bool> Function($$SubtitleCuesTableFilterComposer f) f,
  ) {
    final $$SubtitleCuesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtitleCues,
      getReferencedColumn: (t) => t.subtitleFileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleCuesTableFilterComposer(
            $db: $db,
            $table: $db.subtitleCues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SubtitleFilesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SubtitleFilesTable> {
  $$SubtitleFilesTableOrderingComposer({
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

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encoding => $composableBuilder(
    column: $table.encoding,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubtitleFilesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SubtitleFilesTable> {
  $$SubtitleFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get encoding =>
      $composableBuilder(column: $table.encoding, builder: (column) => column);

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> subtitleCuesRefs<T extends Object>(
    Expression<T> Function($$SubtitleCuesTableAnnotationComposer a) f,
  ) {
    final $$SubtitleCuesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subtitleCues,
      getReferencedColumn: (t) => t.subtitleFileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleCuesTableAnnotationComposer(
            $db: $db,
            $table: $db.subtitleCues,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SubtitleFilesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SubtitleFilesTable,
          SubtitleFileRow,
          $$SubtitleFilesTableFilterComposer,
          $$SubtitleFilesTableOrderingComposer,
          $$SubtitleFilesTableAnnotationComposer,
          $$SubtitleFilesTableCreateCompanionBuilder,
          $$SubtitleFilesTableUpdateCompanionBuilder,
          (SubtitleFileRow, $$SubtitleFilesTableReferences),
          SubtitleFileRow,
          PrefetchHooks Function({bool mediaId, bool subtitleCuesRefs})
        > {
  $$SubtitleFilesTableTableManager(
    _$LibraryDatabase db,
    $SubtitleFilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubtitleFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubtitleFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubtitleFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mediaId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String?> format = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> encoding = const Value.absent(),
              }) => SubtitleFilesCompanion(
                id: id,
                mediaId: mediaId,
                path: path,
                format: format,
                language: language,
                encoding: encoding,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mediaId,
                required String path,
                Value<String?> format = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String?> encoding = const Value.absent(),
              }) => SubtitleFilesCompanion.insert(
                id: id,
                mediaId: mediaId,
                path: path,
                format: format,
                language: language,
                encoding: encoding,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SubtitleFilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false, subtitleCuesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (subtitleCuesRefs) db.subtitleCues],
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
                    if (mediaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.mediaId,
                                referencedTable: $$SubtitleFilesTableReferences
                                    ._mediaIdTable(db),
                                referencedColumn: $$SubtitleFilesTableReferences
                                    ._mediaIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (subtitleCuesRefs)
                    await $_getPrefetchedData<
                      SubtitleFileRow,
                      $SubtitleFilesTable,
                      SubtitleCueRow
                    >(
                      currentTable: table,
                      referencedTable: $$SubtitleFilesTableReferences
                          ._subtitleCuesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SubtitleFilesTableReferences(
                            db,
                            table,
                            p0,
                          ).subtitleCuesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.subtitleFileId == item.id,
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

typedef $$SubtitleFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SubtitleFilesTable,
      SubtitleFileRow,
      $$SubtitleFilesTableFilterComposer,
      $$SubtitleFilesTableOrderingComposer,
      $$SubtitleFilesTableAnnotationComposer,
      $$SubtitleFilesTableCreateCompanionBuilder,
      $$SubtitleFilesTableUpdateCompanionBuilder,
      (SubtitleFileRow, $$SubtitleFilesTableReferences),
      SubtitleFileRow,
      PrefetchHooks Function({bool mediaId, bool subtitleCuesRefs})
    >;
typedef $$SubtitleCuesTableCreateCompanionBuilder =
    SubtitleCuesCompanion Function({
      Value<int> id,
      required int subtitleFileId,
      required int startMs,
      required int endMs,
      required String cueText,
    });
typedef $$SubtitleCuesTableUpdateCompanionBuilder =
    SubtitleCuesCompanion Function({
      Value<int> id,
      Value<int> subtitleFileId,
      Value<int> startMs,
      Value<int> endMs,
      Value<String> cueText,
    });

final class $$SubtitleCuesTableReferences
    extends
        BaseReferences<_$LibraryDatabase, $SubtitleCuesTable, SubtitleCueRow> {
  $$SubtitleCuesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SubtitleFilesTable _subtitleFileIdTable(_$LibraryDatabase db) =>
      db.subtitleFiles.createAlias(
        $_aliasNameGenerator(
          db.subtitleCues.subtitleFileId,
          db.subtitleFiles.id,
        ),
      );

  $$SubtitleFilesTableProcessedTableManager get subtitleFileId {
    final $_column = $_itemColumn<int>('subtitle_file_id')!;

    final manager = $$SubtitleFilesTableTableManager(
      $_db,
      $_db.subtitleFiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_subtitleFileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SubtitleCuesTableFilterComposer
    extends Composer<_$LibraryDatabase, $SubtitleCuesTable> {
  $$SubtitleCuesTableFilterComposer({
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

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cueText => $composableBuilder(
    column: $table.cueText,
    builder: (column) => ColumnFilters(column),
  );

  $$SubtitleFilesTableFilterComposer get subtitleFileId {
    final $$SubtitleFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subtitleFileId,
      referencedTable: $db.subtitleFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleFilesTableFilterComposer(
            $db: $db,
            $table: $db.subtitleFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubtitleCuesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SubtitleCuesTable> {
  $$SubtitleCuesTableOrderingComposer({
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

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cueText => $composableBuilder(
    column: $table.cueText,
    builder: (column) => ColumnOrderings(column),
  );

  $$SubtitleFilesTableOrderingComposer get subtitleFileId {
    final $$SubtitleFilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subtitleFileId,
      referencedTable: $db.subtitleFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleFilesTableOrderingComposer(
            $db: $db,
            $table: $db.subtitleFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubtitleCuesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SubtitleCuesTable> {
  $$SubtitleCuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get cueText =>
      $composableBuilder(column: $table.cueText, builder: (column) => column);

  $$SubtitleFilesTableAnnotationComposer get subtitleFileId {
    final $$SubtitleFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.subtitleFileId,
      referencedTable: $db.subtitleFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubtitleFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.subtitleFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubtitleCuesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SubtitleCuesTable,
          SubtitleCueRow,
          $$SubtitleCuesTableFilterComposer,
          $$SubtitleCuesTableOrderingComposer,
          $$SubtitleCuesTableAnnotationComposer,
          $$SubtitleCuesTableCreateCompanionBuilder,
          $$SubtitleCuesTableUpdateCompanionBuilder,
          (SubtitleCueRow, $$SubtitleCuesTableReferences),
          SubtitleCueRow,
          PrefetchHooks Function({bool subtitleFileId})
        > {
  $$SubtitleCuesTableTableManager(
    _$LibraryDatabase db,
    $SubtitleCuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubtitleCuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubtitleCuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubtitleCuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> subtitleFileId = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<String> cueText = const Value.absent(),
              }) => SubtitleCuesCompanion(
                id: id,
                subtitleFileId: subtitleFileId,
                startMs: startMs,
                endMs: endMs,
                cueText: cueText,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int subtitleFileId,
                required int startMs,
                required int endMs,
                required String cueText,
              }) => SubtitleCuesCompanion.insert(
                id: id,
                subtitleFileId: subtitleFileId,
                startMs: startMs,
                endMs: endMs,
                cueText: cueText,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SubtitleCuesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({subtitleFileId = false}) {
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
                    if (subtitleFileId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.subtitleFileId,
                                referencedTable: $$SubtitleCuesTableReferences
                                    ._subtitleFileIdTable(db),
                                referencedColumn: $$SubtitleCuesTableReferences
                                    ._subtitleFileIdTable(db)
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

typedef $$SubtitleCuesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SubtitleCuesTable,
      SubtitleCueRow,
      $$SubtitleCuesTableFilterComposer,
      $$SubtitleCuesTableOrderingComposer,
      $$SubtitleCuesTableAnnotationComposer,
      $$SubtitleCuesTableCreateCompanionBuilder,
      $$SubtitleCuesTableUpdateCompanionBuilder,
      (SubtitleCueRow, $$SubtitleCuesTableReferences),
      SubtitleCueRow,
      PrefetchHooks Function({bool subtitleFileId})
    >;
typedef $$SceneMarkersTableCreateCompanionBuilder =
    SceneMarkersCompanion Function({
      Value<int> id,
      required int mediaId,
      required int startMs,
      Value<int?> endMs,
      Value<String?> title,
      Value<String> source,
      Value<String?> thumbnailPath,
    });
typedef $$SceneMarkersTableUpdateCompanionBuilder =
    SceneMarkersCompanion Function({
      Value<int> id,
      Value<int> mediaId,
      Value<int> startMs,
      Value<int?> endMs,
      Value<String?> title,
      Value<String> source,
      Value<String?> thumbnailPath,
    });

final class $$SceneMarkersTableReferences
    extends
        BaseReferences<_$LibraryDatabase, $SceneMarkersTable, SceneMarkerRow> {
  $$SceneMarkersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MediaItemsTable _mediaIdTable(_$LibraryDatabase db) =>
      db.mediaItems.createAlias(
        $_aliasNameGenerator(db.sceneMarkers.mediaId, db.mediaItems.id),
      );

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SceneMarkersTableFilterComposer
    extends Composer<_$LibraryDatabase, $SceneMarkersTable> {
  $$SceneMarkersTableFilterComposer({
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

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SceneMarkersTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SceneMarkersTable> {
  $$SceneMarkersTableOrderingComposer({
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

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SceneMarkersTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SceneMarkersTable> {
  $$SceneMarkersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SceneMarkersTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SceneMarkersTable,
          SceneMarkerRow,
          $$SceneMarkersTableFilterComposer,
          $$SceneMarkersTableOrderingComposer,
          $$SceneMarkersTableAnnotationComposer,
          $$SceneMarkersTableCreateCompanionBuilder,
          $$SceneMarkersTableUpdateCompanionBuilder,
          (SceneMarkerRow, $$SceneMarkersTableReferences),
          SceneMarkerRow,
          PrefetchHooks Function({bool mediaId})
        > {
  $$SceneMarkersTableTableManager(
    _$LibraryDatabase db,
    $SceneMarkersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SceneMarkersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SceneMarkersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SceneMarkersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mediaId = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int?> endMs = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
              }) => SceneMarkersCompanion(
                id: id,
                mediaId: mediaId,
                startMs: startMs,
                endMs: endMs,
                title: title,
                source: source,
                thumbnailPath: thumbnailPath,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mediaId,
                required int startMs,
                Value<int?> endMs = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
              }) => SceneMarkersCompanion.insert(
                id: id,
                mediaId: mediaId,
                startMs: startMs,
                endMs: endMs,
                title: title,
                source: source,
                thumbnailPath: thumbnailPath,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SceneMarkersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false}) {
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
                    if (mediaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.mediaId,
                                referencedTable: $$SceneMarkersTableReferences
                                    ._mediaIdTable(db),
                                referencedColumn: $$SceneMarkersTableReferences
                                    ._mediaIdTable(db)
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

typedef $$SceneMarkersTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SceneMarkersTable,
      SceneMarkerRow,
      $$SceneMarkersTableFilterComposer,
      $$SceneMarkersTableOrderingComposer,
      $$SceneMarkersTableAnnotationComposer,
      $$SceneMarkersTableCreateCompanionBuilder,
      $$SceneMarkersTableUpdateCompanionBuilder,
      (SceneMarkerRow, $$SceneMarkersTableReferences),
      SceneMarkerRow,
      PrefetchHooks Function({bool mediaId})
    >;
typedef $$ThumbnailsTableCreateCompanionBuilder =
    ThumbnailsCompanion Function({
      required int mediaId,
      required String kind,
      required String path,
      Value<DateTime> generatedAt,
      Value<int> rowid,
    });
typedef $$ThumbnailsTableUpdateCompanionBuilder =
    ThumbnailsCompanion Function({
      Value<int> mediaId,
      Value<String> kind,
      Value<String> path,
      Value<DateTime> generatedAt,
      Value<int> rowid,
    });

final class $$ThumbnailsTableReferences
    extends BaseReferences<_$LibraryDatabase, $ThumbnailsTable, ThumbnailRow> {
  $$ThumbnailsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MediaItemsTable _mediaIdTable(_$LibraryDatabase db) =>
      db.mediaItems.createAlias(
        $_aliasNameGenerator(db.thumbnails.mediaId, db.mediaItems.id),
      );

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ThumbnailsTableFilterComposer
    extends Composer<_$LibraryDatabase, $ThumbnailsTable> {
  $$ThumbnailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThumbnailsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ThumbnailsTable> {
  $$ThumbnailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThumbnailsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ThumbnailsTable> {
  $$ThumbnailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => column,
  );

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThumbnailsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ThumbnailsTable,
          ThumbnailRow,
          $$ThumbnailsTableFilterComposer,
          $$ThumbnailsTableOrderingComposer,
          $$ThumbnailsTableAnnotationComposer,
          $$ThumbnailsTableCreateCompanionBuilder,
          $$ThumbnailsTableUpdateCompanionBuilder,
          (ThumbnailRow, $$ThumbnailsTableReferences),
          ThumbnailRow,
          PrefetchHooks Function({bool mediaId})
        > {
  $$ThumbnailsTableTableManager(_$LibraryDatabase db, $ThumbnailsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThumbnailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThumbnailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThumbnailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<DateTime> generatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThumbnailsCompanion(
                mediaId: mediaId,
                kind: kind,
                path: path,
                generatedAt: generatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int mediaId,
                required String kind,
                required String path,
                Value<DateTime> generatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThumbnailsCompanion.insert(
                mediaId: mediaId,
                kind: kind,
                path: path,
                generatedAt: generatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ThumbnailsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false}) {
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
                    if (mediaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.mediaId,
                                referencedTable: $$ThumbnailsTableReferences
                                    ._mediaIdTable(db),
                                referencedColumn: $$ThumbnailsTableReferences
                                    ._mediaIdTable(db)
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

typedef $$ThumbnailsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ThumbnailsTable,
      ThumbnailRow,
      $$ThumbnailsTableFilterComposer,
      $$ThumbnailsTableOrderingComposer,
      $$ThumbnailsTableAnnotationComposer,
      $$ThumbnailsTableCreateCompanionBuilder,
      $$ThumbnailsTableUpdateCompanionBuilder,
      (ThumbnailRow, $$ThumbnailsTableReferences),
      ThumbnailRow,
      PrefetchHooks Function({bool mediaId})
    >;
typedef $$ArtistsTableCreateCompanionBuilder =
    ArtistsCompanion Function({Value<int> id, required String name});
typedef $$ArtistsTableUpdateCompanionBuilder =
    ArtistsCompanion Function({Value<int> id, Value<String> name});

final class $$ArtistsTableReferences
    extends BaseReferences<_$LibraryDatabase, $ArtistsTable, ArtistRow> {
  $$ArtistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AlbumsTable, List<AlbumRow>> _albumsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.albums,
    aliasName: $_aliasNameGenerator(db.artists.id, db.albums.artistId),
  );

  $$AlbumsTableProcessedTableManager get albumsRefs {
    final manager = $$AlbumsTableTableManager(
      $_db,
      $_db.albums,
    ).filter((f) => f.artistId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_albumsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongsTable, List<SongRow>> _songsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.songs,
    aliasName: $_aliasNameGenerator(db.artists.id, db.songs.artistId),
  );

  $$SongsTableProcessedTableManager get songsRefs {
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.artistId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ArtistsTableFilterComposer
    extends Composer<_$LibraryDatabase, $ArtistsTable> {
  $$ArtistsTableFilterComposer({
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

  Expression<bool> albumsRefs(
    Expression<bool> Function($$AlbumsTableFilterComposer f) f,
  ) {
    final $$AlbumsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.albums,
      getReferencedColumn: (t) => t.artistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlbumsTableFilterComposer(
            $db: $db,
            $table: $db.albums,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songsRefs(
    Expression<bool> Function($$SongsTableFilterComposer f) f,
  ) {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.artistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArtistsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ArtistsTable> {
  $$ArtistsTableOrderingComposer({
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
}

class $$ArtistsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ArtistsTable> {
  $$ArtistsTableAnnotationComposer({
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

  Expression<T> albumsRefs<T extends Object>(
    Expression<T> Function($$AlbumsTableAnnotationComposer a) f,
  ) {
    final $$AlbumsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.albums,
      getReferencedColumn: (t) => t.artistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlbumsTableAnnotationComposer(
            $db: $db,
            $table: $db.albums,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songsRefs<T extends Object>(
    Expression<T> Function($$SongsTableAnnotationComposer a) f,
  ) {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.artistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArtistsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ArtistsTable,
          ArtistRow,
          $$ArtistsTableFilterComposer,
          $$ArtistsTableOrderingComposer,
          $$ArtistsTableAnnotationComposer,
          $$ArtistsTableCreateCompanionBuilder,
          $$ArtistsTableUpdateCompanionBuilder,
          (ArtistRow, $$ArtistsTableReferences),
          ArtistRow,
          PrefetchHooks Function({bool albumsRefs, bool songsRefs})
        > {
  $$ArtistsTableTableManager(_$LibraryDatabase db, $ArtistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArtistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArtistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArtistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
              }) => ArtistsCompanion(id: id, name: name),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required String name}) =>
                  ArtistsCompanion.insert(id: id, name: name),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ArtistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({albumsRefs = false, songsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (albumsRefs) db.albums,
                if (songsRefs) db.songs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (albumsRefs)
                    await $_getPrefetchedData<
                      ArtistRow,
                      $ArtistsTable,
                      AlbumRow
                    >(
                      currentTable: table,
                      referencedTable: $$ArtistsTableReferences
                          ._albumsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ArtistsTableReferences(db, table, p0).albumsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.artistId == item.id),
                      typedResults: items,
                    ),
                  if (songsRefs)
                    await $_getPrefetchedData<
                      ArtistRow,
                      $ArtistsTable,
                      SongRow
                    >(
                      currentTable: table,
                      referencedTable: $$ArtistsTableReferences._songsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$ArtistsTableReferences(db, table, p0).songsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.artistId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ArtistsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ArtistsTable,
      ArtistRow,
      $$ArtistsTableFilterComposer,
      $$ArtistsTableOrderingComposer,
      $$ArtistsTableAnnotationComposer,
      $$ArtistsTableCreateCompanionBuilder,
      $$ArtistsTableUpdateCompanionBuilder,
      (ArtistRow, $$ArtistsTableReferences),
      ArtistRow,
      PrefetchHooks Function({bool albumsRefs, bool songsRefs})
    >;
typedef $$GenresTableCreateCompanionBuilder =
    GenresCompanion Function({Value<int> id, required String name});
typedef $$GenresTableUpdateCompanionBuilder =
    GenresCompanion Function({Value<int> id, Value<String> name});

final class $$GenresTableReferences
    extends BaseReferences<_$LibraryDatabase, $GenresTable, GenreRow> {
  $$GenresTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SongsTable, List<SongRow>> _songsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.songs,
    aliasName: $_aliasNameGenerator(db.genres.id, db.songs.genreId),
  );

  $$SongsTableProcessedTableManager get songsRefs {
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.genreId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GenresTableFilterComposer
    extends Composer<_$LibraryDatabase, $GenresTable> {
  $$GenresTableFilterComposer({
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

  Expression<bool> songsRefs(
    Expression<bool> Function($$SongsTableFilterComposer f) f,
  ) {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.genreId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableOrderingComposer
    extends Composer<_$LibraryDatabase, $GenresTable> {
  $$GenresTableOrderingComposer({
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
}

class $$GenresTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $GenresTable> {
  $$GenresTableAnnotationComposer({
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

  Expression<T> songsRefs<T extends Object>(
    Expression<T> Function($$SongsTableAnnotationComposer a) f,
  ) {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.genreId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GenresTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $GenresTable,
          GenreRow,
          $$GenresTableFilterComposer,
          $$GenresTableOrderingComposer,
          $$GenresTableAnnotationComposer,
          $$GenresTableCreateCompanionBuilder,
          $$GenresTableUpdateCompanionBuilder,
          (GenreRow, $$GenresTableReferences),
          GenreRow,
          PrefetchHooks Function({bool songsRefs})
        > {
  $$GenresTableTableManager(_$LibraryDatabase db, $GenresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GenresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GenresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GenresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
              }) => GenresCompanion(id: id, name: name),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required String name}) =>
                  GenresCompanion.insert(id: id, name: name),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$GenresTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({songsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (songsRefs) db.songs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (songsRefs)
                    await $_getPrefetchedData<GenreRow, $GenresTable, SongRow>(
                      currentTable: table,
                      referencedTable: $$GenresTableReferences._songsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$GenresTableReferences(db, table, p0).songsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.genreId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$GenresTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $GenresTable,
      GenreRow,
      $$GenresTableFilterComposer,
      $$GenresTableOrderingComposer,
      $$GenresTableAnnotationComposer,
      $$GenresTableCreateCompanionBuilder,
      $$GenresTableUpdateCompanionBuilder,
      (GenreRow, $$GenresTableReferences),
      GenreRow,
      PrefetchHooks Function({bool songsRefs})
    >;
typedef $$AlbumsTableCreateCompanionBuilder =
    AlbumsCompanion Function({
      Value<int> id,
      required String title,
      Value<int?> artistId,
      Value<int?> year,
      Value<String?> artworkPath,
    });
typedef $$AlbumsTableUpdateCompanionBuilder =
    AlbumsCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<int?> artistId,
      Value<int?> year,
      Value<String?> artworkPath,
    });

final class $$AlbumsTableReferences
    extends BaseReferences<_$LibraryDatabase, $AlbumsTable, AlbumRow> {
  $$AlbumsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ArtistsTable _artistIdTable(_$LibraryDatabase db) => db.artists
      .createAlias($_aliasNameGenerator(db.albums.artistId, db.artists.id));

  $$ArtistsTableProcessedTableManager? get artistId {
    final $_column = $_itemColumn<int>('artist_id');
    if ($_column == null) return null;
    final manager = $$ArtistsTableTableManager(
      $_db,
      $_db.artists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_artistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SongsTable, List<SongRow>> _songsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.songs,
    aliasName: $_aliasNameGenerator(db.albums.id, db.songs.albumId),
  );

  $$SongsTableProcessedTableManager get songsRefs {
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.albumId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AlbumsTableFilterComposer
    extends Composer<_$LibraryDatabase, $AlbumsTable> {
  $$AlbumsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => ColumnFilters(column),
  );

  $$ArtistsTableFilterComposer get artistId {
    final $$ArtistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableFilterComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> songsRefs(
    Expression<bool> Function($$SongsTableFilterComposer f) f,
  ) {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.albumId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AlbumsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $AlbumsTable> {
  $$AlbumsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => ColumnOrderings(column),
  );

  $$ArtistsTableOrderingComposer get artistId {
    final $$ArtistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableOrderingComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AlbumsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $AlbumsTable> {
  $$AlbumsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => column,
  );

  $$ArtistsTableAnnotationComposer get artistId {
    final $$ArtistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableAnnotationComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> songsRefs<T extends Object>(
    Expression<T> Function($$SongsTableAnnotationComposer a) f,
  ) {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.albumId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AlbumsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $AlbumsTable,
          AlbumRow,
          $$AlbumsTableFilterComposer,
          $$AlbumsTableOrderingComposer,
          $$AlbumsTableAnnotationComposer,
          $$AlbumsTableCreateCompanionBuilder,
          $$AlbumsTableUpdateCompanionBuilder,
          (AlbumRow, $$AlbumsTableReferences),
          AlbumRow,
          PrefetchHooks Function({bool artistId, bool songsRefs})
        > {
  $$AlbumsTableTableManager(_$LibraryDatabase db, $AlbumsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlbumsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlbumsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlbumsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int?> artistId = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> artworkPath = const Value.absent(),
              }) => AlbumsCompanion(
                id: id,
                title: title,
                artistId: artistId,
                year: year,
                artworkPath: artworkPath,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<int?> artistId = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> artworkPath = const Value.absent(),
              }) => AlbumsCompanion.insert(
                id: id,
                title: title,
                artistId: artistId,
                year: year,
                artworkPath: artworkPath,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$AlbumsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({artistId = false, songsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (songsRefs) db.songs],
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
                    if (artistId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.artistId,
                                referencedTable: $$AlbumsTableReferences
                                    ._artistIdTable(db),
                                referencedColumn: $$AlbumsTableReferences
                                    ._artistIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (songsRefs)
                    await $_getPrefetchedData<AlbumRow, $AlbumsTable, SongRow>(
                      currentTable: table,
                      referencedTable: $$AlbumsTableReferences._songsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$AlbumsTableReferences(db, table, p0).songsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.albumId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AlbumsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $AlbumsTable,
      AlbumRow,
      $$AlbumsTableFilterComposer,
      $$AlbumsTableOrderingComposer,
      $$AlbumsTableAnnotationComposer,
      $$AlbumsTableCreateCompanionBuilder,
      $$AlbumsTableUpdateCompanionBuilder,
      (AlbumRow, $$AlbumsTableReferences),
      AlbumRow,
      PrefetchHooks Function({bool artistId, bool songsRefs})
    >;
typedef $$SongsTableCreateCompanionBuilder =
    SongsCompanion Function({
      Value<int> mediaId,
      Value<String?> title,
      Value<int?> albumId,
      Value<int?> artistId,
      Value<int?> genreId,
      Value<int?> trackNo,
      Value<int?> discNo,
      Value<int?> year,
      Value<String?> artworkPath,
      Value<String?> lyricsPath,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    SongsCompanion Function({
      Value<int> mediaId,
      Value<String?> title,
      Value<int?> albumId,
      Value<int?> artistId,
      Value<int?> genreId,
      Value<int?> trackNo,
      Value<int?> discNo,
      Value<int?> year,
      Value<String?> artworkPath,
      Value<String?> lyricsPath,
    });

final class $$SongsTableReferences
    extends BaseReferences<_$LibraryDatabase, $SongsTable, SongRow> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MediaItemsTable _mediaIdTable(_$LibraryDatabase db) => db.mediaItems
      .createAlias($_aliasNameGenerator(db.songs.mediaId, db.mediaItems.id));

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<int>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AlbumsTable _albumIdTable(_$LibraryDatabase db) => db.albums
      .createAlias($_aliasNameGenerator(db.songs.albumId, db.albums.id));

  $$AlbumsTableProcessedTableManager? get albumId {
    final $_column = $_itemColumn<int>('album_id');
    if ($_column == null) return null;
    final manager = $$AlbumsTableTableManager(
      $_db,
      $_db.albums,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_albumIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ArtistsTable _artistIdTable(_$LibraryDatabase db) => db.artists
      .createAlias($_aliasNameGenerator(db.songs.artistId, db.artists.id));

  $$ArtistsTableProcessedTableManager? get artistId {
    final $_column = $_itemColumn<int>('artist_id');
    if ($_column == null) return null;
    final manager = $$ArtistsTableTableManager(
      $_db,
      $_db.artists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_artistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GenresTable _genreIdTable(_$LibraryDatabase db) => db.genres
      .createAlias($_aliasNameGenerator(db.songs.genreId, db.genres.id));

  $$GenresTableProcessedTableManager? get genreId {
    final $_column = $_itemColumn<int>('genre_id');
    if ($_column == null) return null;
    final manager = $$GenresTableTableManager(
      $_db,
      $_db.genres,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_genreIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongsTableFilterComposer
    extends Composer<_$LibraryDatabase, $SongsTable> {
  $$SongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackNo => $composableBuilder(
    column: $table.trackNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discNo => $composableBuilder(
    column: $table.discNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lyricsPath => $composableBuilder(
    column: $table.lyricsPath,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AlbumsTableFilterComposer get albumId {
    final $$AlbumsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.albumId,
      referencedTable: $db.albums,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlbumsTableFilterComposer(
            $db: $db,
            $table: $db.albums,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableFilterComposer get artistId {
    final $$ArtistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableFilterComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableFilterComposer get genreId {
    final $$GenresTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GenresTableFilterComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SongsTable> {
  $$SongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackNo => $composableBuilder(
    column: $table.trackNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discNo => $composableBuilder(
    column: $table.discNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lyricsPath => $composableBuilder(
    column: $table.lyricsPath,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AlbumsTableOrderingComposer get albumId {
    final $$AlbumsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.albumId,
      referencedTable: $db.albums,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlbumsTableOrderingComposer(
            $db: $db,
            $table: $db.albums,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableOrderingComposer get artistId {
    final $$ArtistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableOrderingComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableOrderingComposer get genreId {
    final $$GenresTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GenresTableOrderingComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get trackNo =>
      $composableBuilder(column: $table.trackNo, builder: (column) => column);

  GeneratedColumn<int> get discNo =>
      $composableBuilder(column: $table.discNo, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get artworkPath => $composableBuilder(
    column: $table.artworkPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lyricsPath => $composableBuilder(
    column: $table.lyricsPath,
    builder: (column) => column,
  );

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AlbumsTableAnnotationComposer get albumId {
    final $$AlbumsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.albumId,
      referencedTable: $db.albums,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlbumsTableAnnotationComposer(
            $db: $db,
            $table: $db.albums,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArtistsTableAnnotationComposer get artistId {
    final $$ArtistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.artistId,
      referencedTable: $db.artists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ArtistsTableAnnotationComposer(
            $db: $db,
            $table: $db.artists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GenresTableAnnotationComposer get genreId {
    final $$GenresTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.genreId,
      referencedTable: $db.genres,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GenresTableAnnotationComposer(
            $db: $db,
            $table: $db.genres,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SongsTable,
          SongRow,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (SongRow, $$SongsTableReferences),
          SongRow,
          PrefetchHooks Function({
            bool mediaId,
            bool albumId,
            bool artistId,
            bool genreId,
          })
        > {
  $$SongsTableTableManager(_$LibraryDatabase db, $SongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int?> albumId = const Value.absent(),
                Value<int?> artistId = const Value.absent(),
                Value<int?> genreId = const Value.absent(),
                Value<int?> trackNo = const Value.absent(),
                Value<int?> discNo = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> artworkPath = const Value.absent(),
                Value<String?> lyricsPath = const Value.absent(),
              }) => SongsCompanion(
                mediaId: mediaId,
                title: title,
                albumId: albumId,
                artistId: artistId,
                genreId: genreId,
                trackNo: trackNo,
                discNo: discNo,
                year: year,
                artworkPath: artworkPath,
                lyricsPath: lyricsPath,
              ),
          createCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int?> albumId = const Value.absent(),
                Value<int?> artistId = const Value.absent(),
                Value<int?> genreId = const Value.absent(),
                Value<int?> trackNo = const Value.absent(),
                Value<int?> discNo = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> artworkPath = const Value.absent(),
                Value<String?> lyricsPath = const Value.absent(),
              }) => SongsCompanion.insert(
                mediaId: mediaId,
                title: title,
                albumId: albumId,
                artistId: artistId,
                genreId: genreId,
                trackNo: trackNo,
                discNo: discNo,
                year: year,
                artworkPath: artworkPath,
                lyricsPath: lyricsPath,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$SongsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                mediaId = false,
                albumId = false,
                artistId = false,
                genreId = false,
              }) {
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
                        if (mediaId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.mediaId,
                                    referencedTable: $$SongsTableReferences
                                        ._mediaIdTable(db),
                                    referencedColumn: $$SongsTableReferences
                                        ._mediaIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (albumId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.albumId,
                                    referencedTable: $$SongsTableReferences
                                        ._albumIdTable(db),
                                    referencedColumn: $$SongsTableReferences
                                        ._albumIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (artistId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.artistId,
                                    referencedTable: $$SongsTableReferences
                                        ._artistIdTable(db),
                                    referencedColumn: $$SongsTableReferences
                                        ._artistIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (genreId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.genreId,
                                    referencedTable: $$SongsTableReferences
                                        ._genreIdTable(db),
                                    referencedColumn: $$SongsTableReferences
                                        ._genreIdTable(db)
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

typedef $$SongsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SongsTable,
      SongRow,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (SongRow, $$SongsTableReferences),
      SongRow,
      PrefetchHooks Function({
        bool mediaId,
        bool albumId,
        bool artistId,
        bool genreId,
      })
    >;
typedef $$LibraryMetaTableCreateCompanionBuilder =
    LibraryMetaCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$LibraryMetaTableUpdateCompanionBuilder =
    LibraryMetaCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$LibraryMetaTableFilterComposer
    extends Composer<_$LibraryDatabase, $LibraryMetaTable> {
  $$LibraryMetaTableFilterComposer({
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

class $$LibraryMetaTableOrderingComposer
    extends Composer<_$LibraryDatabase, $LibraryMetaTable> {
  $$LibraryMetaTableOrderingComposer({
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

class $$LibraryMetaTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $LibraryMetaTable> {
  $$LibraryMetaTableAnnotationComposer({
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

class $$LibraryMetaTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $LibraryMetaTable,
          LibraryMetaRow,
          $$LibraryMetaTableFilterComposer,
          $$LibraryMetaTableOrderingComposer,
          $$LibraryMetaTableAnnotationComposer,
          $$LibraryMetaTableCreateCompanionBuilder,
          $$LibraryMetaTableUpdateCompanionBuilder,
          (
            LibraryMetaRow,
            BaseReferences<
              _$LibraryDatabase,
              $LibraryMetaTable,
              LibraryMetaRow
            >,
          ),
          LibraryMetaRow,
          PrefetchHooks Function()
        > {
  $$LibraryMetaTableTableManager(_$LibraryDatabase db, $LibraryMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibraryMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryMetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => LibraryMetaCompanion.insert(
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

typedef $$LibraryMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $LibraryMetaTable,
      LibraryMetaRow,
      $$LibraryMetaTableFilterComposer,
      $$LibraryMetaTableOrderingComposer,
      $$LibraryMetaTableAnnotationComposer,
      $$LibraryMetaTableCreateCompanionBuilder,
      $$LibraryMetaTableUpdateCompanionBuilder,
      (
        LibraryMetaRow,
        BaseReferences<_$LibraryDatabase, $LibraryMetaTable, LibraryMetaRow>,
      ),
      LibraryMetaRow,
      PrefetchHooks Function()
    >;
typedef $$MusicTrackMetaTableCreateCompanionBuilder =
    MusicTrackMetaCompanion Function({
      Value<int> mediaId,
      required String mediaKey,
      Value<String> albumArtist,
      Value<String> composer,
      Value<String> comment,
      Value<String> codec,
      Value<int> sampleRateHz,
      Value<int> bitDepth,
      Value<int> channels,
      Value<bool> isLossless,
      Value<bool> isPlayable,
      Value<String> playabilityReason,
      Value<String> fingerprintLite,
      Value<bool> hasEmbeddedArt,
      Value<bool> hasLyrics,
      Value<bool> isHidden,
      Value<bool> isInVault,
      Value<String> mojibakeHint,
    });
typedef $$MusicTrackMetaTableUpdateCompanionBuilder =
    MusicTrackMetaCompanion Function({
      Value<int> mediaId,
      Value<String> mediaKey,
      Value<String> albumArtist,
      Value<String> composer,
      Value<String> comment,
      Value<String> codec,
      Value<int> sampleRateHz,
      Value<int> bitDepth,
      Value<int> channels,
      Value<bool> isLossless,
      Value<bool> isPlayable,
      Value<String> playabilityReason,
      Value<String> fingerprintLite,
      Value<bool> hasEmbeddedArt,
      Value<bool> hasLyrics,
      Value<bool> isHidden,
      Value<bool> isInVault,
      Value<String> mojibakeHint,
    });

class $$MusicTrackMetaTableFilterComposer
    extends Composer<_$LibraryDatabase, $MusicTrackMetaTable> {
  $$MusicTrackMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get composer => $composableBuilder(
    column: $table.composer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sampleRateHz => $composableBuilder(
    column: $table.sampleRateHz,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bitDepth => $composableBuilder(
    column: $table.bitDepth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLossless => $composableBuilder(
    column: $table.isLossless,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPlayable => $composableBuilder(
    column: $table.isPlayable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playabilityReason => $composableBuilder(
    column: $table.playabilityReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprintLite => $composableBuilder(
    column: $table.fingerprintLite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasEmbeddedArt => $composableBuilder(
    column: $table.hasEmbeddedArt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasLyrics => $composableBuilder(
    column: $table.hasLyrics,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInVault => $composableBuilder(
    column: $table.isInVault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mojibakeHint => $composableBuilder(
    column: $table.mojibakeHint,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicTrackMetaTableOrderingComposer
    extends Composer<_$LibraryDatabase, $MusicTrackMetaTable> {
  $$MusicTrackMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaKey => $composableBuilder(
    column: $table.mediaKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get composer => $composableBuilder(
    column: $table.composer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sampleRateHz => $composableBuilder(
    column: $table.sampleRateHz,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bitDepth => $composableBuilder(
    column: $table.bitDepth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLossless => $composableBuilder(
    column: $table.isLossless,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPlayable => $composableBuilder(
    column: $table.isPlayable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playabilityReason => $composableBuilder(
    column: $table.playabilityReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprintLite => $composableBuilder(
    column: $table.fingerprintLite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasEmbeddedArt => $composableBuilder(
    column: $table.hasEmbeddedArt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasLyrics => $composableBuilder(
    column: $table.hasLyrics,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInVault => $composableBuilder(
    column: $table.isInVault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mojibakeHint => $composableBuilder(
    column: $table.mojibakeHint,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicTrackMetaTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $MusicTrackMetaTable> {
  $$MusicTrackMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => column,
  );

  GeneratedColumn<String> get composer =>
      $composableBuilder(column: $table.composer, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => column);

  GeneratedColumn<int> get sampleRateHz => $composableBuilder(
    column: $table.sampleRateHz,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bitDepth =>
      $composableBuilder(column: $table.bitDepth, builder: (column) => column);

  GeneratedColumn<int> get channels =>
      $composableBuilder(column: $table.channels, builder: (column) => column);

  GeneratedColumn<bool> get isLossless => $composableBuilder(
    column: $table.isLossless,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPlayable => $composableBuilder(
    column: $table.isPlayable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get playabilityReason => $composableBuilder(
    column: $table.playabilityReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fingerprintLite => $composableBuilder(
    column: $table.fingerprintLite,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasEmbeddedArt => $composableBuilder(
    column: $table.hasEmbeddedArt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasLyrics =>
      $composableBuilder(column: $table.hasLyrics, builder: (column) => column);

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  GeneratedColumn<bool> get isInVault =>
      $composableBuilder(column: $table.isInVault, builder: (column) => column);

  GeneratedColumn<String> get mojibakeHint => $composableBuilder(
    column: $table.mojibakeHint,
    builder: (column) => column,
  );
}

class $$MusicTrackMetaTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $MusicTrackMetaTable,
          MusicTrackMetaData,
          $$MusicTrackMetaTableFilterComposer,
          $$MusicTrackMetaTableOrderingComposer,
          $$MusicTrackMetaTableAnnotationComposer,
          $$MusicTrackMetaTableCreateCompanionBuilder,
          $$MusicTrackMetaTableUpdateCompanionBuilder,
          (
            MusicTrackMetaData,
            BaseReferences<
              _$LibraryDatabase,
              $MusicTrackMetaTable,
              MusicTrackMetaData
            >,
          ),
          MusicTrackMetaData,
          PrefetchHooks Function()
        > {
  $$MusicTrackMetaTableTableManager(
    _$LibraryDatabase db,
    $MusicTrackMetaTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicTrackMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicTrackMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicTrackMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String> albumArtist = const Value.absent(),
                Value<String> composer = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<String> codec = const Value.absent(),
                Value<int> sampleRateHz = const Value.absent(),
                Value<int> bitDepth = const Value.absent(),
                Value<int> channels = const Value.absent(),
                Value<bool> isLossless = const Value.absent(),
                Value<bool> isPlayable = const Value.absent(),
                Value<String> playabilityReason = const Value.absent(),
                Value<String> fingerprintLite = const Value.absent(),
                Value<bool> hasEmbeddedArt = const Value.absent(),
                Value<bool> hasLyrics = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<bool> isInVault = const Value.absent(),
                Value<String> mojibakeHint = const Value.absent(),
              }) => MusicTrackMetaCompanion(
                mediaId: mediaId,
                mediaKey: mediaKey,
                albumArtist: albumArtist,
                composer: composer,
                comment: comment,
                codec: codec,
                sampleRateHz: sampleRateHz,
                bitDepth: bitDepth,
                channels: channels,
                isLossless: isLossless,
                isPlayable: isPlayable,
                playabilityReason: playabilityReason,
                fingerprintLite: fingerprintLite,
                hasEmbeddedArt: hasEmbeddedArt,
                hasLyrics: hasLyrics,
                isHidden: isHidden,
                isInVault: isInVault,
                mojibakeHint: mojibakeHint,
              ),
          createCompanionCallback:
              ({
                Value<int> mediaId = const Value.absent(),
                required String mediaKey,
                Value<String> albumArtist = const Value.absent(),
                Value<String> composer = const Value.absent(),
                Value<String> comment = const Value.absent(),
                Value<String> codec = const Value.absent(),
                Value<int> sampleRateHz = const Value.absent(),
                Value<int> bitDepth = const Value.absent(),
                Value<int> channels = const Value.absent(),
                Value<bool> isLossless = const Value.absent(),
                Value<bool> isPlayable = const Value.absent(),
                Value<String> playabilityReason = const Value.absent(),
                Value<String> fingerprintLite = const Value.absent(),
                Value<bool> hasEmbeddedArt = const Value.absent(),
                Value<bool> hasLyrics = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<bool> isInVault = const Value.absent(),
                Value<String> mojibakeHint = const Value.absent(),
              }) => MusicTrackMetaCompanion.insert(
                mediaId: mediaId,
                mediaKey: mediaKey,
                albumArtist: albumArtist,
                composer: composer,
                comment: comment,
                codec: codec,
                sampleRateHz: sampleRateHz,
                bitDepth: bitDepth,
                channels: channels,
                isLossless: isLossless,
                isPlayable: isPlayable,
                playabilityReason: playabilityReason,
                fingerprintLite: fingerprintLite,
                hasEmbeddedArt: hasEmbeddedArt,
                hasLyrics: hasLyrics,
                isHidden: isHidden,
                isInVault: isInVault,
                mojibakeHint: mojibakeHint,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicTrackMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $MusicTrackMetaTable,
      MusicTrackMetaData,
      $$MusicTrackMetaTableFilterComposer,
      $$MusicTrackMetaTableOrderingComposer,
      $$MusicTrackMetaTableAnnotationComposer,
      $$MusicTrackMetaTableCreateCompanionBuilder,
      $$MusicTrackMetaTableUpdateCompanionBuilder,
      (
        MusicTrackMetaData,
        BaseReferences<
          _$LibraryDatabase,
          $MusicTrackMetaTable,
          MusicTrackMetaData
        >,
      ),
      MusicTrackMetaData,
      PrefetchHooks Function()
    >;
typedef $$CueSheetsTableCreateCompanionBuilder =
    CueSheetsCompanion Function({
      Value<int> id,
      required String cuePath,
      required String audioPath,
      Value<String> albumTitle,
      Value<String> albumPerformer,
      Value<int> year,
      Value<String> genre,
    });
typedef $$CueSheetsTableUpdateCompanionBuilder =
    CueSheetsCompanion Function({
      Value<int> id,
      Value<String> cuePath,
      Value<String> audioPath,
      Value<String> albumTitle,
      Value<String> albumPerformer,
      Value<int> year,
      Value<String> genre,
    });

class $$CueSheetsTableFilterComposer
    extends Composer<_$LibraryDatabase, $CueSheetsTable> {
  $$CueSheetsTableFilterComposer({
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

  ColumnFilters<String> get cuePath => $composableBuilder(
    column: $table.cuePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumTitle => $composableBuilder(
    column: $table.albumTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumPerformer => $composableBuilder(
    column: $table.albumPerformer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CueSheetsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $CueSheetsTable> {
  $$CueSheetsTableOrderingComposer({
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

  ColumnOrderings<String> get cuePath => $composableBuilder(
    column: $table.cuePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumTitle => $composableBuilder(
    column: $table.albumTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumPerformer => $composableBuilder(
    column: $table.albumPerformer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CueSheetsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $CueSheetsTable> {
  $$CueSheetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cuePath =>
      $composableBuilder(column: $table.cuePath, builder: (column) => column);

  GeneratedColumn<String> get audioPath =>
      $composableBuilder(column: $table.audioPath, builder: (column) => column);

  GeneratedColumn<String> get albumTitle => $composableBuilder(
    column: $table.albumTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get albumPerformer => $composableBuilder(
    column: $table.albumPerformer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);
}

class $$CueSheetsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $CueSheetsTable,
          CueSheet,
          $$CueSheetsTableFilterComposer,
          $$CueSheetsTableOrderingComposer,
          $$CueSheetsTableAnnotationComposer,
          $$CueSheetsTableCreateCompanionBuilder,
          $$CueSheetsTableUpdateCompanionBuilder,
          (
            CueSheet,
            BaseReferences<_$LibraryDatabase, $CueSheetsTable, CueSheet>,
          ),
          CueSheet,
          PrefetchHooks Function()
        > {
  $$CueSheetsTableTableManager(_$LibraryDatabase db, $CueSheetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CueSheetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CueSheetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CueSheetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> cuePath = const Value.absent(),
                Value<String> audioPath = const Value.absent(),
                Value<String> albumTitle = const Value.absent(),
                Value<String> albumPerformer = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<String> genre = const Value.absent(),
              }) => CueSheetsCompanion(
                id: id,
                cuePath: cuePath,
                audioPath: audioPath,
                albumTitle: albumTitle,
                albumPerformer: albumPerformer,
                year: year,
                genre: genre,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String cuePath,
                required String audioPath,
                Value<String> albumTitle = const Value.absent(),
                Value<String> albumPerformer = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<String> genre = const Value.absent(),
              }) => CueSheetsCompanion.insert(
                id: id,
                cuePath: cuePath,
                audioPath: audioPath,
                albumTitle: albumTitle,
                albumPerformer: albumPerformer,
                year: year,
                genre: genre,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CueSheetsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $CueSheetsTable,
      CueSheet,
      $$CueSheetsTableFilterComposer,
      $$CueSheetsTableOrderingComposer,
      $$CueSheetsTableAnnotationComposer,
      $$CueSheetsTableCreateCompanionBuilder,
      $$CueSheetsTableUpdateCompanionBuilder,
      (CueSheet, BaseReferences<_$LibraryDatabase, $CueSheetsTable, CueSheet>),
      CueSheet,
      PrefetchHooks Function()
    >;
typedef $$CueTracksTableCreateCompanionBuilder =
    CueTracksCompanion Function({
      Value<int> id,
      required int cueSheetId,
      required int trackNumber,
      required String title,
      Value<String> performer,
      required int startMs,
      Value<int> endMs,
    });
typedef $$CueTracksTableUpdateCompanionBuilder =
    CueTracksCompanion Function({
      Value<int> id,
      Value<int> cueSheetId,
      Value<int> trackNumber,
      Value<String> title,
      Value<String> performer,
      Value<int> startMs,
      Value<int> endMs,
    });

class $$CueTracksTableFilterComposer
    extends Composer<_$LibraryDatabase, $CueTracksTable> {
  $$CueTracksTableFilterComposer({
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

  ColumnFilters<int> get cueSheetId => $composableBuilder(
    column: $table.cueSheetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get performer => $composableBuilder(
    column: $table.performer,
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

class $$CueTracksTableOrderingComposer
    extends Composer<_$LibraryDatabase, $CueTracksTable> {
  $$CueTracksTableOrderingComposer({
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

  ColumnOrderings<int> get cueSheetId => $composableBuilder(
    column: $table.cueSheetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get performer => $composableBuilder(
    column: $table.performer,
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

class $$CueTracksTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $CueTracksTable> {
  $$CueTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get cueSheetId => $composableBuilder(
    column: $table.cueSheetId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get performer =>
      $composableBuilder(column: $table.performer, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);
}

class $$CueTracksTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $CueTracksTable,
          CueTrack,
          $$CueTracksTableFilterComposer,
          $$CueTracksTableOrderingComposer,
          $$CueTracksTableAnnotationComposer,
          $$CueTracksTableCreateCompanionBuilder,
          $$CueTracksTableUpdateCompanionBuilder,
          (
            CueTrack,
            BaseReferences<_$LibraryDatabase, $CueTracksTable, CueTrack>,
          ),
          CueTrack,
          PrefetchHooks Function()
        > {
  $$CueTracksTableTableManager(_$LibraryDatabase db, $CueTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CueTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CueTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CueTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cueSheetId = const Value.absent(),
                Value<int> trackNumber = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> performer = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
              }) => CueTracksCompanion(
                id: id,
                cueSheetId: cueSheetId,
                trackNumber: trackNumber,
                title: title,
                performer: performer,
                startMs: startMs,
                endMs: endMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int cueSheetId,
                required int trackNumber,
                required String title,
                Value<String> performer = const Value.absent(),
                required int startMs,
                Value<int> endMs = const Value.absent(),
              }) => CueTracksCompanion.insert(
                id: id,
                cueSheetId: cueSheetId,
                trackNumber: trackNumber,
                title: title,
                performer: performer,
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

typedef $$CueTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $CueTracksTable,
      CueTrack,
      $$CueTracksTableFilterComposer,
      $$CueTracksTableOrderingComposer,
      $$CueTracksTableAnnotationComposer,
      $$CueTracksTableCreateCompanionBuilder,
      $$CueTracksTableUpdateCompanionBuilder,
      (CueTrack, BaseReferences<_$LibraryDatabase, $CueTracksTable, CueTrack>),
      CueTrack,
      PrefetchHooks Function()
    >;
typedef $$WaveformPeaksTableCreateCompanionBuilder =
    WaveformPeaksCompanion Function({
      required String mediaKey,
      required String peaksCsv,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$WaveformPeaksTableUpdateCompanionBuilder =
    WaveformPeaksCompanion Function({
      Value<String> mediaKey,
      Value<String> peaksCsv,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$WaveformPeaksTableFilterComposer
    extends Composer<_$LibraryDatabase, $WaveformPeaksTable> {
  $$WaveformPeaksTableFilterComposer({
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

  ColumnFilters<String> get peaksCsv => $composableBuilder(
    column: $table.peaksCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WaveformPeaksTableOrderingComposer
    extends Composer<_$LibraryDatabase, $WaveformPeaksTable> {
  $$WaveformPeaksTableOrderingComposer({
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

  ColumnOrderings<String> get peaksCsv => $composableBuilder(
    column: $table.peaksCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WaveformPeaksTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $WaveformPeaksTable> {
  $$WaveformPeaksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaKey =>
      $composableBuilder(column: $table.mediaKey, builder: (column) => column);

  GeneratedColumn<String> get peaksCsv =>
      $composableBuilder(column: $table.peaksCsv, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$WaveformPeaksTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $WaveformPeaksTable,
          WaveformPeak,
          $$WaveformPeaksTableFilterComposer,
          $$WaveformPeaksTableOrderingComposer,
          $$WaveformPeaksTableAnnotationComposer,
          $$WaveformPeaksTableCreateCompanionBuilder,
          $$WaveformPeaksTableUpdateCompanionBuilder,
          (
            WaveformPeak,
            BaseReferences<
              _$LibraryDatabase,
              $WaveformPeaksTable,
              WaveformPeak
            >,
          ),
          WaveformPeak,
          PrefetchHooks Function()
        > {
  $$WaveformPeaksTableTableManager(
    _$LibraryDatabase db,
    $WaveformPeaksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WaveformPeaksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WaveformPeaksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WaveformPeaksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaKey = const Value.absent(),
                Value<String> peaksCsv = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WaveformPeaksCompanion(
                mediaKey: mediaKey,
                peaksCsv: peaksCsv,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaKey,
                required String peaksCsv,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => WaveformPeaksCompanion.insert(
                mediaKey: mediaKey,
                peaksCsv: peaksCsv,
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

typedef $$WaveformPeaksTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $WaveformPeaksTable,
      WaveformPeak,
      $$WaveformPeaksTableFilterComposer,
      $$WaveformPeaksTableOrderingComposer,
      $$WaveformPeaksTableAnnotationComposer,
      $$WaveformPeaksTableCreateCompanionBuilder,
      $$WaveformPeaksTableUpdateCompanionBuilder,
      (
        WaveformPeak,
        BaseReferences<_$LibraryDatabase, $WaveformPeaksTable, WaveformPeak>,
      ),
      WaveformPeak,
      PrefetchHooks Function()
    >;
typedef $$LibraryHealthIssuesTableCreateCompanionBuilder =
    LibraryHealthIssuesCompanion Function({
      Value<int> id,
      required String mediaKey,
      required String filePath,
      required String issueType,
      required String detail,
      required int detectedAt,
    });
typedef $$LibraryHealthIssuesTableUpdateCompanionBuilder =
    LibraryHealthIssuesCompanion Function({
      Value<int> id,
      Value<String> mediaKey,
      Value<String> filePath,
      Value<String> issueType,
      Value<String> detail,
      Value<int> detectedAt,
    });

class $$LibraryHealthIssuesTableFilterComposer
    extends Composer<_$LibraryDatabase, $LibraryHealthIssuesTable> {
  $$LibraryHealthIssuesTableFilterComposer({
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

  ColumnFilters<String> get issueType => $composableBuilder(
    column: $table.issueType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibraryHealthIssuesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $LibraryHealthIssuesTable> {
  $$LibraryHealthIssuesTableOrderingComposer({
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

  ColumnOrderings<String> get issueType => $composableBuilder(
    column: $table.issueType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibraryHealthIssuesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $LibraryHealthIssuesTable> {
  $$LibraryHealthIssuesTableAnnotationComposer({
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

  GeneratedColumn<String> get issueType =>
      $composableBuilder(column: $table.issueType, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<int> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );
}

class $$LibraryHealthIssuesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $LibraryHealthIssuesTable,
          LibraryHealthIssue,
          $$LibraryHealthIssuesTableFilterComposer,
          $$LibraryHealthIssuesTableOrderingComposer,
          $$LibraryHealthIssuesTableAnnotationComposer,
          $$LibraryHealthIssuesTableCreateCompanionBuilder,
          $$LibraryHealthIssuesTableUpdateCompanionBuilder,
          (
            LibraryHealthIssue,
            BaseReferences<
              _$LibraryDatabase,
              $LibraryHealthIssuesTable,
              LibraryHealthIssue
            >,
          ),
          LibraryHealthIssue,
          PrefetchHooks Function()
        > {
  $$LibraryHealthIssuesTableTableManager(
    _$LibraryDatabase db,
    $LibraryHealthIssuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryHealthIssuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryHealthIssuesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LibraryHealthIssuesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mediaKey = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> issueType = const Value.absent(),
                Value<String> detail = const Value.absent(),
                Value<int> detectedAt = const Value.absent(),
              }) => LibraryHealthIssuesCompanion(
                id: id,
                mediaKey: mediaKey,
                filePath: filePath,
                issueType: issueType,
                detail: detail,
                detectedAt: detectedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mediaKey,
                required String filePath,
                required String issueType,
                required String detail,
                required int detectedAt,
              }) => LibraryHealthIssuesCompanion.insert(
                id: id,
                mediaKey: mediaKey,
                filePath: filePath,
                issueType: issueType,
                detail: detail,
                detectedAt: detectedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryHealthIssuesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $LibraryHealthIssuesTable,
      LibraryHealthIssue,
      $$LibraryHealthIssuesTableFilterComposer,
      $$LibraryHealthIssuesTableOrderingComposer,
      $$LibraryHealthIssuesTableAnnotationComposer,
      $$LibraryHealthIssuesTableCreateCompanionBuilder,
      $$LibraryHealthIssuesTableUpdateCompanionBuilder,
      (
        LibraryHealthIssue,
        BaseReferences<
          _$LibraryDatabase,
          $LibraryHealthIssuesTable,
          LibraryHealthIssue
        >,
      ),
      LibraryHealthIssue,
      PrefetchHooks Function()
    >;

class $LibraryDatabaseManager {
  final _$LibraryDatabase _db;
  $LibraryDatabaseManager(this._db);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db, _db.folders);
  $$MediaItemsTableTableManager get mediaItems =>
      $$MediaItemsTableTableManager(_db, _db.mediaItems);
  $$MediaTracksTableTableManager get mediaTracks =>
      $$MediaTracksTableTableManager(_db, _db.mediaTracks);
  $$SubtitleFilesTableTableManager get subtitleFiles =>
      $$SubtitleFilesTableTableManager(_db, _db.subtitleFiles);
  $$SubtitleCuesTableTableManager get subtitleCues =>
      $$SubtitleCuesTableTableManager(_db, _db.subtitleCues);
  $$SceneMarkersTableTableManager get sceneMarkers =>
      $$SceneMarkersTableTableManager(_db, _db.sceneMarkers);
  $$ThumbnailsTableTableManager get thumbnails =>
      $$ThumbnailsTableTableManager(_db, _db.thumbnails);
  $$ArtistsTableTableManager get artists =>
      $$ArtistsTableTableManager(_db, _db.artists);
  $$GenresTableTableManager get genres =>
      $$GenresTableTableManager(_db, _db.genres);
  $$AlbumsTableTableManager get albums =>
      $$AlbumsTableTableManager(_db, _db.albums);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$LibraryMetaTableTableManager get libraryMeta =>
      $$LibraryMetaTableTableManager(_db, _db.libraryMeta);
  $$MusicTrackMetaTableTableManager get musicTrackMeta =>
      $$MusicTrackMetaTableTableManager(_db, _db.musicTrackMeta);
  $$CueSheetsTableTableManager get cueSheets =>
      $$CueSheetsTableTableManager(_db, _db.cueSheets);
  $$CueTracksTableTableManager get cueTracks =>
      $$CueTracksTableTableManager(_db, _db.cueTracks);
  $$WaveformPeaksTableTableManager get waveformPeaks =>
      $$WaveformPeaksTableTableManager(_db, _db.waveformPeaks);
  $$LibraryHealthIssuesTableTableManager get libraryHealthIssues =>
      $$LibraryHealthIssuesTableTableManager(_db, _db.libraryHealthIssues);
}
