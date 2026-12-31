import 'dart:io';

import '../models/indexed_file.dart';
import 'device_file_service.dart';
import 'local_index_database.dart';
import 'text_extraction_service.dart';

class IndexingSummary {
  const IndexingSummary({
    required this.total,
    required this.indexed,
    required this.skipped,
    required this.failed,
  });

  final int total;
  final int indexed;
  final int skipped;
  final int failed;
}

/// Runs local document indexing for user-selected files.
/// Deduplicates entries by normalized path and tracks each file's status.
class IndexingService {
  IndexingService({
    DeviceFileService? deviceFileService,
    TextExtractionService? extractionService,
    LocalIndexDatabase? database,
  })  : _deviceFileService = deviceFileService ?? DeviceFileService(),
        _extractionService = extractionService ?? TextExtractionService(),
        _database = database ?? LocalIndexDatabase();

  final DeviceFileService _deviceFileService;
  final TextExtractionService _extractionService;
  final LocalIndexDatabase _database;

  /// Deterministic ID from normalized path to prevent duplicate database records.
  String _idForPath(String path) =>
      path.trim().toLowerCase().replaceAll(r'\', '/');

  Future<IndexingSummary> indexSelectedFiles({
    void Function(int current, int total, String fileName)? onProgress,
  }) async {
    await _database.init();
    final selections = await _deviceFileService.loadSelections();
    final fileSelections = selections.where((s) => !s.isFolder).toList();

    // Deduplicate input list by normalized path.
    final uniqueByPath = <String, LocalSelection>{};
    for (final selection in fileSelections) {
      uniqueByPath[_idForPath(selection.path)] = selection;
    }

    final items = uniqueByPath.values.toList();
    int indexed = 0;
    int skipped = 0;
    int failed = 0;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      onProgress?.call(i + 1, items.length, item.displayName);

      final id = _idForPath(item.path);
      final nowIso = DateTime.now().toIso8601String();

      if (!item.isSupported) {
        skipped++;
        await _database.upsertRecord(
          IndexedDocumentRecord(
            id: id,
            name: item.displayName,
            path: item.displayLocation,
            extension: item.extension,
            type: item.type,
            sizeBytes: item.sizeBytes,
            createdDate: item.createdDate,
            modifiedDate: item.modifiedDate,
            indexState: IndexState.skipped,
            indexedAt: nowIso,
            errorMessage: 'Unsupported file type (.${item.extension}).',
          ),
        );
        continue;
      }

      final extraction =
          await _extractionService.extractFromFile(File(item.path));

      if (extraction.isSuccess) {
        indexed++;
        final words = extraction.text
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .length;
        await _database.upsertRecord(
          IndexedDocumentRecord(
            id: id,
            name: item.displayName,
            path: item.displayLocation,
            extension: item.extension,
            type: item.type,
            sizeBytes: item.sizeBytes,
            createdDate: item.createdDate,
            modifiedDate: item.modifiedDate,
            extractedText: extraction.text,
            wordCount: words,
            indexState: IndexState.indexed,
            indexedAt: nowIso,
          ),
        );
      } else {
        failed++;
        await _database.upsertRecord(
          IndexedDocumentRecord(
            id: id,
            name: item.displayName,
            path: item.displayLocation,
            extension: item.extension,
            type: item.type,
            sizeBytes: item.sizeBytes,
            createdDate: item.createdDate,
            modifiedDate: item.modifiedDate,
            indexState: extraction.status == ExtractionStatus.unsupported
                ? IndexState.skipped
                : IndexState.failed,
            indexedAt: nowIso,
            errorMessage: extraction.message,
          ),
        );
      }
    }

    return IndexingSummary(
      total: items.length,
      indexed: indexed,
      skipped: skipped,
      failed: failed,
    );
  }
}
