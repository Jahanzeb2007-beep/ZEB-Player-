// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_database.dart';

// ignore_for_file: type=lint
class $OwnerProfileTable extends OwnerProfile
    with TableInfo<$OwnerProfileTable, OwnerProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnerProfileTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phone1Meta = const VerificationMeta('phone1');
  @override
  late final GeneratedColumn<String> phone1 = GeneratedColumn<String>(
    'phone1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phone2Meta = const VerificationMeta('phone2');
  @override
  late final GeneratedColumn<String> phone2 = GeneratedColumn<String>(
    'phone2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateOfBirthMeta = const VerificationMeta(
    'dateOfBirth',
  );
  @override
  late final GeneratedColumn<String> dateOfBirth = GeneratedColumn<String>(
    'date_of_birth',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idMaskedMeta = const VerificationMeta(
    'idMasked',
  );
  @override
  late final GeneratedColumn<String> idMasked = GeneratedColumn<String>(
    'id_masked',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    phone1,
    phone2,
    dateOfBirth,
    idMasked,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'owner_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwnerProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('phone1')) {
      context.handle(
        _phone1Meta,
        phone1.isAcceptableOrUnknown(data['phone1']!, _phone1Meta),
      );
    }
    if (data.containsKey('phone2')) {
      context.handle(
        _phone2Meta,
        phone2.isAcceptableOrUnknown(data['phone2']!, _phone2Meta),
      );
    }
    if (data.containsKey('date_of_birth')) {
      context.handle(
        _dateOfBirthMeta,
        dateOfBirth.isAcceptableOrUnknown(
          data['date_of_birth']!,
          _dateOfBirthMeta,
        ),
      );
    }
    if (data.containsKey('id_masked')) {
      context.handle(
        _idMaskedMeta,
        idMasked.isAcceptableOrUnknown(data['id_masked']!, _idMaskedMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OwnerProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwnerProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      phone1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone1'],
      ),
      phone2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone2'],
      ),
      dateOfBirth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_of_birth'],
      ),
      idMasked: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_masked'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OwnerProfileTable createAlias(String alias) {
    return $OwnerProfileTable(attachedDatabase, alias);
  }
}

class OwnerProfileRow extends DataClass implements Insertable<OwnerProfileRow> {
  final int id;
  final String? displayName;
  final String? phone1;
  final String? phone2;
  final String? dateOfBirth;

