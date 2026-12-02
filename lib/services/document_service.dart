import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../core/constants/app_constants.dart';

/// Manages local file storage for LifeVault documents.
class DocumentStorageService {
  DocumentStorageService._internal();
  static final DocumentStorageService instance =
      DocumentStorageService._internal();

  Directory? _storageDir;

  Future<Directory> get storageDir async {
    if (_storageDir != null) return _storageDir!;
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(
      p.join(appDir.path, AppConstants.documentStorageDirName),
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _storageDir = dir;
    return dir;
  }

  /// Copy a file into LifeVault's storage and return the new path.
  Future<String> saveFile(String sourcePath, String fileName) async {
    if (kIsWeb) return sourcePath; // Web: return path as-is (blob URL)
    final dir = await storageDir;
    final ext = p.extension(sourcePath);
    final safeName = '${DateTime.now().millisecondsSinceEpoch}_$fileName$ext';
    final dest = p.join(dir.path, safeName);
    await File(sourcePath).copy(dest);
    return dest;
  }

  /// Compress an image and save to LifeVault storage.
  Future<String?> saveCompressedImage(
    String sourcePath,
    String fileName,
  ) async {
    if (kIsWeb) return sourcePath; // Web: return path as-is
    final dir = await storageDir;
    final destPath = p.join(
      dir.path,
      '${DateTime.now().millisecondsSinceEpoch}_$fileName.jpg',
    );
    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      destPath,
      quality: 80,
      minWidth: 1080,
      minHeight: 1080,
    );
    return result?.path;
  }

  /// Delete a stored file
  Future<void> deleteFile(String filePath) async {
    if (kIsWeb) return; // Web: nothing to delete on disk
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Get file size in bytes
  Future<int> getFileSize(String filePath) async {
    if (kIsWeb) return 0;
    final file = File(filePath);
    if (!await file.exists()) return 0;
    return await file.length();
  }

  /// Check if a file exists
  Future<bool> fileExists(String filePath) async {
    if (kIsWeb) return false;
    return File(filePath).exists();
  }

  /// Determine file type from extension
  static String? getFileType(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    if (ext == '.pdf') return 'pdf';
    if (['.jpg', '.jpeg', '.png', '.webp', '.heic'].contains(ext)) {
      return 'image';
    }
    return null;
  }
}
