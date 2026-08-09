import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService();
});

class BackupService {
  static const _channel = MethodChannel('studymap/file_picker');

  /// Exports the local Drift SQLite database using the native OS Share Sheet.
  Future<void> exportDatabase() async {
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dbFolder.path, 'studymap.sqlite'));
      
      if (!await dbFile.exists()) {
        throw Exception('Database file not found.');
      }

      // ignore: deprecated_member_use
      await Share.shareXFiles(
        [XFile(dbFile.path)], 
        text: 'StudyMap Database Backup',
      );
    } catch (e) {
      throw Exception('Failed to export database: $e');
    }
  }

  /// Imports a local Drift SQLite database backup using native file picker intent.
  Future<bool> importDatabase() async {
    try {
      // Invoke the native Android file picker via MethodChannel
      final String? pickedPath = await _channel.invokeMethod<String>('pickFile');
      
      if (pickedPath == null) {
        return false; // User cancelled
      }

      final importedFile = File(pickedPath);
      if (!await importedFile.exists()) {
        return false;
      }

      final dbFolder = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dbFolder.path, 'studymap.sqlite'));
      
      // Overwrite existing database
      await importedFile.copy(dbFile.path);
      
      return true;
    } on PlatformException {
      // Fallback: if the native channel isn't available, return false gracefully
      throw Exception('File picker is not available on this platform.');
    } catch (e) {
      throw Exception('Failed to import database: $e');
    }
  }
}
