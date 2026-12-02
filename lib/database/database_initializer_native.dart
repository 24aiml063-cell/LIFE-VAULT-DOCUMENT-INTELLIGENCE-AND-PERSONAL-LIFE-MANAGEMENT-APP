import 'dart:io' show Platform;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Native (desktop + mobile) database initializer.
class DatabaseInitializer {
  DatabaseInitializer._();

  static Future<void> initialize() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    // Android / iOS: sqflite works natively, no extra setup needed.
  }
}
