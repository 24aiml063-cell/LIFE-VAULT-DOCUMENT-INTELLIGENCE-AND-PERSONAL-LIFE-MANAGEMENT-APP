import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite_common/sqflite.dart';

/// Web database initializer using IndexedDB + WebAssembly SQLite.
class DatabaseInitializer {
  DatabaseInitializer._();

  static Future<void> initialize() async {
    databaseFactory = databaseFactoryFfiWeb;
  }
}
