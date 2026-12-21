import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref);
});

class BackupService {
  final Ref _ref;
  static const _sqliteHeader = 'SQLite format 3\u0000';
  static const _requiredTables = [
    'subjects',
    'sections',
    'topics',
    'study_sessions',
  ];

  BackupService(this._ref);

  Future<File> _getDbFile() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    return File(p.join(dbFolder.path, 'studymap.sqlite'));
  }

  /// Exports a WAL-checkpointed snapshot of the local Drift SQLite database
  /// using the OS share sheet. Returns `true` if shared.
  Future<bool> exportDatabase() async {
    final db = _ref.read(databaseProvider);
    await db.checkpointWal();

    final dbFile = await _getDbFile();
    if (!await dbFile.exists()) {
      throw Exception('Database file not found.');
    }

    final tempDir = await getTemporaryDirectory();
    final exportPath = p.join(
      tempDir.path,
      'studymap_backup_${DateTime.now().millisecondsSinceEpoch}.sqlite',
    );
    final exportFile = await dbFile.copy(exportPath);

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(exportFile.path)],
          text: 'StudyMap Database Backup',
        ),
      );
      return true;
    } finally {
      if (await exportFile.exists()) {
        try {
          await exportFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Validates and safely imports a SQLite backup file, closing the active DB,
  /// cleaning WAL/SHM sidecars, swapping the file atomically, and invalidating
  /// [databaseProvider] so the UI refreshes immediately.
  Future<bool> importDatabase() async {
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty || picked.first.path == null) {
      return false; // User cancelled
    }

    final importedFile = File(picked.first.path!);
    if (!await importedFile.exists()) {
      throw Exception('Selected backup file could not be accessed.');
    }

    await _validateSqliteBackup(importedFile);

    final dbFile = await _getDbFile();
    final walFile = File('${dbFile.path}-wal');
    final shmFile = File('${dbFile.path}-shm');
    final rollbackFile = File('${dbFile.path}.bak');

    final db = _ref.read(databaseProvider);
    try {
      await db.checkpointWal();
    } catch (_) {}
    await db.close();

    var movedOriginal = false;
    try {
      if (await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
      if (await dbFile.exists()) {
        await dbFile.rename(rollbackFile.path);
        movedOriginal = true;
      }
      if (await walFile.exists()) await walFile.delete();
      if (await shmFile.exists()) await shmFile.delete();

      await importedFile.copy(dbFile.path);

      if (await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
      return true;
    } catch (e) {
      if (movedOriginal && await rollbackFile.exists()) {
        if (await dbFile.exists()) await dbFile.delete();
        await rollbackFile.rename(dbFile.path);
      }
      rethrow;
    } finally {
      _ref.invalidate(databaseProvider);
    }
  }

  Future<void> _validateSqliteBackup(File file) async {
    final length = await file.length();
    if (length < 100) {
      throw Exception('Selected file is not a valid StudyMap backup.');
    }

    final raf = await file.open();
    Uint8List headerBytes;
    try {
      headerBytes = await raf.read(16);
    } finally {
      await raf.close();
    }

    final header = String.fromCharCodes(headerBytes);
    if (header != _sqliteHeader) {
      throw Exception('Selected file is not a valid SQLite database.');
    }

    // Probe schema using a temporary read-only Drift connection.
    final probeDb = AppDatabase.forTesting(NativeDatabase(file));
    try {
      final rows = await probeDb
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      final tables = rows.map((r) => r.read<String>('name')).toSet();
      for (final requiredTable in _requiredTables) {
        if (!tables.contains(requiredTable)) {
          throw Exception(
            'Selected database does not look like a StudyMap backup.',
          );
        }
      }
    } finally {
      await probeDb.close();
    }
  }
}
