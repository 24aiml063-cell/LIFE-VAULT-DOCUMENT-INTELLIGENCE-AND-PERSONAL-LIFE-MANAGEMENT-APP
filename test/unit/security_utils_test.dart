import 'package:flutter_test/flutter_test.dart';
import 'package:life_vault/core/utils/security_utils.dart';

void main() {
  group('SecurityUtils.hashPassword', () {
    test('returns a non-empty SHA-256 hex string', () {
      final hash = SecurityUtils.hashPassword('mypassword');
      expect(hash, isNotEmpty);
      // SHA-256 produces 64 hex characters
      expect(hash.length, 64);
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(hash), isTrue);
    });

    test('different passwords produce different hashes', () {
      final hash1 = SecurityUtils.hashPassword('password1');
      final hash2 = SecurityUtils.hashPassword('password2');
      expect(hash1, isNot(equals(hash2)));
    });

    test('same password always produces same hash (deterministic)', () {
      const pwd = 'deterministic_test_password';
      final hash1 = SecurityUtils.hashPassword(pwd);
      final hash2 = SecurityUtils.hashPassword(pwd);
      expect(hash1, equals(hash2));
    });

    test('hash never equals plain text', () {
      const pwd = 'plaintext';
      final hash = SecurityUtils.hashPassword(pwd);
      expect(hash, isNot(equals(pwd)));
    });
  });

  group('SecurityUtils.verifyPassword', () {
    test('correct password verifies successfully', () {
      const pwd = 'mySecretPassword123';
      final hash = SecurityUtils.hashPassword(pwd);
      expect(SecurityUtils.verifyPassword(pwd, hash), isTrue);
    });

    test('wrong password does not verify', () {
      const pwd = 'mySecretPassword123';
      final hash = SecurityUtils.hashPassword(pwd);
      expect(SecurityUtils.verifyPassword('wrongPassword', hash), isFalse);
    });

    test('empty string password verifies against its own hash', () {
      const pwd = '';
      final hash = SecurityUtils.hashPassword(pwd);
      expect(SecurityUtils.verifyPassword(pwd, hash), isTrue);
    });

    test('case-sensitive: different case does not verify', () {
      const pwd = 'Password123';
      final hash = SecurityUtils.hashPassword(pwd);
      expect(SecurityUtils.verifyPassword('password123', hash), isFalse);
    });
  });
}
