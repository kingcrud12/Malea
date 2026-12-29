import 'package:encrypt/encrypt.dart';
import '../config/secrets.dart';

class EncryptionService {
  static final _key = Key.fromUtf8(Secrets.chatEncryptionKey);

  /// Encrypts a plain text string with a fresh random IV.
  /// The IV is stored alongside the ciphertext ("ivBase64:cipherBase64")
  /// since it isn't secret and must be unique per message.
  static String encrypt(String text) {
    if (text.isEmpty) return "";

    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(_key));
    final cipherText = encrypter.encrypt(text, iv: iv);
    return '${iv.base64}:${cipherText.base64}';
  }

  /// Decrypts a "ivBase64:cipherBase64" string produced by [encrypt].
  static String decrypt(String cipherText) {
    if (cipherText.isEmpty) return "";

    try {
      final parts = cipherText.split(':');
      if (parts.length != 2) return "[Message sécurisé]";

      final iv = IV.fromBase64(parts[0]);
      final encrypter = Encrypter(AES(_key));
      return encrypter.decrypt64(parts[1], iv: iv);
    } catch (e) {
      // If decryption fails (e.g. old message using the previous scheme), show a placeholder
      return "[Message sécurisé]";
    }
  }
}