  /// Already masked by the owner or the UI (for example 12345-XXXXXXX-6789).
  final String? idMasked;
  final String? notes;
  final DateTime updatedAt;
  const OwnerProfileRow({
    required this.id,
    this.displayName,
    this.phone1,
    this.phone2,
    this.dateOfBirth,
    this.idMasked,
    this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    if (!nullToAbsent || phone1 != null) {
      map['phone1'] = Variable<String>(phone1);
    }
    if (!nullToAbsent || phone2 != null) {
      map['phone2'] = Variable<String>(phone2);
    }
    if (!nullToAbsent || dateOfBirth != null) {
      map['date_of_birth'] = Variable<String>(dateOfBirth);
    }
    if (!nullToAbsent || idMasked != null) {
      map['id_masked'] = Variable<String>(idMasked);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  OwnerProfileCompanion toCompanion(bool nullToAbsent) {
    return OwnerProfileCompanion(
      id: Value(id),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      phone1: phone1 == null && nullToAbsent
          ? const Value.absent()
          : Value(phone1),
      phone2: phone2 == null && nullToAbsent
          ? const Value.absent()
          : Value(phone2),
      dateOfBirth: dateOfBirth == null && nullToAbsent
          ? const Value.absent()
          : Value(dateOfBirth),
      idMasked: idMasked == null && nullToAbsent
          ? const Value.absent()
          : Value(idMasked),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory OwnerProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwnerProfileRow(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      phone1: serializer.fromJson<String?>(json['phone1']),
      phone2: serializer.fromJson<String?>(json['phone2']),
      dateOfBirth: serializer.fromJson<String?>(json['dateOfBirth']),
      idMasked: serializer.fromJson<String?>(json['idMasked']),
      notes: serializer.fromJson<String?>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String?>(displayName),
      'phone1': serializer.toJson<String?>(phone1),
      'phone2': serializer.toJson<String?>(phone2),
      'dateOfBirth': serializer.toJson<String?>(dateOfBirth),
      'idMasked': serializer.toJson<String?>(idMasked),
      'notes': serializer.toJson<String?>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  OwnerProfileRow copyWith({
    int? id,
    Value<String?> displayName = const Value.absent(),
    Value<String?> phone1 = const Value.absent(),
    Value<String?> phone2 = const Value.absent(),
    Value<String?> dateOfBirth = const Value.absent(),
    Value<String?> idMasked = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? updatedAt,
  }) => OwnerProfileRow(
    id: id ?? this.id,
    displayName: displayName.present ? displayName.value : this.displayName,
    phone1: phone1.present ? phone1.value : this.phone1,
    phone2: phone2.present ? phone2.value : this.phone2,
    dateOfBirth: dateOfBirth.present ? dateOfBirth.value : this.dateOfBirth,
    idMasked: idMasked.present ? idMasked.value : this.idMasked,
    notes: notes.present ? notes.value : this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OwnerProfileRow copyWithCompanion(OwnerProfileCompanion data) {
    return OwnerProfileRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      phone1: data.phone1.present ? data.phone1.value : this.phone1,
      phone2: data.phone2.present ? data.phone2.value : this.phone2,
      dateOfBirth: data.dateOfBirth.present
          ? data.dateOfBirth.value
          : this.dateOfBirth,
      idMasked: data.idMasked.present ? data.idMasked.value : this.idMasked,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnerProfileRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('phone1: $phone1, ')
          ..write('phone2: $phone2, ')
          ..write('dateOfBirth: $dateOfBirth, ')
          ..write('idMasked: $idMasked, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    phone1,
    phone2,
    dateOfBirth,
    idMasked,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwnerProfileRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.phone1 == this.phone1 &&
          other.phone2 == this.phone2 &&
          other.dateOfBirth == this.dateOfBirth &&
          other.idMasked == this.idMasked &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class OwnerProfileCompanion extends UpdateCompanion<OwnerProfileRow> {
  final Value<int> id;
  final Value<String?> displayName;
  final Value<String?> phone1;
  final Value<String?> phone2;
  final Value<String?> dateOfBirth;
  final Value<String?> idMasked;
  final Value<String?> notes;
  final Value<DateTime> updatedAt;
  const OwnerProfileCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.phone1 = const Value.absent(),
    this.phone2 = const Value.absent(),
    this.dateOfBirth = const Value.absent(),
    this.idMasked = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  OwnerProfileCompanion.insert({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.phone1 = const Value.absent(),
    this.phone2 = const Value.absent(),
    this.dateOfBirth = const Value.absent(),
    this.idMasked = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<OwnerProfileRow> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? phone1,
    Expression<String>? phone2,
    Expression<String>? dateOfBirth,
    Expression<String>? idMasked,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (phone1 != null) 'phone1': phone1,
      if (phone2 != null) 'phone2': phone2,
      if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
      if (idMasked != null) 'id_masked': idMasked,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  OwnerProfileCompanion copyWith({
    Value<int>? id,
    Value<String?>? displayName,
    Value<String?>? phone1,
    Value<String?>? phone2,
    Value<String?>? dateOfBirth,
    Value<String?>? idMasked,
    Value<String?>? notes,
    Value<DateTime>? updatedAt,
  }) {
    return OwnerProfileCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      phone1: phone1 ?? this.phone1,
      phone2: phone2 ?? this.phone2,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      idMasked: idMasked ?? this.idMasked,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (phone1.present) {
      map['phone1'] = Variable<String>(phone1.value);
    }
    if (phone2.present) {
      map['phone2'] = Variable<String>(phone2.value);
    }
    if (dateOfBirth.present) {
      map['date_of_birth'] = Variable<String>(dateOfBirth.value);
    }
    if (idMasked.present) {
      map['id_masked'] = Variable<String>(idMasked.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnerProfileCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('phone1: $phone1, ')
          ..write('phone2: $phone2, ')
          ..write('dateOfBirth: $dateOfBirth, ')
          ..write('idMasked: $idMasked, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $VaultFoldersTable extends VaultFolders
    with TableInfo<$VaultFoldersTable, VaultFolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultFoldersTable(this.attachedDatabase, [this._alias]);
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
  @override
  List<GeneratedColumn> get $columns => [id, name, parentId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultFolderRow> instance, {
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
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultFolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultFolderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
    );
  }

  @override
  $VaultFoldersTable createAlias(String alias) {
    return $VaultFoldersTable(attachedDatabase, alias);
  }
}

class VaultFolderRow extends DataClass implements Insertable<VaultFolderRow> {
  final int id;
  final String name;
  final int? parentId;
  const VaultFolderRow({required this.id, required this.name, this.parentId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    return map;
  }

  VaultFoldersCompanion toCompanion(bool nullToAbsent) {
    return VaultFoldersCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
    );
  }

  factory VaultFolderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultFolderRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<int?>(json['parentId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<int?>(parentId),
    };
  }

  VaultFolderRow copyWith({
    int? id,
    String? name,
    Value<int?> parentId = const Value.absent(),
  }) => VaultFolderRow(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
  );
  VaultFolderRow copyWithCompanion(VaultFoldersCompanion data) {
    return VaultFolderRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultFolderRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, parentId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultFolderRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId);
}

class VaultFoldersCompanion extends UpdateCompanion<VaultFolderRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> parentId;
  const VaultFoldersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
  });
  VaultFoldersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.parentId = const Value.absent(),
  }) : name = Value(name);
  static Insertable<VaultFolderRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? parentId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
    });
  }

  VaultFoldersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? parentId,
  }) {
    return VaultFoldersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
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
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultFoldersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }
}

class $VaultItemsTable extends VaultItems
    with TableInfo<$VaultItemsTable, VaultItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _originalPathMeta = const VerificationMeta(
    'originalPath',
  );
  @override
  late final GeneratedColumn<String> originalPath = GeneratedColumn<String>(
    'original_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hiddenPathMeta = const VerificationMeta(
    'hiddenPath',
  );
  @override
  late final GeneratedColumn<String> hiddenPath = GeneratedColumn<String>(
    'hidden_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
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
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  @override
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hiddenAtMeta = const VerificationMeta(
    'hiddenAt',
  );
  @override
  late final GeneratedColumn<DateTime> hiddenAt = GeneratedColumn<DateTime>(
    'hidden_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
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
      'REFERENCES vault_folders (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    originalPath,
    hiddenPath,
    displayName,
    type,
    size,
    hash,
    hiddenAt,
    folderId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('original_path')) {
      context.handle(
        _originalPathMeta,
        originalPath.isAcceptableOrUnknown(
          data['original_path']!,
          _originalPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originalPathMeta);
    }
    if (data.containsKey('hidden_path')) {
      context.handle(
        _hiddenPathMeta,
        hiddenPath.isAcceptableOrUnknown(data['hidden_path']!, _hiddenPathMeta),
      );
    } else if (isInserting) {
      context.missing(_hiddenPathMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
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
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    }
    if (data.containsKey('hidden_at')) {
      context.handle(
        _hiddenAtMeta,
        hiddenAt.isAcceptableOrUnknown(data['hidden_at']!, _hiddenAtMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      originalPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_path'],
      )!,
      hiddenPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hidden_path'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      size: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size'],
      )!,
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      ),
      hiddenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}hidden_at'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}folder_id'],
      ),
    );
  }

  @override
  $VaultItemsTable createAlias(String alias) {
    return $VaultItemsTable(attachedDatabase, alias);
  }
}

class VaultItemRow extends DataClass implements Insertable<VaultItemRow> {
  final int id;
  final String originalPath;
  final String hiddenPath;
  final String displayName;
  final String type;
  final int size;
  final String? hash;
  final DateTime hiddenAt;
  final int? folderId;
  const VaultItemRow({
    required this.id,
    required this.originalPath,
    required this.hiddenPath,
    required this.displayName,
    required this.type,
    required this.size,
    this.hash,
    required this.hiddenAt,
    this.folderId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['original_path'] = Variable<String>(originalPath);
    map['hidden_path'] = Variable<String>(hiddenPath);
    map['display_name'] = Variable<String>(displayName);
    map['type'] = Variable<String>(type);
    map['size'] = Variable<int>(size);
    if (!nullToAbsent || hash != null) {
      map['hash'] = Variable<String>(hash);
    }
    map['hidden_at'] = Variable<DateTime>(hiddenAt);
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<int>(folderId);
    }
    return map;
  }

  VaultItemsCompanion toCompanion(bool nullToAbsent) {
    return VaultItemsCompanion(
      id: Value(id),
      originalPath: Value(originalPath),
      hiddenPath: Value(hiddenPath),
      displayName: Value(displayName),
      type: Value(type),
      size: Value(size),
      hash: hash == null && nullToAbsent ? const Value.absent() : Value(hash),
      hiddenAt: Value(hiddenAt),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
    );
  }

  factory VaultItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultItemRow(
      id: serializer.fromJson<int>(json['id']),
      originalPath: serializer.fromJson<String>(json['originalPath']),
      hiddenPath: serializer.fromJson<String>(json['hiddenPath']),
      displayName: serializer.fromJson<String>(json['displayName']),
      type: serializer.fromJson<String>(json['type']),
      size: serializer.fromJson<int>(json['size']),
      hash: serializer.fromJson<String?>(json['hash']),
      hiddenAt: serializer.fromJson<DateTime>(json['hiddenAt']),
      folderId: serializer.fromJson<int?>(json['folderId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'originalPath': serializer.toJson<String>(originalPath),
      'hiddenPath': serializer.toJson<String>(hiddenPath),
      'displayName': serializer.toJson<String>(displayName),
      'type': serializer.toJson<String>(type),
      'size': serializer.toJson<int>(size),
      'hash': serializer.toJson<String?>(hash),
      'hiddenAt': serializer.toJson<DateTime>(hiddenAt),
      'folderId': serializer.toJson<int?>(folderId),
    };
  }

  VaultItemRow copyWith({
    int? id,
    String? originalPath,
    String? hiddenPath,
    String? displayName,
    String? type,
    int? size,
    Value<String?> hash = const Value.absent(),
    DateTime? hiddenAt,
    Value<int?> folderId = const Value.absent(),
  }) => VaultItemRow(
    id: id ?? this.id,
    originalPath: originalPath ?? this.originalPath,
    hiddenPath: hiddenPath ?? this.hiddenPath,
    displayName: displayName ?? this.displayName,
    type: type ?? this.type,
    size: size ?? this.size,
    hash: hash.present ? hash.value : this.hash,
    hiddenAt: hiddenAt ?? this.hiddenAt,
    folderId: folderId.present ? folderId.value : this.folderId,
  );
  VaultItemRow copyWithCompanion(VaultItemsCompanion data) {
    return VaultItemRow(
      id: data.id.present ? data.id.value : this.id,
      originalPath: data.originalPath.present
          ? data.originalPath.value
          : this.originalPath,
      hiddenPath: data.hiddenPath.present
          ? data.hiddenPath.value
          : this.hiddenPath,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      type: data.type.present ? data.type.value : this.type,
      size: data.size.present ? data.size.value : this.size,
      hash: data.hash.present ? data.hash.value : this.hash,
      hiddenAt: data.hiddenAt.present ? data.hiddenAt.value : this.hiddenAt,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultItemRow(')
          ..write('id: $id, ')
          ..write('originalPath: $originalPath, ')
          ..write('hiddenPath: $hiddenPath, ')
          ..write('displayName: $displayName, ')
          ..write('type: $type, ')
          ..write('size: $size, ')
          ..write('hash: $hash, ')
          ..write('hiddenAt: $hiddenAt, ')
          ..write('folderId: $folderId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    originalPath,
    hiddenPath,
    displayName,
    type,
    size,
    hash,
    hiddenAt,
    folderId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultItemRow &&
          other.id == this.id &&
          other.originalPath == this.originalPath &&
          other.hiddenPath == this.hiddenPath &&
          other.displayName == this.displayName &&
          other.type == this.type &&
          other.size == this.size &&
          other.hash == this.hash &&
          other.hiddenAt == this.hiddenAt &&
          other.folderId == this.folderId);
}

class VaultItemsCompanion extends UpdateCompanion<VaultItemRow> {
  final Value<int> id;
  final Value<String> originalPath;
  final Value<String> hiddenPath;
  final Value<String> displayName;
  final Value<String> type;
  final Value<int> size;
  final Value<String?> hash;
  final Value<DateTime> hiddenAt;
  final Value<int?> folderId;
  const VaultItemsCompanion({
    this.id = const Value.absent(),
    this.originalPath = const Value.absent(),
    this.hiddenPath = const Value.absent(),
    this.displayName = const Value.absent(),
    this.type = const Value.absent(),
    this.size = const Value.absent(),
    this.hash = const Value.absent(),
    this.hiddenAt = const Value.absent(),
    this.folderId = const Value.absent(),
  });
  VaultItemsCompanion.insert({
    this.id = const Value.absent(),
    required String originalPath,
    required String hiddenPath,
    required String displayName,
    this.type = const Value.absent(),
    this.size = const Value.absent(),
    this.hash = const Value.absent(),
    this.hiddenAt = const Value.absent(),
    this.folderId = const Value.absent(),
  }) : originalPath = Value(originalPath),
       hiddenPath = Value(hiddenPath),
       displayName = Value(displayName);
  static Insertable<VaultItemRow> custom({
    Expression<int>? id,
    Expression<String>? originalPath,
    Expression<String>? hiddenPath,
    Expression<String>? displayName,
    Expression<String>? type,
    Expression<int>? size,
    Expression<String>? hash,
    Expression<DateTime>? hiddenAt,
    Expression<int>? folderId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (originalPath != null) 'original_path': originalPath,
      if (hiddenPath != null) 'hidden_path': hiddenPath,
      if (displayName != null) 'display_name': displayName,
      if (type != null) 'type': type,
      if (size != null) 'size': size,
      if (hash != null) 'hash': hash,
      if (hiddenAt != null) 'hidden_at': hiddenAt,
      if (folderId != null) 'folder_id': folderId,
    });
  }

  VaultItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? originalPath,
    Value<String>? hiddenPath,
    Value<String>? displayName,
    Value<String>? type,
    Value<int>? size,
    Value<String?>? hash,
    Value<DateTime>? hiddenAt,
    Value<int?>? folderId,
  }) {
    return VaultItemsCompanion(
      id: id ?? this.id,
      originalPath: originalPath ?? this.originalPath,
      hiddenPath: hiddenPath ?? this.hiddenPath,
      displayName: displayName ?? this.displayName,
      type: type ?? this.type,
      size: size ?? this.size,
      hash: hash ?? this.hash,
      hiddenAt: hiddenAt ?? this.hiddenAt,
      folderId: folderId ?? this.folderId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (originalPath.present) {
      map['original_path'] = Variable<String>(originalPath.value);
    }
    if (hiddenPath.present) {
      map['hidden_path'] = Variable<String>(hiddenPath.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    if (hiddenAt.present) {
      map['hidden_at'] = Variable<DateTime>(hiddenAt.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<int>(folderId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultItemsCompanion(')
          ..write('id: $id, ')
          ..write('originalPath: $originalPath, ')
          ..write('hiddenPath: $hiddenPath, ')
          ..write('displayName: $displayName, ')
          ..write('type: $type, ')
          ..write('size: $size, ')
          ..write('hash: $hash, ')
          ..write('hiddenAt: $hiddenAt, ')
          ..write('folderId: $folderId')
          ..write(')'))
        .toString();
  }
}

class $RecoveryMetaTable extends RecoveryMeta
    with TableInfo<$RecoveryMetaTable, RecoveryMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecoveryMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saltMeta = const VerificationMeta('salt');
  @override
  late final GeneratedColumn<Uint8List> salt = GeneratedColumn<Uint8List>(
    'salt',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verifierMeta = const VerificationMeta(
    'verifier',
  );
  @override
  late final GeneratedColumn<Uint8List> verifier = GeneratedColumn<Uint8List>(
    'verifier',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iterationsMeta = const VerificationMeta(
    'iterations',
  );
  @override
  late final GeneratedColumn<int> iterations = GeneratedColumn<int>(
    'iterations',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  List<GeneratedColumn> get $columns => [
    kind,
    salt,
    verifier,
    iterations,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recovery_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecoveryMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('salt')) {
      context.handle(
        _saltMeta,
        salt.isAcceptableOrUnknown(data['salt']!, _saltMeta),
      );
    } else if (isInserting) {
      context.missing(_saltMeta);
    }
    if (data.containsKey('verifier')) {
      context.handle(
        _verifierMeta,
        verifier.isAcceptableOrUnknown(data['verifier']!, _verifierMeta),
      );
    } else if (isInserting) {
      context.missing(_verifierMeta);
    }
    if (data.containsKey('iterations')) {
      context.handle(
        _iterationsMeta,
        iterations.isAcceptableOrUnknown(data['iterations']!, _iterationsMeta),
      );
    } else if (isInserting) {
      context.missing(_iterationsMeta);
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
  Set<GeneratedColumn> get $primaryKey => {kind};
  @override
  RecoveryMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecoveryMetaRow(
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      salt: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}salt'],
      )!,
      verifier: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}verifier'],
      )!,
      iterations: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}iterations'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $RecoveryMetaTable createAlias(String alias) {
    return $RecoveryMetaTable(attachedDatabase, alias);
  }
}

class RecoveryMetaRow extends DataClass implements Insertable<RecoveryMetaRow> {
  /// 'pin' or 'recovery'.
  final String kind;
  final Uint8List salt;

  /// PBKDF2 output used only to check a guess.
  final Uint8List verifier;
  final int iterations;
  final DateTime createdAt;
  const RecoveryMetaRow({
    required this.kind,
    required this.salt,
    required this.verifier,
    required this.iterations,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind'] = Variable<String>(kind);
    map['salt'] = Variable<Uint8List>(salt);
    map['verifier'] = Variable<Uint8List>(verifier);
    map['iterations'] = Variable<int>(iterations);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RecoveryMetaCompanion toCompanion(bool nullToAbsent) {
    return RecoveryMetaCompanion(
      kind: Value(kind),
      salt: Value(salt),
      verifier: Value(verifier),
      iterations: Value(iterations),
      createdAt: Value(createdAt),
    );
  }

  factory RecoveryMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecoveryMetaRow(
      kind: serializer.fromJson<String>(json['kind']),
      salt: serializer.fromJson<Uint8List>(json['salt']),
      verifier: serializer.fromJson<Uint8List>(json['verifier']),
      iterations: serializer.fromJson<int>(json['iterations']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(kind),
      'salt': serializer.toJson<Uint8List>(salt),
      'verifier': serializer.toJson<Uint8List>(verifier),
      'iterations': serializer.toJson<int>(iterations),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RecoveryMetaRow copyWith({
    String? kind,
    Uint8List? salt,
    Uint8List? verifier,
    int? iterations,
    DateTime? createdAt,
  }) => RecoveryMetaRow(
    kind: kind ?? this.kind,
    salt: salt ?? this.salt,
    verifier: verifier ?? this.verifier,
    iterations: iterations ?? this.iterations,
    createdAt: createdAt ?? this.createdAt,
  );
  RecoveryMetaRow copyWithCompanion(RecoveryMetaCompanion data) {
    return RecoveryMetaRow(
      kind: data.kind.present ? data.kind.value : this.kind,
      salt: data.salt.present ? data.salt.value : this.salt,
      verifier: data.verifier.present ? data.verifier.value : this.verifier,
      iterations: data.iterations.present
          ? data.iterations.value
          : this.iterations,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryMetaRow(')
          ..write('kind: $kind, ')
          ..write('salt: $salt, ')
          ..write('verifier: $verifier, ')
          ..write('iterations: $iterations, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    kind,
    $driftBlobEquality.hash(salt),
    $driftBlobEquality.hash(verifier),
    iterations,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecoveryMetaRow &&
          other.kind == this.kind &&
          $driftBlobEquality.equals(other.salt, this.salt) &&
          $driftBlobEquality.equals(other.verifier, this.verifier) &&
          other.iterations == this.iterations &&
          other.createdAt == this.createdAt);
}

class RecoveryMetaCompanion extends UpdateCompanion<RecoveryMetaRow> {
  final Value<String> kind;
  final Value<Uint8List> salt;
  final Value<Uint8List> verifier;
  final Value<int> iterations;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const RecoveryMetaCompanion({
    this.kind = const Value.absent(),
    this.salt = const Value.absent(),
    this.verifier = const Value.absent(),
    this.iterations = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecoveryMetaCompanion.insert({
    required String kind,
    required Uint8List salt,
    required Uint8List verifier,
    required int iterations,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : kind = Value(kind),
       salt = Value(salt),
       verifier = Value(verifier),
       iterations = Value(iterations);
  static Insertable<RecoveryMetaRow> custom({
    Expression<String>? kind,
    Expression<Uint8List>? salt,
    Expression<Uint8List>? verifier,
    Expression<int>? iterations,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (salt != null) 'salt': salt,
      if (verifier != null) 'verifier': verifier,
      if (iterations != null) 'iterations': iterations,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecoveryMetaCompanion copyWith({
    Value<String>? kind,
    Value<Uint8List>? salt,
    Value<Uint8List>? verifier,
    Value<int>? iterations,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return RecoveryMetaCompanion(
      kind: kind ?? this.kind,
      salt: salt ?? this.salt,
      verifier: verifier ?? this.verifier,
      iterations: iterations ?? this.iterations,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (salt.present) {
      map['salt'] = Variable<Uint8List>(salt.value);
    }
    if (verifier.present) {
      map['verifier'] = Variable<Uint8List>(verifier.value);
    }
    if (iterations.present) {
      map['iterations'] = Variable<int>(iterations.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryMetaCompanion(')
          ..write('kind: $kind, ')
          ..write('salt: $salt, ')
          ..write('verifier: $verifier, ')
          ..write('iterations: $iterations, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PinAttemptsTable extends PinAttempts
    with TableInfo<$PinAttemptsTable, PinAttemptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PinAttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failedCountMeta = const VerificationMeta(
    'failedCount',
  );
  @override
  late final GeneratedColumn<int> failedCount = GeneratedColumn<int>(
    'failed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lockedUntilMsMeta = const VerificationMeta(
    'lockedUntilMs',
  );
  @override
  late final GeneratedColumn<int> lockedUntilMs = GeneratedColumn<int>(
    'locked_until_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockStartedElapsedMsMeta =
      const VerificationMeta('lockStartedElapsedMs');
  @override
  late final GeneratedColumn<int> lockStartedElapsedMs = GeneratedColumn<int>(
    'lock_started_elapsed_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockDurationMsMeta = const VerificationMeta(
    'lockDurationMs',
  );
  @override
  late final GeneratedColumn<int> lockDurationMs = GeneratedColumn<int>(
    'lock_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockBootIdMeta = const VerificationMeta(
    'lockBootId',
  );
  @override
  late final GeneratedColumn<String> lockBootId = GeneratedColumn<String>(
    'lock_boot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    failedCount,
    lockedUntilMs,
    lockStartedElapsedMs,
    lockDurationMs,
    lockBootId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pin_attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<PinAttemptRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('failed_count')) {
      context.handle(
        _failedCountMeta,
        failedCount.isAcceptableOrUnknown(
          data['failed_count']!,
          _failedCountMeta,
        ),
      );
    }
    if (data.containsKey('locked_until_ms')) {
      context.handle(
        _lockedUntilMsMeta,
        lockedUntilMs.isAcceptableOrUnknown(
          data['locked_until_ms']!,
          _lockedUntilMsMeta,
        ),
      );
    }
    if (data.containsKey('lock_started_elapsed_ms')) {
      context.handle(
        _lockStartedElapsedMsMeta,
        lockStartedElapsedMs.isAcceptableOrUnknown(
          data['lock_started_elapsed_ms']!,
          _lockStartedElapsedMsMeta,
        ),
      );
    }
    if (data.containsKey('lock_duration_ms')) {
      context.handle(
        _lockDurationMsMeta,
        lockDurationMs.isAcceptableOrUnknown(
          data['lock_duration_ms']!,
          _lockDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('lock_boot_id')) {
      context.handle(
        _lockBootIdMeta,
        lockBootId.isAcceptableOrUnknown(
          data['lock_boot_id']!,
          _lockBootIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PinAttemptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PinAttemptRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      failedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_count'],
      )!,
      lockedUntilMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}locked_until_ms'],
      ),
      lockStartedElapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lock_started_elapsed_ms'],
      ),
      lockDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lock_duration_ms'],
      ),
      lockBootId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lock_boot_id'],
      ),
    );
  }

  @override
  $PinAttemptsTable createAlias(String alias) {
    return $PinAttemptsTable(attachedDatabase, alias);
  }
}

class PinAttemptRow extends DataClass implements Insertable<PinAttemptRow> {
  final int id;
  final int failedCount;

  /// Milliseconds since epoch; null = not locked.
  final int? lockedUntilMs;
  final int? lockStartedElapsedMs;
  final int? lockDurationMs;
  final String? lockBootId;
  const PinAttemptRow({
    required this.id,
    required this.failedCount,
    this.lockedUntilMs,
    this.lockStartedElapsedMs,
    this.lockDurationMs,
    this.lockBootId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['failed_count'] = Variable<int>(failedCount);
    if (!nullToAbsent || lockedUntilMs != null) {
      map['locked_until_ms'] = Variable<int>(lockedUntilMs);
    }
    if (!nullToAbsent || lockStartedElapsedMs != null) {
      map['lock_started_elapsed_ms'] = Variable<int>(lockStartedElapsedMs);
    }
    if (!nullToAbsent || lockDurationMs != null) {
      map['lock_duration_ms'] = Variable<int>(lockDurationMs);
    }
    if (!nullToAbsent || lockBootId != null) {
      map['lock_boot_id'] = Variable<String>(lockBootId);
    }
    return map;
  }

  PinAttemptsCompanion toCompanion(bool nullToAbsent) {
    return PinAttemptsCompanion(
      id: Value(id),
      failedCount: Value(failedCount),
      lockedUntilMs: lockedUntilMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lockedUntilMs),
      lockStartedElapsedMs: lockStartedElapsedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lockStartedElapsedMs),
      lockDurationMs: lockDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lockDurationMs),
      lockBootId: lockBootId == null && nullToAbsent
          ? const Value.absent()
          : Value(lockBootId),
    );
  }

  factory PinAttemptRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PinAttemptRow(
      id: serializer.fromJson<int>(json['id']),
      failedCount: serializer.fromJson<int>(json['failedCount']),
      lockedUntilMs: serializer.fromJson<int?>(json['lockedUntilMs']),
      lockStartedElapsedMs: serializer.fromJson<int?>(
        json['lockStartedElapsedMs'],
      ),
      lockDurationMs: serializer.fromJson<int?>(json['lockDurationMs']),
      lockBootId: serializer.fromJson<String?>(json['lockBootId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'failedCount': serializer.toJson<int>(failedCount),
      'lockedUntilMs': serializer.toJson<int?>(lockedUntilMs),
      'lockStartedElapsedMs': serializer.toJson<int?>(lockStartedElapsedMs),
      'lockDurationMs': serializer.toJson<int?>(lockDurationMs),
      'lockBootId': serializer.toJson<String?>(lockBootId),
    };
  }

  PinAttemptRow copyWith({
    int? id,
    int? failedCount,
    Value<int?> lockedUntilMs = const Value.absent(),
    Value<int?> lockStartedElapsedMs = const Value.absent(),
    Value<int?> lockDurationMs = const Value.absent(),
    Value<String?> lockBootId = const Value.absent(),
  }) => PinAttemptRow(
    id: id ?? this.id,
    failedCount: failedCount ?? this.failedCount,
    lockedUntilMs: lockedUntilMs.present
        ? lockedUntilMs.value
        : this.lockedUntilMs,
    lockStartedElapsedMs: lockStartedElapsedMs.present
        ? lockStartedElapsedMs.value
        : this.lockStartedElapsedMs,
    lockDurationMs: lockDurationMs.present
        ? lockDurationMs.value
        : this.lockDurationMs,
    lockBootId: lockBootId.present ? lockBootId.value : this.lockBootId,
  );
  PinAttemptRow copyWithCompanion(PinAttemptsCompanion data) {
    return PinAttemptRow(
      id: data.id.present ? data.id.value : this.id,
      failedCount: data.failedCount.present
          ? data.failedCount.value
          : this.failedCount,
      lockedUntilMs: data.lockedUntilMs.present
          ? data.lockedUntilMs.value
          : this.lockedUntilMs,
      lockStartedElapsedMs: data.lockStartedElapsedMs.present
          ? data.lockStartedElapsedMs.value
          : this.lockStartedElapsedMs,
      lockDurationMs: data.lockDurationMs.present
          ? data.lockDurationMs.value
          : this.lockDurationMs,
      lockBootId: data.lockBootId.present
          ? data.lockBootId.value
          : this.lockBootId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PinAttemptRow(')
          ..write('id: $id, ')
          ..write('failedCount: $failedCount, ')
          ..write('lockedUntilMs: $lockedUntilMs, ')
          ..write('lockStartedElapsedMs: $lockStartedElapsedMs, ')
          ..write('lockDurationMs: $lockDurationMs, ')
          ..write('lockBootId: $lockBootId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    failedCount,
    lockedUntilMs,
    lockStartedElapsedMs,
    lockDurationMs,
    lockBootId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PinAttemptRow &&
          other.id == this.id &&
          other.failedCount == this.failedCount &&
          other.lockedUntilMs == this.lockedUntilMs &&
          other.lockStartedElapsedMs == this.lockStartedElapsedMs &&
          other.lockDurationMs == this.lockDurationMs &&
          other.lockBootId == this.lockBootId);
}

class PinAttemptsCompanion extends UpdateCompanion<PinAttemptRow> {
  final Value<int> id;
  final Value<int> failedCount;
  final Value<int?> lockedUntilMs;
  final Value<int?> lockStartedElapsedMs;
  final Value<int?> lockDurationMs;
  final Value<String?> lockBootId;
  const PinAttemptsCompanion({
    this.id = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.lockedUntilMs = const Value.absent(),
    this.lockStartedElapsedMs = const Value.absent(),
    this.lockDurationMs = const Value.absent(),
    this.lockBootId = const Value.absent(),
  });
  PinAttemptsCompanion.insert({
    this.id = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.lockedUntilMs = const Value.absent(),
    this.lockStartedElapsedMs = const Value.absent(),
    this.lockDurationMs = const Value.absent(),
    this.lockBootId = const Value.absent(),
  });
  static Insertable<PinAttemptRow> custom({
    Expression<int>? id,
    Expression<int>? failedCount,
    Expression<int>? lockedUntilMs,
    Expression<int>? lockStartedElapsedMs,
    Expression<int>? lockDurationMs,
    Expression<String>? lockBootId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (failedCount != null) 'failed_count': failedCount,
      if (lockedUntilMs != null) 'locked_until_ms': lockedUntilMs,
      if (lockStartedElapsedMs != null)
        'lock_started_elapsed_ms': lockStartedElapsedMs,
      if (lockDurationMs != null) 'lock_duration_ms': lockDurationMs,
      if (lockBootId != null) 'lock_boot_id': lockBootId,
    });
  }

  PinAttemptsCompanion copyWith({
    Value<int>? id,
    Value<int>? failedCount,
    Value<int?>? lockedUntilMs,
    Value<int?>? lockStartedElapsedMs,
    Value<int?>? lockDurationMs,
    Value<String?>? lockBootId,
  }) {
    return PinAttemptsCompanion(
      id: id ?? this.id,
      failedCount: failedCount ?? this.failedCount,
      lockedUntilMs: lockedUntilMs ?? this.lockedUntilMs,
      lockStartedElapsedMs: lockStartedElapsedMs ?? this.lockStartedElapsedMs,
      lockDurationMs: lockDurationMs ?? this.lockDurationMs,
      lockBootId: lockBootId ?? this.lockBootId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (failedCount.present) {
      map['failed_count'] = Variable<int>(failedCount.value);
    }
    if (lockedUntilMs.present) {
      map['locked_until_ms'] = Variable<int>(lockedUntilMs.value);
    }
    if (lockStartedElapsedMs.present) {
      map['lock_started_elapsed_ms'] = Variable<int>(
        lockStartedElapsedMs.value,
      );
    }
    if (lockDurationMs.present) {
      map['lock_duration_ms'] = Variable<int>(lockDurationMs.value);
    }
    if (lockBootId.present) {
      map['lock_boot_id'] = Variable<String>(lockBootId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PinAttemptsCompanion(')
          ..write('id: $id, ')
          ..write('failedCount: $failedCount, ')
          ..write('lockedUntilMs: $lockedUntilMs, ')
          ..write('lockStartedElapsedMs: $lockStartedElapsedMs, ')
          ..write('lockDurationMs: $lockDurationMs, ')
          ..write('lockBootId: $lockBootId')
          ..write(')'))
        .toString();
  }
}

abstract class _$VaultDatabase extends GeneratedDatabase {
  _$VaultDatabase(QueryExecutor e) : super(e);
  $VaultDatabaseManager get managers => $VaultDatabaseManager(this);
  late final $OwnerProfileTable ownerProfile = $OwnerProfileTable(this);
  late final $VaultFoldersTable vaultFolders = $VaultFoldersTable(this);
  late final $VaultItemsTable vaultItems = $VaultItemsTable(this);
  late final $RecoveryMetaTable recoveryMeta = $RecoveryMetaTable(this);
  late final $PinAttemptsTable pinAttempts = $PinAttemptsTable(this);
  late final Index idxVaultItemsFolder = Index(
    'idx_vault_items_folder',
    'CREATE INDEX idx_vault_items_folder ON vault_items (folder_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    ownerProfile,
    vaultFolders,
    vaultItems,
    recoveryMeta,
    pinAttempts,
    idxVaultItemsFolder,
  ];
}

typedef $$OwnerProfileTableCreateCompanionBuilder =
    OwnerProfileCompanion Function({
      Value<int> id,
      Value<String?> displayName,
      Value<String?> phone1,
      Value<String?> phone2,
      Value<String?> dateOfBirth,
      Value<String?> idMasked,
      Value<String?> notes,
      Value<DateTime> updatedAt,
    });
typedef $$OwnerProfileTableUpdateCompanionBuilder =
    OwnerProfileCompanion Function({
      Value<int> id,
      Value<String?> displayName,
      Value<String?> phone1,
      Value<String?> phone2,
      Value<String?> dateOfBirth,
      Value<String?> idMasked,
      Value<String?> notes,
      Value<DateTime> updatedAt,
    });

class $$OwnerProfileTableFilterComposer
    extends Composer<_$VaultDatabase, $OwnerProfileTable> {
  $$OwnerProfileTableFilterComposer({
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

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone1 => $composableBuilder(
    column: $table.phone1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone2 => $composableBuilder(
    column: $table.phone2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idMasked => $composableBuilder(
    column: $table.idMasked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OwnerProfileTableOrderingComposer
    extends Composer<_$VaultDatabase, $OwnerProfileTable> {
  $$OwnerProfileTableOrderingComposer({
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

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone1 => $composableBuilder(
    column: $table.phone1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone2 => $composableBuilder(
    column: $table.phone2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idMasked => $composableBuilder(
    column: $table.idMasked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OwnerProfileTableAnnotationComposer
    extends Composer<_$VaultDatabase, $OwnerProfileTable> {
  $$OwnerProfileTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phone1 =>
      $composableBuilder(column: $table.phone1, builder: (column) => column);

  GeneratedColumn<String> get phone2 =>
      $composableBuilder(column: $table.phone2, builder: (column) => column);

  GeneratedColumn<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idMasked =>
      $composableBuilder(column: $table.idMasked, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$OwnerProfileTableTableManager
    extends
        RootTableManager<
          _$VaultDatabase,
          $OwnerProfileTable,
          OwnerProfileRow,
          $$OwnerProfileTableFilterComposer,
          $$OwnerProfileTableOrderingComposer,
          $$OwnerProfileTableAnnotationComposer,
          $$OwnerProfileTableCreateCompanionBuilder,
          $$OwnerProfileTableUpdateCompanionBuilder,
          (
            OwnerProfileRow,
            BaseReferences<
              _$VaultDatabase,
              $OwnerProfileTable,
              OwnerProfileRow
            >,
          ),
          OwnerProfileRow,
          PrefetchHooks Function()
        > {
  $$OwnerProfileTableTableManager(_$VaultDatabase db, $OwnerProfileTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwnerProfileTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OwnerProfileTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OwnerProfileTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> phone1 = const Value.absent(),
                Value<String?> phone2 = const Value.absent(),
                Value<String?> dateOfBirth = const Value.absent(),
                Value<String?> idMasked = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => OwnerProfileCompanion(
                id: id,
                displayName: displayName,
                phone1: phone1,
                phone2: phone2,
                dateOfBirth: dateOfBirth,
                idMasked: idMasked,
                notes: notes,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> phone1 = const Value.absent(),
                Value<String?> phone2 = const Value.absent(),
                Value<String?> dateOfBirth = const Value.absent(),
                Value<String?> idMasked = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => OwnerProfileCompanion.insert(
                id: id,
                displayName: displayName,
                phone1: phone1,
                phone2: phone2,
                dateOfBirth: dateOfBirth,
                idMasked: idMasked,
                notes: notes,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnerProfileTableProcessedTableManager =
    ProcessedTableManager<
      _$VaultDatabase,
      $OwnerProfileTable,
      OwnerProfileRow,
      $$OwnerProfileTableFilterComposer,
      $$OwnerProfileTableOrderingComposer,
      $$OwnerProfileTableAnnotationComposer,
      $$OwnerProfileTableCreateCompanionBuilder,
      $$OwnerProfileTableUpdateCompanionBuilder,
      (
        OwnerProfileRow,
        BaseReferences<_$VaultDatabase, $OwnerProfileTable, OwnerProfileRow>,
      ),
      OwnerProfileRow,
      PrefetchHooks Function()
    >;
typedef $$VaultFoldersTableCreateCompanionBuilder =
    VaultFoldersCompanion Function({
      Value<int> id,
      required String name,
      Value<int?> parentId,
    });
typedef $$VaultFoldersTableUpdateCompanionBuilder =
    VaultFoldersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int?> parentId,
    });

final class $$VaultFoldersTableReferences
    extends
        BaseReferences<_$VaultDatabase, $VaultFoldersTable, VaultFolderRow> {
  $$VaultFoldersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VaultItemsTable, List<VaultItemRow>>
  _vaultItemsRefsTable(_$VaultDatabase db) => MultiTypedResultKey.fromTable(
    db.vaultItems,
    aliasName: $_aliasNameGenerator(db.vaultFolders.id, db.vaultItems.folderId),
  );

  $$VaultItemsTableProcessedTableManager get vaultItemsRefs {
    final manager = $$VaultItemsTableTableManager(
      $_db,
      $_db.vaultItems,
    ).filter((f) => f.folderId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_vaultItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$VaultFoldersTableFilterComposer
    extends Composer<_$VaultDatabase, $VaultFoldersTable> {
  $$VaultFoldersTableFilterComposer({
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

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> vaultItemsRefs(
    Expression<bool> Function($$VaultItemsTableFilterComposer f) f,
  ) {
    final $$VaultItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultItems,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultItemsTableFilterComposer(
            $db: $db,
            $table: $db.vaultItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VaultFoldersTableOrderingComposer
    extends Composer<_$VaultDatabase, $VaultFoldersTable> {
  $$VaultFoldersTableOrderingComposer({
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

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultFoldersTableAnnotationComposer
    extends Composer<_$VaultDatabase, $VaultFoldersTable> {
  $$VaultFoldersTableAnnotationComposer({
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

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  Expression<T> vaultItemsRefs<T extends Object>(
    Expression<T> Function($$VaultItemsTableAnnotationComposer a) f,
  ) {
    final $$VaultItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultItems,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.vaultItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VaultFoldersTableTableManager
    extends
        RootTableManager<
          _$VaultDatabase,
          $VaultFoldersTable,
          VaultFolderRow,
          $$VaultFoldersTableFilterComposer,
          $$VaultFoldersTableOrderingComposer,
          $$VaultFoldersTableAnnotationComposer,
          $$VaultFoldersTableCreateCompanionBuilder,
          $$VaultFoldersTableUpdateCompanionBuilder,
          (VaultFolderRow, $$VaultFoldersTableReferences),
          VaultFolderRow,
          PrefetchHooks Function({bool vaultItemsRefs})
        > {
  $$VaultFoldersTableTableManager(_$VaultDatabase db, $VaultFoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultFoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultFoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
              }) =>
                  VaultFoldersCompanion(id: id, name: name, parentId: parentId),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<int?> parentId = const Value.absent(),
              }) => VaultFoldersCompanion.insert(
                id: id,
                name: name,
                parentId: parentId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$VaultFoldersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({vaultItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (vaultItemsRefs) db.vaultItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (vaultItemsRefs)
                    await $_getPrefetchedData<
                      VaultFolderRow,
                      $VaultFoldersTable,
                      VaultItemRow
                    >(
                      currentTable: table,
                      referencedTable: $$VaultFoldersTableReferences
                          ._vaultItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$VaultFoldersTableReferences(
                            db,
                            table,
                            p0,
                          ).vaultItemsRefs,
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

typedef $$VaultFoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$VaultDatabase,
      $VaultFoldersTable,
      VaultFolderRow,
      $$VaultFoldersTableFilterComposer,
      $$VaultFoldersTableOrderingComposer,
      $$VaultFoldersTableAnnotationComposer,
      $$VaultFoldersTableCreateCompanionBuilder,
      $$VaultFoldersTableUpdateCompanionBuilder,
      (VaultFolderRow, $$VaultFoldersTableReferences),
      VaultFolderRow,
      PrefetchHooks Function({bool vaultItemsRefs})
    >;
typedef $$VaultItemsTableCreateCompanionBuilder =
    VaultItemsCompanion Function({
      Value<int> id,
      required String originalPath,
      required String hiddenPath,
      required String displayName,
      Value<String> type,
      Value<int> size,
      Value<String?> hash,
      Value<DateTime> hiddenAt,
      Value<int?> folderId,
    });
typedef $$VaultItemsTableUpdateCompanionBuilder =
    VaultItemsCompanion Function({
      Value<int> id,
      Value<String> originalPath,
      Value<String> hiddenPath,
      Value<String> displayName,
      Value<String> type,
      Value<int> size,
      Value<String?> hash,
      Value<DateTime> hiddenAt,
      Value<int?> folderId,
    });

final class $$VaultItemsTableReferences
    extends BaseReferences<_$VaultDatabase, $VaultItemsTable, VaultItemRow> {
  $$VaultItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $VaultFoldersTable _folderIdTable(_$VaultDatabase db) =>
      db.vaultFolders.createAlias(
        $_aliasNameGenerator(db.vaultItems.folderId, db.vaultFolders.id),
      );

  $$VaultFoldersTableProcessedTableManager? get folderId {
    final $_column = $_itemColumn<int>('folder_id');
    if ($_column == null) return null;
    final manager = $$VaultFoldersTableTableManager(
      $_db,
      $_db.vaultFolders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_folderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$VaultItemsTableFilterComposer
    extends Composer<_$VaultDatabase, $VaultItemsTable> {
  $$VaultItemsTableFilterComposer({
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

  ColumnFilters<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hiddenPath => $composableBuilder(
    column: $table.hiddenPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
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

  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get hiddenAt => $composableBuilder(
    column: $table.hiddenAt,
    builder: (column) => ColumnFilters(column),
  );

  $$VaultFoldersTableFilterComposer get folderId {
    final $$VaultFoldersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.vaultFolders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultFoldersTableFilterComposer(
            $db: $db,
            $table: $db.vaultFolders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultItemsTableOrderingComposer
    extends Composer<_$VaultDatabase, $VaultItemsTable> {
  $$VaultItemsTableOrderingComposer({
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

  ColumnOrderings<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hiddenPath => $composableBuilder(
    column: $table.hiddenPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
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

  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get hiddenAt => $composableBuilder(
    column: $table.hiddenAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$VaultFoldersTableOrderingComposer get folderId {
    final $$VaultFoldersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.vaultFolders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultFoldersTableOrderingComposer(
            $db: $db,
            $table: $db.vaultFolders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultItemsTableAnnotationComposer
    extends Composer<_$VaultDatabase, $VaultItemsTable> {
  $$VaultItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hiddenPath => $composableBuilder(
    column: $table.hiddenPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);

  GeneratedColumn<DateTime> get hiddenAt =>
      $composableBuilder(column: $table.hiddenAt, builder: (column) => column);

  $$VaultFoldersTableAnnotationComposer get folderId {
    final $$VaultFoldersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.vaultFolders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultFoldersTableAnnotationComposer(
            $db: $db,
            $table: $db.vaultFolders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultItemsTableTableManager
    extends
        RootTableManager<
          _$VaultDatabase,
          $VaultItemsTable,
          VaultItemRow,
          $$VaultItemsTableFilterComposer,
          $$VaultItemsTableOrderingComposer,
          $$VaultItemsTableAnnotationComposer,
          $$VaultItemsTableCreateCompanionBuilder,
          $$VaultItemsTableUpdateCompanionBuilder,
          (VaultItemRow, $$VaultItemsTableReferences),
          VaultItemRow,
          PrefetchHooks Function({bool folderId})
        > {
  $$VaultItemsTableTableManager(_$VaultDatabase db, $VaultItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> originalPath = const Value.absent(),
                Value<String> hiddenPath = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<String?> hash = const Value.absent(),
                Value<DateTime> hiddenAt = const Value.absent(),
                Value<int?> folderId = const Value.absent(),
              }) => VaultItemsCompanion(
                id: id,
                originalPath: originalPath,
                hiddenPath: hiddenPath,
                displayName: displayName,
                type: type,
                size: size,
                hash: hash,
                hiddenAt: hiddenAt,
                folderId: folderId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String originalPath,
                required String hiddenPath,
                required String displayName,
                Value<String> type = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<String?> hash = const Value.absent(),
                Value<DateTime> hiddenAt = const Value.absent(),
                Value<int?> folderId = const Value.absent(),
              }) => VaultItemsCompanion.insert(
                id: id,
                originalPath: originalPath,
                hiddenPath: hiddenPath,
                displayName: displayName,
                type: type,
                size: size,
                hash: hash,
                hiddenAt: hiddenAt,
                folderId: folderId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$VaultItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({folderId = false}) {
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
                    if (folderId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.folderId,
                                referencedTable: $$VaultItemsTableReferences
                                    ._folderIdTable(db),
                                referencedColumn: $$VaultItemsTableReferences
                                    ._folderIdTable(db)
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

typedef $$VaultItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$VaultDatabase,
      $VaultItemsTable,
      VaultItemRow,
      $$VaultItemsTableFilterComposer,
      $$VaultItemsTableOrderingComposer,
      $$VaultItemsTableAnnotationComposer,
      $$VaultItemsTableCreateCompanionBuilder,
      $$VaultItemsTableUpdateCompanionBuilder,
      (VaultItemRow, $$VaultItemsTableReferences),
      VaultItemRow,
      PrefetchHooks Function({bool folderId})
    >;
typedef $$RecoveryMetaTableCreateCompanionBuilder =
    RecoveryMetaCompanion Function({
      required String kind,
      required Uint8List salt,
      required Uint8List verifier,
      required int iterations,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$RecoveryMetaTableUpdateCompanionBuilder =
    RecoveryMetaCompanion Function({
      Value<String> kind,
      Value<Uint8List> salt,
      Value<Uint8List> verifier,
      Value<int> iterations,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$RecoveryMetaTableFilterComposer
    extends Composer<_$VaultDatabase, $RecoveryMetaTable> {
  $$RecoveryMetaTableFilterComposer({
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

  ColumnFilters<Uint8List> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get verifier => $composableBuilder(
    column: $table.verifier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get iterations => $composableBuilder(
    column: $table.iterations,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecoveryMetaTableOrderingComposer
    extends Composer<_$VaultDatabase, $RecoveryMetaTable> {
  $$RecoveryMetaTableOrderingComposer({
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

  ColumnOrderings<Uint8List> get salt => $composableBuilder(
    column: $table.salt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get verifier => $composableBuilder(
    column: $table.verifier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get iterations => $composableBuilder(
    column: $table.iterations,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecoveryMetaTableAnnotationComposer
    extends Composer<_$VaultDatabase, $RecoveryMetaTable> {
  $$RecoveryMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<Uint8List> get salt =>
      $composableBuilder(column: $table.salt, builder: (column) => column);

  GeneratedColumn<Uint8List> get verifier =>
      $composableBuilder(column: $table.verifier, builder: (column) => column);

  GeneratedColumn<int> get iterations => $composableBuilder(
    column: $table.iterations,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$RecoveryMetaTableTableManager
    extends
        RootTableManager<
          _$VaultDatabase,
          $RecoveryMetaTable,
          RecoveryMetaRow,
          $$RecoveryMetaTableFilterComposer,
          $$RecoveryMetaTableOrderingComposer,
          $$RecoveryMetaTableAnnotationComposer,
          $$RecoveryMetaTableCreateCompanionBuilder,
          $$RecoveryMetaTableUpdateCompanionBuilder,
          (
            RecoveryMetaRow,
            BaseReferences<
              _$VaultDatabase,
              $RecoveryMetaTable,
              RecoveryMetaRow
            >,
          ),
          RecoveryMetaRow,
          PrefetchHooks Function()
        > {
  $$RecoveryMetaTableTableManager(_$VaultDatabase db, $RecoveryMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecoveryMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecoveryMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecoveryMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> kind = const Value.absent(),
                Value<Uint8List> salt = const Value.absent(),
                Value<Uint8List> verifier = const Value.absent(),
                Value<int> iterations = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecoveryMetaCompanion(
                kind: kind,
                salt: salt,
                verifier: verifier,
                iterations: iterations,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String kind,
                required Uint8List salt,
                required Uint8List verifier,
                required int iterations,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecoveryMetaCompanion.insert(
                kind: kind,
                salt: salt,
                verifier: verifier,
                iterations: iterations,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecoveryMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$VaultDatabase,
      $RecoveryMetaTable,
      RecoveryMetaRow,
      $$RecoveryMetaTableFilterComposer,
      $$RecoveryMetaTableOrderingComposer,
      $$RecoveryMetaTableAnnotationComposer,
      $$RecoveryMetaTableCreateCompanionBuilder,
      $$RecoveryMetaTableUpdateCompanionBuilder,
      (
        RecoveryMetaRow,
        BaseReferences<_$VaultDatabase, $RecoveryMetaTable, RecoveryMetaRow>,
      ),
      RecoveryMetaRow,
      PrefetchHooks Function()
    >;
typedef $$PinAttemptsTableCreateCompanionBuilder =
    PinAttemptsCompanion Function({
      Value<int> id,
      Value<int> failedCount,
      Value<int?> lockedUntilMs,
      Value<int?> lockStartedElapsedMs,
      Value<int?> lockDurationMs,
      Value<String?> lockBootId,
    });
typedef $$PinAttemptsTableUpdateCompanionBuilder =
    PinAttemptsCompanion Function({
      Value<int> id,
      Value<int> failedCount,
      Value<int?> lockedUntilMs,
      Value<int?> lockStartedElapsedMs,
      Value<int?> lockDurationMs,
      Value<String?> lockBootId,
    });

class $$PinAttemptsTableFilterComposer
    extends Composer<_$VaultDatabase, $PinAttemptsTable> {
  $$PinAttemptsTableFilterComposer({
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

  ColumnFilters<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lockedUntilMs => $composableBuilder(
    column: $table.lockedUntilMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lockStartedElapsedMs => $composableBuilder(
    column: $table.lockStartedElapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lockDurationMs => $composableBuilder(
    column: $table.lockDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockBootId => $composableBuilder(
    column: $table.lockBootId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PinAttemptsTableOrderingComposer
    extends Composer<_$VaultDatabase, $PinAttemptsTable> {
  $$PinAttemptsTableOrderingComposer({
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

  ColumnOrderings<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lockedUntilMs => $composableBuilder(
    column: $table.lockedUntilMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lockStartedElapsedMs => $composableBuilder(
    column: $table.lockStartedElapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lockDurationMs => $composableBuilder(
    column: $table.lockDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockBootId => $composableBuilder(
    column: $table.lockBootId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PinAttemptsTableAnnotationComposer
    extends Composer<_$VaultDatabase, $PinAttemptsTable> {
  $$PinAttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lockedUntilMs => $composableBuilder(
    column: $table.lockedUntilMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lockStartedElapsedMs => $composableBuilder(
    column: $table.lockStartedElapsedMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lockDurationMs => $composableBuilder(
    column: $table.lockDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lockBootId => $composableBuilder(
    column: $table.lockBootId,
    builder: (column) => column,
  );
}

class $$PinAttemptsTableTableManager
    extends
        RootTableManager<
          _$VaultDatabase,
          $PinAttemptsTable,
          PinAttemptRow,
          $$PinAttemptsTableFilterComposer,
          $$PinAttemptsTableOrderingComposer,
          $$PinAttemptsTableAnnotationComposer,
          $$PinAttemptsTableCreateCompanionBuilder,
          $$PinAttemptsTableUpdateCompanionBuilder,
          (
            PinAttemptRow,
            BaseReferences<_$VaultDatabase, $PinAttemptsTable, PinAttemptRow>,
          ),
          PinAttemptRow,
          PrefetchHooks Function()
        > {
  $$PinAttemptsTableTableManager(_$VaultDatabase db, $PinAttemptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PinAttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PinAttemptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PinAttemptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<int?> lockedUntilMs = const Value.absent(),
                Value<int?> lockStartedElapsedMs = const Value.absent(),
                Value<int?> lockDurationMs = const Value.absent(),
                Value<String?> lockBootId = const Value.absent(),
              }) => PinAttemptsCompanion(
                id: id,
                failedCount: failedCount,
                lockedUntilMs: lockedUntilMs,
                lockStartedElapsedMs: lockStartedElapsedMs,
                lockDurationMs: lockDurationMs,
                lockBootId: lockBootId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<int?> lockedUntilMs = const Value.absent(),
                Value<int?> lockStartedElapsedMs = const Value.absent(),
                Value<int?> lockDurationMs = const Value.absent(),
                Value<String?> lockBootId = const Value.absent(),
              }) => PinAttemptsCompanion.insert(
                id: id,
                failedCount: failedCount,
                lockedUntilMs: lockedUntilMs,
                lockStartedElapsedMs: lockStartedElapsedMs,
                lockDurationMs: lockDurationMs,
                lockBootId: lockBootId,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PinAttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$VaultDatabase,
      $PinAttemptsTable,
      PinAttemptRow,
      $$PinAttemptsTableFilterComposer,
      $$PinAttemptsTableOrderingComposer,
      $$PinAttemptsTableAnnotationComposer,
      $$PinAttemptsTableCreateCompanionBuilder,
      $$PinAttemptsTableUpdateCompanionBuilder,
      (
        PinAttemptRow,
        BaseReferences<_$VaultDatabase, $PinAttemptsTable, PinAttemptRow>,
      ),
      PinAttemptRow,
      PrefetchHooks Function()
    >;

class $VaultDatabaseManager {
  final _$VaultDatabase _db;
  $VaultDatabaseManager(this._db);
  $$OwnerProfileTableTableManager get ownerProfile =>
      $$OwnerProfileTableTableManager(_db, _db.ownerProfile);
  $$VaultFoldersTableTableManager get vaultFolders =>
      $$VaultFoldersTableTableManager(_db, _db.vaultFolders);
  $$VaultItemsTableTableManager get vaultItems =>
      $$VaultItemsTableTableManager(_db, _db.vaultItems);
  $$RecoveryMetaTableTableManager get recoveryMeta =>
      $$RecoveryMetaTableTableManager(_db, _db.recoveryMeta);
  $$PinAttemptsTableTableManager get pinAttempts =>
      $$PinAttemptsTableTableManager(_db, _db.pinAttempts);
}
