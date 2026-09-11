import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/study_material.dart' as domain;

final studyMaterialRepositoryProvider = Provider<StudyMaterialRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return StudyMaterialRepository(db);
});

final topicMaterialsStreamProvider = StreamProvider.family<List<domain.StudyMaterial>, String>((ref, topicId) {
  return ref.watch(studyMaterialRepositoryProvider).watchMaterialsForTopic(topicId);
});

class StudyMaterialRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  StudyMaterialRepository(this._db);

  Stream<List<domain.StudyMaterial>> watchMaterialsForTopic(String topicId) {
    return (_db.select(_db.studyMaterials)
          ..where((tbl) => tbl.topicId.equals(topicId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.createdAt, mode: drift.OrderingMode.desc)]))
        .watch()
        .map((rows) => rows.map(_mapToDomain).toList());
  }

  Future<List<domain.StudyMaterial>> getMaterialsForTopic(String topicId) async {
    final rows = await (_db.select(_db.studyMaterials)
          ..where((tbl) => tbl.topicId.equals(topicId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.createdAt, mode: drift.OrderingMode.desc)]))
        .get();

    return rows.map(_mapToDomain).toList();
  }

  Future<domain.StudyMaterial> addLocalFile({
    required String topicId,
    required String sourceFilePath,
    String? customTitle,
  }) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw Exception('Source file does not exist: $sourceFilePath');
    }

    final id = _uuid.v4();
    final fileName = p.basename(sourceFilePath);
    final ext = p.extension(sourceFilePath).replaceFirst('.', '').toLowerCase();
    final fileSize = await sourceFile.length();
    final title = (customTitle != null && customTitle.trim().isNotEmpty)
        ? customTitle.trim()
        : p.basenameWithoutExtension(sourceFilePath);

    final appDocDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(appDocDir.path, 'materials', topicId));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    // Save with unique prefix to avoid collision
    final safeFileName = '${id}_$fileName';
    final targetPath = p.join(targetDir.path, safeFileName);
    await sourceFile.copy(targetPath);

    // Store relative path so it remains valid across app lifecycle/updates
    final relativeUri = p.join('materials', topicId, safeFileName);
    final now = DateTime.now();

    final companion = StudyMaterialsCompanion.insert(
      id: id,
      topicId: topicId,
      title: title,
      type: StudyMaterialType.localFile.index,
      uri: relativeUri,
      fileSizeBytes: drift.Value(fileSize),
      fileExtension: drift.Value(ext),
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.studyMaterials).insert(companion);

    return domain.StudyMaterial(
      id: id,
      topicId: topicId,
      title: title,
      type: StudyMaterialType.localFile,
      uri: relativeUri,
      fileSizeBytes: fileSize,
      fileExtension: ext,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<domain.StudyMaterial> addWebLink({
    required String topicId,
    required String title,
    required String url,
  }) async {
    var formattedUrl = url.trim();
    if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
      formattedUrl = 'https://$formattedUrl';
    }

    final id = _uuid.v4();
    final now = DateTime.now();

    final companion = StudyMaterialsCompanion.insert(
      id: id,
      topicId: topicId,
      title: title.trim(),
      type: StudyMaterialType.webLink.index,
      uri: formattedUrl,
      fileSizeBytes: const drift.Value(null),
      fileExtension: const drift.Value(null),
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.studyMaterials).insert(companion);

    return domain.StudyMaterial(
      id: id,
      topicId: topicId,
      title: title.trim(),
      type: StudyMaterialType.webLink,
      uri: formattedUrl,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> deleteMaterial(domain.StudyMaterial material) async {
    if (material.type == StudyMaterialType.localFile) {
      try {
        final appDocDir = await getApplicationDocumentsDirectory();
        final fullPath = p.join(appDocDir.path, material.uri);
        final file = File(fullPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // Silently ignore if file already missing on disk
      }
    }

    await (_db.delete(_db.studyMaterials)..where((tbl) => tbl.id.equals(material.id))).go();
  }

  Future<OpenResult?> openMaterial(domain.StudyMaterial material) async {
    if (material.type == StudyMaterialType.webLink) {
      final uri = Uri.parse(material.uri);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('Could not launch URL: ${material.uri}');
      }
      return null;
    } else {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fullPath = p.join(appDocDir.path, material.uri);
      final file = File(fullPath);
      if (!await file.exists()) {
        throw Exception('File not found on device.');
      }
      return OpenFilex.open(fullPath);
    }
  }

  domain.StudyMaterial _mapToDomain(StudyMaterial row) {
    return domain.StudyMaterial(
      id: row.id,
      topicId: row.topicId,
      title: row.title,
      type: StudyMaterialType.values[row.type],
      uri: row.uri,
      fileSizeBytes: row.fileSizeBytes,
      fileExtension: row.fileExtension,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
