import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EncryptedText {
  final String ciphertext;
  final String nonce;
  const EncryptedText({required this.ciphertext, required this.nonce});
}

class E2eeService {
  static final _exchange = X25519();
  static final _kdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  static final _cipher = AesGcm.with256bits();
  static const _storage = FlutterSecureStorage();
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

  Future<EncryptedText> encryptText({
    required String localId,
    required String peerId,
    required String conversationId,
    required String plaintext,
  }) async {
    await ensurePublished(localId);
    final key = await _conversationKey(localId, peerId, conversationId);
    final box = await _cipher.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      aad: utf8.encode(conversationId),
    );
    final combined = <int>[...box.cipherText, ...box.mac.bytes];
    return EncryptedText(
      ciphertext: base64Encode(combined),
      nonce: base64Encode(box.nonce),
    );
  }

  Future<String> decryptText({
    required String localId,
    required String peerId,
    required String conversationId,
    required String ciphertext,
    required String nonce,
  }) async {
    final key = await _conversationKey(localId, peerId, conversationId);
    final combined = base64Decode(ciphertext);
    if (combined.length < 16) throw const FormatException('پیام رمزگذاری‌شده خراب است.');
    final cipherBytes = combined.sublist(0, combined.length - 16);
    final macBytes = combined.sublist(combined.length - 16);
    final box = SecretBox(
      cipherBytes,
      nonce: base64Decode(nonce),
      mac: Mac(macBytes),
    );
    final clear = await _cipher.decrypt(
      box,
      secretKey: key,
      aad: utf8.encode(conversationId),
    );
    return utf8.decode(clear);
  }

  Future<String> peerFingerprint(String peerId) async {
    final bytes = base64Decode(await _peerPublicKey(peerId));
    final digest = await Sha256().hash(bytes);
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
    return RegExp(r'.{1,4}').allMatches(hex).map((m) => m.group(0)).join(' ');
  }
}
