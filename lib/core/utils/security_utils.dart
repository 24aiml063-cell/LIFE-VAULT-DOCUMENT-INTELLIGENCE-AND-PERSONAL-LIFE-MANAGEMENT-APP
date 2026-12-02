import 'package:crypto/crypto.dart';
import 'dart:convert';

class SecurityUtils {
  SecurityUtils._();

  /// Hash a password using SHA-256 (suitable for local auth prototype)
  /// Note: For production, use bcrypt or Argon2 with a proper backend.
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify a password against its hash
  static bool verifyPassword(String password, String hash) {
    return hashPassword(password) == hash;
  }

  /// Validates email format
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email.trim());
  }

  /// Validates password strength (min 8 chars, 1 uppercase, 1 digit)
  static PasswordStrength checkPasswordStrength(String password) {
    if (password.length < 6) return PasswordStrength.weak;
    if (password.length < 8) return PasswordStrength.fair;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasDigit = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    if (hasUpper && hasDigit && hasSpecial) return PasswordStrength.strong;
    if (hasUpper && hasDigit) return PasswordStrength.good;
    return PasswordStrength.fair;
  }
}

enum PasswordStrength { weak, fair, good, strong }
