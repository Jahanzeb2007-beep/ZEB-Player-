import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/vault_key_store.dart';
import '../db/vault_media_key_store.dart';

/// Recovery phrase protects the two independent keys needed by the encrypted
/// Vault (SQLCipher DB key + AES-GCM media key). It is separate from the
/// everyday Android Keystore copy. Rotating it re-wraps these keys; it does not
/// re-encrypt the media payloads or change the SQLCipher key itself.
class VaultRecoveryPhraseService {
  VaultRecoveryPhraseService({
    VaultMediaKeyStore? mediaKeys,
    VaultKeyStore? dbKeys,
    FlutterSecureStorage? storage,
  }) : _mediaKeys = mediaKeys ?? VaultMediaKeyStore(),
       _dbKeys = dbKeys ?? VaultKeyStore(),
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           );

  static const _envelopeFile = 'vault_recovery.zebr';
  static const _storageKey = 'zeb_vault_recovery_phrase_envelope_v1';
  final VaultMediaKeyStore _mediaKeys;
  final VaultKeyStore _dbKeys;
  final FlutterSecureStorage _storage;

  Future<String> createOrRotate({String? currentPhrase}) async {
    final dbKey = await _dbKeys.read();
    if (dbKey == null || !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(dbKey)) {
      throw StateError(
        'SQLCipher key is unavailable; recovery phrase cannot be created safely.',
      );
    }
    final mediaKey = await _mediaKeys.readRequiredBase64();
    final existing = await _storage.read(key: _storageKey);
    if (existing != null) {
      if (currentPhrase == null || currentPhrase.isEmpty)
        throw StateError(
          'Enter the current recovery phrase before rotating it.',
        );
      await _decryptEnvelope(
        existing,
        currentPhrase,
      ); // prove old phrase before replacing
    }
    final phrase = _newPhrase();
    final envelope = await _encryptEnvelope({
      'version': 1,
      'dbKey': dbKey,
      'mediaKey': mediaKey,
    }, phrase);
    await _storage.write(key: _storageKey, value: envelope);
    final dir = await getApplicationSupportDirectory();
    await File(
      p.join(dir.path, _envelopeFile),
    ).writeAsString(envelope, flush: true);
    return phrase;
  }

  Future<void> recover(
    String phrase, {
    required bool allowReplaceExistingKeys,
  }) async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, _envelopeFile));
    final stored = await _storage.read(key: _storageKey);
    final envelope = await file.exists() ? await file.readAsString() : stored;
    if (envelope == null)
      throw StateError(
        'Recovery envelope is missing. Keep a copy of vault_recovery.zebr with your phrase.',
      );
    final payload = await _decryptEnvelope(envelope, phrase);
    final dbKey = payload['dbKey'];
    final mediaKey = payload['mediaKey'];
    if (dbKey is! String ||
        !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(dbKey) ||
        mediaKey is! String) {
      throw StateError('Recovery envelope contains invalid key material.');
    }
    if (!allowReplaceExistingKeys) {
      final currentDb = await _dbKeys.read();
      if (currentDb != null && currentDb != dbKey)
        throw StateError(
          'This device already has a different SQLCipher key. Export its data before recovery.',
        );
      await _dbKeys.installIfAbsentOrMatches(dbKey);
      await _mediaKeys.installIfAbsentOrMatches(mediaKey);
    } else {
      await _dbKeys.replace(dbKey);
      await _mediaKeys.installIfAbsentOrMatches(mediaKey);
    }
  }

  Future<void> importEnvelopeText(String text) async {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> || decoded['format'] != 'ZEBREC1')
      throw StateError('Selected file is not a ZEB recovery envelope.');
    final dir = await getApplicationSupportDirectory();
    await File(
      p.join(dir.path, _envelopeFile),
    ).writeAsString(text, flush: true);
    await _storage.write(key: _storageKey, value: text);
  }

  Future<String> exportEnvelopeText() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, _envelopeFile));
    if (!await file.exists())
      throw StateError('Create a recovery phrase first.');
    return file.readAsString();
  }

  String _newPhrase() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(
      16,
      (_) => List.generate(
        4,
        (_) => alphabet[random.nextInt(alphabet.length)],
      ).join(),
    ).join('-');
  }

  Future<String> _encryptEnvelope(
    Map<String, dynamic> data,
    String phrase,
  ) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final key =
        await Pbkdf2(
          macAlgorithm: Hmac.sha256(),
          iterations: 300000,
          bits: 256,
        ).deriveKeyFromPassword(
          password: phrase.replaceAll('-', '').toUpperCase(),
          nonce: salt,
        );
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode(jsonEncode(data)),
      secretKey: key,
    );
    return jsonEncode({
      'format': 'ZEBREC1',
      'salt': base64Encode(salt),
      'box': base64Encode(box.concatenation()),
    });
  }

  Future<Map<String, dynamic>> _decryptEnvelope(
    String text,
    String phrase,
  ) async {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['format'] != 'ZEBREC1' ||
          json['salt'] is! String ||
          json['box'] is! String)
        throw const FormatException();
      final salt = base64Decode(json['salt'] as String);
      final key =
          await Pbkdf2(
            macAlgorithm: Hmac.sha256(),
            iterations: 300000,
            bits: 256,
          ).deriveKeyFromPassword(
            password: phrase.replaceAll('-', '').toUpperCase(),
            nonce: salt,
          );
      final box = SecretBox.fromConcatenation(
        base64Decode(json['box'] as String),
        nonceLength: 12,
        macLength: 16,
      );
      return jsonDecode(
            utf8.decode(
              await AesGcm.with256bits().decrypt(box, secretKey: key),
            ),
          )
          as Map<String, dynamic>;
    } on Object catch (_) {
      throw StateError(
        'Recovery phrase is incorrect or the recovery file is damaged.',
      );
    }
  }
}
