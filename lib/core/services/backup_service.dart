import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService();
});

class BackupService {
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
}
