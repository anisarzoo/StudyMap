import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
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

  /// Imports a local Drift SQLite database backup.
  Future<bool> importDatabase() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result != null && result.files.single.path != null) {
        final importedFile = File(result.files.single.path!);
        
        // Very basic validation - check if it's a sqlite database by extension or name
        // (In a real app, you might want to open it and verify the schema)
        if (!importedFile.path.endsWith('.sqlite') && !importedFile.path.endsWith('.db')) {
           // We'll allow it anyway in case it lost extension, but it's risky
        }

        final dbFolder = await getApplicationDocumentsDirectory();
        final dbFile = File(p.join(dbFolder.path, 'studymap.sqlite'));
        
        // Overwrite existing database
        await importedFile.copy(dbFile.path);
        
        return true;
      }
      return false;
    } catch (e) {
      throw Exception('Failed to import database: $e');
    }
  }
}

