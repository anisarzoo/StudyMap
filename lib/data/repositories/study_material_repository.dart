import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/study_material.dart' as domain;

final studyMaterialRepositoryProvider =
    Provider<StudyMaterialRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return StudyMaterialRepository(db);
});

final topicMaterialsStreamProvider =
    StreamProvider.family<List<domain.StudyMaterial>, String>((ref, topicId) {
  return ref
      .watch(studyMaterialRepositoryProvider)
      .watchMaterialsForTopic(topicId);
});

class StudyMaterialRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  StudyMaterialRepository(this._db);

  Stream<List<domain.StudyMaterial>> watchMaterialsForTopic(String topicId) {
    return (_db.select(_db.studyMaterials)
          ..where((tbl) => tbl.topicId.equals(topicId))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.createdAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map((rows) => rows.map(_mapToDomain).toList());
  }

  Future<List<domain.StudyMaterial>> getMaterialsForTopic(
      String topicId) async {
    final rows = await (_db.select(_db.studyMaterials)
          ..where((tbl) => tbl.topicId.equals(topicId))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.createdAt, mode: drift.OrderingMode.desc)
          ]))
        .get();

    return rows.map(_mapToDomain).toList();
  }

  static String normalizeAndValidateUrl(String rawUrl) {
    var formattedUrl = rawUrl.trim();
    if (formattedUrl.isEmpty) {
      throw const FormatException('Please enter a valid URL.');
    }
    if (!formattedUrl.startsWith('http://') &&
        !formattedUrl.startsWith('https://')) {
      if (formattedUrl.contains('://')) {
        throw const FormatException(
            'Only http:// and https:// links are supported.');
      }
      formattedUrl = 'https://$formattedUrl';
    }
    final uri = Uri.tryParse(formattedUrl);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      throw const FormatException('Please enter a valid web address.');
    }
    return uri.toString();
  }

  Future<domain.StudyMaterial> addLocalFile({
    required String topicId,
    required String sourceFilePath,
    String? customTitle,
  }) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw Exception('Source file does not exist.');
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

    final safeFileName = '${id}_$fileName';
    final targetPath = p.join(targetDir.path, safeFileName);
    await sourceFile.copy(targetPath);

    final relativeUri = p.join('materials', topicId, safeFileName);
    final now = nowUtc();

    try {
      await _db.into(_db.studyMaterials).insert(
            StudyMaterialsCompanion.insert(
              id: id,
              topicId: topicId,
              title: title,
              type: StudyMaterialType.localFile.index,
              uri: relativeUri,
              fileSizeBytes: drift.Value(fileSize),
              fileExtension: drift.Value(ext),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } catch (_) {
      final copied = File(targetPath);
      if (await copied.exists()) {
        try {
          await copied.delete();
        } catch (_) {}
      }
      rethrow;
    }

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
    final formattedUrl = normalizeAndValidateUrl(url);
    final id = _uuid.v4();
    final now = nowUtc();

    await _db.into(_db.studyMaterials).insert(
          StudyMaterialsCompanion.insert(
            id: id,
            topicId: topicId,
            title: title.trim(),
            type: StudyMaterialType.webLink.index,
            uri: formattedUrl,
            fileSizeBytes: const drift.Value(null),
            fileExtension: const drift.Value(null),
            createdAt: now,
            updatedAt: now,
          ),
        );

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

  Future<void> renameMaterial(String id, String newTitle) async {
    await (_db.update(_db.studyMaterials)..where((t) => t.id.equals(id))).write(
      StudyMaterialsCompanion(
        title: drift.Value(newTitle.trim()),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> updateLastPage(String id, int? page) async {
    await (_db.update(_db.studyMaterials)..where((t) => t.id.equals(id))).write(
      StudyMaterialsCompanion(
        lastPage: drift.Value(page),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> deleteMaterial(domain.StudyMaterial material) async {
    await (_db.delete(_db.studyMaterials)
          ..where((tbl) => tbl.id.equals(material.id)))
        .go();

    if (material.type == StudyMaterialType.localFile) {
      await deleteLocalFiles([material.uri]);
    }
  }

  Future<void> deleteLocalFiles(List<String> relativeUris) async {
    if (relativeUris.isEmpty) return;
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      for (final relativeUri in relativeUris) {
        try {
          final file = File(p.join(appDocDir.path, relativeUri));
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<OpenResult?> openMaterial(domain.StudyMaterial material) async {
    if (material.type == StudyMaterialType.webLink) {
      final uri = Uri.parse(material.uri);
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Could not open link.');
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
      lastPage: row.lastPage,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
