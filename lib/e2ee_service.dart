import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EncryptedText {
  final String ciphertext;
  final String nonce;
  const EncryptedText({required this.ciphertext, required this.nonce});
}

class EncryptedBytes {
  final List<int> bytes;
  final String nonce;
  const EncryptedBytes({required this.bytes, required this.nonce});
}

class E2eeService {
  static final _exchange = X25519();
  static final _kdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  static final _cipher = AesGcm.with256bits();
  static final _storage = FlutterSecureStorage();
  final SupabaseClient _db = Supabase.instance.client;

  Future<SimpleKeyPair> _localKeyPair(String userId) async {
    final keyName = 'afm_e2ee_private_$userId';
    final stored = await _storage.read(key: keyName);
    if (stored == null) {
      final pair = await _exchange.newKeyPair();
      final privateBytes = await pair.extractPrivateKeyBytes();
      await _storage.write(key: keyName, value: base64Encode(privateBytes));
      return pair;
    }
    return _exchange.newKeyPairFromSeed(base64Decode(stored));
  }

  Future<String> ensurePublished(String userId) async {
    final pair = await _localKeyPair(userId);
    final publicKey = await pair.extractPublicKey();
    final encoded = base64Encode(publicKey.bytes);
    final existing = await _db.from('user_public_keys').select('public_key').eq('user_id', userId).maybeSingle();
    if (existing != null && existing['public_key'] != encoded) {
      throw Exception('کلید رمزگذاری این حساب روی دستگاه دیگری ثبت شده است؛ برای جلوگیری از خراب‌شدن پیام‌ها، فعلاً یک دستگاه برای هر حساب پشتیبانی می‌شود.');
    }
    await _db.from('user_public_keys').upsert({
      'user_id': userId,
      'public_key': encoded,
      'key_version': 1,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    return encoded;
  }

  Future<String> _peerPublicKey(String peerId) async {
    final row = await _db.from('user_public_keys').select('public_key').eq('user_id', peerId).maybeSingle();
    final key = row?['public_key'] as String?;
    if (key == null || key.isEmpty) {
      throw Exception('طرف مقابل باید یک‌بار وارد گفت‌وگو شود تا کلید امنش ثبت گردد.');
    }
    return key;
  }

  Future<SecretKey> _conversationKey(String localId, String peerId, String conversationId) async {
    final pair = await _localKeyPair(localId);
    final remoteBytes = base64Decode(await _peerPublicKey(peerId));
    final remotePublic = SimplePublicKey(remoteBytes, type: KeyPairType.x25519);
    final shared = await _exchange.sharedSecretKey(keyPair: pair, remotePublicKey: remotePublic);
    return _kdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(conversationId),
      info: utf8.encode('afghanistan-man-direct-chat-v1'),
    );
  }

  Future<EncryptedBytes> encryptBytes({
    required String localId,
    required String peerId,
    required String conversationId,
    required List<int> plaintext,
  }) async {
    await ensurePublished(localId);
    final key = await _conversationKey(localId, peerId, conversationId);
    final box = await _cipher.encrypt(plaintext, secretKey: key, aad: utf8.encode(conversationId));
    return EncryptedBytes(bytes: <int>[...box.cipherText, ...box.mac.bytes], nonce: base64Encode(box.nonce));
  }

  Future<List<int>> decryptBytes({
    required String localId,
    required String peerId,
    required String conversationId,
    required List<int> ciphertext,
    required String nonce,
  }) async {
    final key = await _conversationKey(localId, peerId, conversationId);
    if (ciphertext.length < 16) throw const FormatException('رسانه رمزگذاری‌شده خراب است.');
    final cipherBytes = ciphertext.sublist(0, ciphertext.length - 16);
    final macBytes = ciphertext.sublist(ciphertext.length - 16);
    final box = SecretBox(cipherBytes, nonce: base64Decode(nonce), mac: Mac(macBytes));
    return _cipher.decrypt(box, secretKey: key, aad: utf8.encode(conversationId));
  }

  Future<EncryptedText> encryptText({
    required String localId,
    required String peerId,
    required String conversationId,
    required String plaintext,
  }) async {
    final encrypted = await encryptBytes(localId: localId, peerId: peerId, conversationId: conversationId, plaintext: utf8.encode(plaintext));
    return EncryptedText(ciphertext: base64Encode(encrypted.bytes), nonce: encrypted.nonce);
  }

  Future<String> decryptText({
    required String localId,
    required String peerId,
    required String conversationId,
    required String ciphertext,
    required String nonce,
  }) async {
    final clear = await decryptBytes(localId: localId, peerId: peerId, conversationId: conversationId, ciphertext: base64Decode(ciphertext), nonce: nonce);
    return utf8.decode(clear);
  }

  Future<String> peerFingerprint(String peerId) async {
    final bytes = base64Decode(await _peerPublicKey(peerId));
    final digest = await Sha256().hash(bytes);
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
    return RegExp(r'.{1,4}').allMatches(hex).map((m) => m.group(0)).join(' ');
  }
}
