import 'dart:io';

import '../models/indexed_file.dart';
import 'device_file_service.dart';
import 'local_index_database.dart';
import 'text_extraction_service.dart';

class FolderSyncReport {
  const FolderSyncReport({
    required this.added,
    required this.updated,
    required this.renamed,
    required this.deleted,
    required this.total,
  });

  final int added;
  final int updated;
  final int renamed;
  final int deleted;
  final int total;
}

/// Checks permitted local folders for added, changed, renamed, or deleted files
/// and keeps [LocalIndexDatabase] in sync without duplicate entries.
class FolderSyncService {
  FolderSyncService({
    DeviceFileService? deviceFileService,
    LocalIndexDatabase? database,
    TextExtractionService? extractionService,
  })  : _deviceFileService = deviceFileService ?? DeviceFileService(),
        _database = database ?? LocalIndexDatabase(),
        _extractionService = extractionService ?? TextExtractionService();

  final DeviceFileService _deviceFileService;
  final LocalIndexDatabase _database;
  final TextExtractionService _extractionService;

  String _idForPath(String path) =>
      path.trim().toLowerCase().replaceAll(r'\', '/');

  Future<FolderSyncReport> syncPermittedFolders({bool forceReindex = false}) async {
    await _database.init();
    final selections = await _deviceFileService.loadSelections();
    final folders = selections.where((s) => s.isFolder).toList();

    final existingResult = await _database.getAllRecords();
    final existingRecords = existingResult.data ?? [];
    final existingById = {for (final r in existingRecords) r.id: r};

    final discoveredFiles = <String, File>{};
    for (final folder in folders) {
      final dir = Directory(folder.path);
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          final id = _idForPath(entity.path);
          discoveredFiles[id] = entity;
        }
      }
    }

    int added = 0;
    int updated = 0;
    int renamed = 0;
    int deleted = 0;

    // Detect deleted entries (previously indexed from scanned folders but missing now)
    final deletedIds = <String>[];
    final deletedSizes = <int, IndexedDocumentRecord>{};
    for (final record in existingRecords) {
      if (!discoveredFiles.containsKey(record.id)) {
        deletedIds.add(record.id);
        if (record.sizeBytes != null) {
          deletedSizes[record.sizeBytes!] = record;
        }
      }
    }

    // Add, update, or detect renames
    for (final entry in discoveredFiles.entries) {
      final id = entry.key;
      final file = entry.value;
      final stat = await file.stat();
      final name = file.path.split(RegExp(r'[/\\]+')).last;
      final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
      final modIso = stat.modified.toIso8601String();
      final existing = existingById[id];

      final needsIndex = forceReindex ||
          existing == null ||
          existing.modifiedDate != modIso ||
          existing.sizeBytes != stat.size;

      if (!needsIndex) continue;

      if (existing == null) {
        if (deletedSizes.containsKey(stat.size)) {
          renamed++;
        } else {
          added++;
        }
      } else {
        updated++;
      }

      if (!SupportedFileTypes.isExtensionSupported(ext)) {
        await _database.upsertRecord(
          IndexedDocumentRecord(
            id: id,
            name: name,
            path: file.path,
            extension: ext,
            type: SupportedFileTypes.typeLabelForExtension(ext),
            sizeBytes: stat.size,
            modifiedDate: modIso,
            indexState: IndexState.skipped,
            indexedAt: DateTime.now().toIso8601String(),
            errorMessage: 'Unsupported file type (.$ext).',
          ),
        );
        continue;
      }

      final extraction = await _extractionService.extractFromFile(file);
      final words = extraction.isSuccess
          ? extraction.text
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length
          : 0;

      await _database.upsertRecord(
        IndexedDocumentRecord(
          id: id,
          name: name,
          path: file.path,
          extension: ext,
          type: SupportedFileTypes.typeLabelForExtension(ext),
          sizeBytes: stat.size,
          modifiedDate: modIso,
          extractedText: extraction.text,
          wordCount: words,
          indexState:
              extraction.isSuccess ? IndexState.indexed : IndexState.failed,
          indexedAt: DateTime.now().toIso8601String(),
          errorMessage: extraction.isSuccess ? null : extraction.message,
        ),
      );
    }

    for (final id in deletedIds) {
      await _database.deleteRecord(id);
      deleted++;
    }

    return FolderSyncReport(
      added: added,
      updated: updated,
      renamed: renamed,
      deleted: deleted,
      total: discoveredFiles.length,
    );
  }

  /// Manual full re-index across all permitted local folders.
  Future<FolderSyncReport> manualReindex() =>
      syncPermittedFolders(forceReindex: true);
}
