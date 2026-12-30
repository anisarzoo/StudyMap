import 'dart:io';

/// Extension point for opt-in cloud backup providers (e.g. Google Drive
/// `appDataFolder` or Firebase Storage) while keeping StudyMap local-first.
abstract class CloudBackupService {
  bool get isConfigured;
  String get providerName;

  Future<void> uploadBackup(File archiveFile);
  Future<File?> downloadLatestBackup(Directory destinationDir);
  Future<DateTime?> getLastBackupTime();
}

/// Default local-first implementation used until OAuth/SHA-1 credentials are
/// configured in Firebase Console / Google Cloud.
class UnconfiguredCloudBackupService implements CloudBackupService {
  const UnconfiguredCloudBackupService();

  @override
  bool get isConfigured => false;

  @override
  String get providerName => 'Google Drive (not yet configured)';

  @override
  Future<void> uploadBackup(File archiveFile) {
    throw UnsupportedError(
      'Cloud sync requires configuring Android SHA-1 OAuth credentials.',
    );
  }

  @override
  Future<File?> downloadLatestBackup(Directory destinationDir) {
    throw UnsupportedError(
      'Cloud sync requires configuring Android SHA-1 OAuth credentials.',
    );
  }

  @override
  Future<DateTime?> getLastBackupTime() async => null;
}

