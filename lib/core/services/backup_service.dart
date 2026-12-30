import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import '../constants/app_info.dart';
import '../utils/date_utils.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref);
});

class AutoBackupInfo {
  final File file;
  final String name;
  final DateTime createdAt;
  final int sizeBytes;

  const AutoBackupInfo({
    required this.file,
    required this.name,
    required this.createdAt,
    required this.sizeBytes,
  });
}

class BackupService {
  final Ref _ref;
  static const _sqliteHeader = 'SQLite format 3\u0000';
  static const _requiredTables = [
    'subjects',
    'sections',
    'topics',
    'study_sessions',
  ];
  static const int _maxAutoBackups = 3;

  BackupService(this._ref);

  Future<Directory> _getAppDocDir() => getApplicationDocumentsDirectory();

  Future<File> _getDbFile() async {
    final dbFolder = await _getAppDocDir();
    return File(p.join(dbFolder.path, 'studymap.sqlite'));
  }

  Future<Directory> _getMaterialsDir() async {
    final dbFolder = await _getAppDocDir();
    return Directory(p.join(dbFolder.path, 'materials'));
  }

  Future<Directory> _getAutoBackupsDir() async {
    final dbFolder = await _getAppDocDir();
    return Directory(p.join(dbFolder.path, 'auto_backups'));
  }

  /// Creates a `.zip` archive containing a WAL-checkpointed `studymap.sqlite`,
  /// all copied files under `materials/`, and a `manifest.json`.
  Future<File> createBackupArchive(File targetZip) async {
    final db = _ref.read(databaseProvider);
    await db.checkpointWal();

    final dbFile = await _getDbFile();
    if (!await dbFile.exists()) {
      throw Exception('Database file not found.');
    }

    final encoder = ZipFileEncoder();
    encoder.create(targetZip.path);
    try {
      await encoder.addFile(dbFile, 'studymap.sqlite');

      final manifest = jsonEncode({
        'app': AppInfo.appName,
        'version': AppInfo.version,
        'schemaVersion': db.schemaVersion,
        'createdAtUtc': nowUtc().toIso8601String(),
      });
      final manifestBytes = utf8.encode(manifest);
      encoder.addArchiveFile(
        ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
      );

      final materialsDir = await _getMaterialsDir();
      if (await materialsDir.exists()) {
        await for (final entity in materialsDir.list(recursive: true)) {
          if (entity is File) {
            final rel = p
                .relative(entity.path, from: (await _getAppDocDir()).path)
                .replaceAll('\\', '/');
            await encoder.addFile(entity, rel);
          }
        }
      }
    } finally {
      encoder.closeSync();
    }

    return targetZip;
  }

  /// Exports a full `.zip` backup (database + study materials) via share sheet.
  Future<bool> exportDatabase() async {
    final tempDir = await getTemporaryDirectory();
    final zipPath = p.join(
      tempDir.path,
      'studymap_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
    );
    final zipFile = await createBackupArchive(File(zipPath));

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(zipFile.path)],
          text: 'StudyMap Full Backup (Database + Materials)',
        ),
      );
      return true;
    } finally {
      if (await zipFile.exists()) {
        try {
          await zipFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Keeps up to 3 automatic rolling daily `.zip` snapshots locally.
  Future<void> runAutoBackupIfDue() async {
    try {
      final dbFile = await _getDbFile();
      if (!await dbFile.exists()) return;

      final dir = await _getAutoBackupsDir();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final today = startOfLocalDay(DateTime.now());
      final existing = await listAutoBackups();
      if (existing.isNotEmpty && isSameCalendarDay(existing.first.createdAt, today)) {
        return;
      }

      final stamp =
          '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      final target = File(p.join(dir.path, 'studymap_auto_$stamp.zip'));
      await createBackupArchive(target);

      final updated = await listAutoBackups();
      if (updated.length > _maxAutoBackups) {
        for (final old in updated.skip(_maxAutoBackups)) {
          try {
            await old.file.delete();
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('Auto-backup skipped: $e');
    }
  }

  Future<List<AutoBackupInfo>> listAutoBackups() async {
    final dir = await _getAutoBackupsDir();
    if (!await dir.exists()) return const [];

    final items = <AutoBackupInfo>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.zip')) {
        final stat = await entity.stat();
        items.add(
          AutoBackupInfo(
            file: entity,
            name: p.basename(entity.path),
            createdAt: stat.modified,
            sizeBytes: stat.size,
          ),
        );
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  /// Picks and restores either a `.zip` full backup or legacy `.sqlite` file.
  Future<bool> importDatabase() async {
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty || picked.first.path == null) {
      return false;
    }

    final file = File(picked.first.path!);
    if (!await file.exists()) {
      throw Exception('Selected backup file could not be accessed.');
    }

    return restoreFromFile(file);
  }

  Future<bool> restoreFromFile(File sourceFile) async {
    final ext = p.extension(sourceFile.path).toLowerCase();
    if (ext == '.zip') {
      return _restoreFromZip(sourceFile);
    }
    return _restoreFromSqlite(sourceFile);
  }

  Future<bool> _restoreFromZip(File zipFile) async {
    final tempDir = await getTemporaryDirectory();
    final extractDir = Directory(
      p.join(
        tempDir.path,
        'studymap_restore_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    await extractDir.create(recursive: true);

    try {
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      File? extractedDb;
      final extractedMaterials = <MapEntry<String, File>>[];

      for (final file in archive) {
        if (!file.isFile) continue;
        final safeName = p.normalize(file.name).replaceAll('\\', '/');
        if (safeName.startsWith('/') || safeName.contains('..')) {
          continue; // Zip-slip protection
        }

        final outPath = p.join(extractDir.path, safeName);
        final outFile = File(outPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);

        if (safeName == 'studymap.sqlite') {
          extractedDb = outFile;
        } else if (safeName.startsWith('materials/')) {
          extractedMaterials.add(MapEntry(safeName, outFile));
        }
      }

      if (extractedDb == null) {
        throw Exception('Backup archive does not contain studymap.sqlite.');
      }

      await _validateSqliteBackup(extractedDb);
      await _swapDatabaseFile(extractedDb);

      final appDocDir = await _getAppDocDir();
      final materialsDir = await _getMaterialsDir();
      if (extractedMaterials.isNotEmpty) {
        if (!await materialsDir.exists()) {
          await materialsDir.create(recursive: true);
        }
        for (final entry in extractedMaterials) {
          final destPath = p.join(appDocDir.path, entry.key);
          final destFile = File(destPath);
          await destFile.parent.create(recursive: true);
          await entry.value.copy(destFile.path);
        }
      }

      return true;
    } finally {
      if (await extractDir.exists()) {
        try {
          await extractDir.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  Future<bool> _restoreFromSqlite(File importedFile) async {
    await _validateSqliteBackup(importedFile);
    await _swapDatabaseFile(importedFile);
    return true;
  }

  Future<void> _swapDatabaseFile(File sourceDbFile) async {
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

      await sourceDbFile.copy(dbFile.path);

      if (await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
    } catch (_) {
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
