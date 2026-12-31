import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum IndexState {
  indexed,
  pending,
  failed,
  skipped,
}

class IndexedDocumentRecord {
  const IndexedDocumentRecord({
    required this.id,
    required this.name,
    required this.path,
    required this.extension,
    required this.type,
    required this.indexState,
    required this.indexedAt,
    this.sizeBytes,
    this.createdDate,
    this.modifiedDate,
    this.extractedText = '',
    this.wordCount = 0,
    this.errorMessage,
  });

  final String id;
  final String name;
  final String path;
  final String extension;
  final String type;
  final int? sizeBytes;
  final String? createdDate;
  final String? modifiedDate;
  final String extractedText;
  final int wordCount;
  final IndexState indexState;
  final String indexedAt;
  final String? errorMessage;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'extension': extension,
        'type': type,
        'sizeBytes': sizeBytes,
        'createdDate': createdDate,
        'modifiedDate': modifiedDate,
        'extractedText': extractedText,
        'wordCount': wordCount,
        'indexState': indexState.name,
        'indexedAt': indexedAt,
        'errorMessage': errorMessage,
      };

  factory IndexedDocumentRecord.fromJson(Map<String, dynamic> json) {
    final stateName = json['indexState'] as String? ?? 'pending';
    final state = IndexState.values.firstWhere(
      (s) => s.name == stateName,
      orElse: () => IndexState.pending,
    );

    return IndexedDocumentRecord(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled file',
      path: json['path'] as String? ?? 'Unknown location',
      extension: json['extension'] as String? ?? '',
      type: json['type'] as String? ?? 'Unknown',
      sizeBytes: json['sizeBytes'] is int ? json['sizeBytes'] as int : null,
      createdDate: json['createdDate'] as String?,
      modifiedDate: json['modifiedDate'] as String?,
      extractedText: json['extractedText'] as String? ?? '',
      wordCount: json['wordCount'] is int ? json['wordCount'] as int : 0,
      indexState: state,
      indexedAt: json['indexedAt'] as String? ?? '',
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

class DatabaseResult<T> {
  const DatabaseResult.success(this.data)
      : error = null,
        isSuccess = true;

  const DatabaseResult.failure(this.error)
      : data = null,
        isSuccess = false;

  final T? data;
  final String? error;
  final bool isSuccess;
}

/// On-device document database backed by [SharedPreferences].
/// Stores file details, extracted text, and indexing status strictly locally.
class LocalIndexDatabase {
  static const int schemaVersion = 1;
  static const String _metaKey = 'secondbrain_db_meta_v1';
  static const String _recordsKey = 'secondbrain_db_records_v1';

  bool _initialized = false;

  bool get isInitialized => _initialized;

  /// Initializes and validates the on-device database schema.
  Future<DatabaseResult<bool>> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final metaRaw = prefs.getString(_metaKey);
      if (metaRaw == null || metaRaw.isEmpty) {
        final meta = jsonEncode({
          'schemaVersion': schemaVersion,
          'createdAt': DateTime.now().toIso8601String(),
        });
        await prefs.setString(_metaKey, meta);
        await prefs.setString(_recordsKey, '[]');
      } else {
        // Validate existing JSON records; reset safely only if corrupted.
        final recordsRaw = prefs.getString(_recordsKey);
        if (recordsRaw == null || recordsRaw.isEmpty) {
          await prefs.setString(_recordsKey, '[]');
        } else {
          final decoded = jsonDecode(recordsRaw);
          if (decoded is! List) {
            await prefs.setString(_recordsKey, '[]');
          }
        }
      }
      _initialized = true;
      return const DatabaseResult.success(true);
    } catch (e) {
      _initialized = false;
      return DatabaseResult.failure('Failed to initialize local database: $e');
    }
  }

  Future<DatabaseResult<List<IndexedDocumentRecord>>> getAllRecords() async {
    try {
      if (!_initialized) {
        final initResult = await init();
        if (!initResult.isSuccess) {
          return DatabaseResult.failure(initResult.error);
        }
      }
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recordsKey) ?? '[]';
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const DatabaseResult.success([]);
      }
      final records = decoded
          .whereType<Map<String, dynamic>>()
          .map(IndexedDocumentRecord.fromJson)
          .toList();
      return DatabaseResult.success(records);
    } catch (e) {
      return DatabaseResult.failure('Failed to read local database: $e');
    }
  }

  Future<DatabaseResult<void>> upsertRecord(IndexedDocumentRecord record) async {
    try {
      final currentResult = await getAllRecords();
      if (!currentResult.isSuccess) {
        return DatabaseResult.failure(currentResult.error);
      }
      final current = List<IndexedDocumentRecord>.from(currentResult.data ?? []);
      final index = current.indexWhere((r) => r.id == record.id);
      if (index >= 0) {
        current[index] = record;
      } else {
        current.insert(0, record);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recordsKey,
        jsonEncode(current.map((r) => r.toJson()).toList()),
      );
      return const DatabaseResult.success(null);
    } catch (e) {
      return DatabaseResult.failure('Failed to save record: $e');
    }
  }

  Future<DatabaseResult<void>> deleteRecord(String id) async {
    try {
      final currentResult = await getAllRecords();
      if (!currentResult.isSuccess) {
        return DatabaseResult.failure(currentResult.error);
      }
      final updated =
          (currentResult.data ?? []).where((r) => r.id != id).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recordsKey,
        jsonEncode(updated.map((r) => r.toJson()).toList()),
      );
      return const DatabaseResult.success(null);
    } catch (e) {
      return DatabaseResult.failure('Failed to delete record: $e');
    }
  }

  Future<DatabaseResult<void>> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_recordsKey, '[]');
      return const DatabaseResult.success(null);
    } catch (e) {
      return DatabaseResult.failure('Failed to clear local database: $e');
    }
  }

  Future<DatabaseResult<List<IndexedDocumentRecord>>> search(String query) async {
    final result = await getAllRecords();
    if (!result.isSuccess) return result;
    final q = query.trim().toLowerCase();
    final all = result.data ?? [];
    if (q.isEmpty) return DatabaseResult.success(all);

    final matches = all.where((r) {
      return r.name.toLowerCase().contains(q) ||
          r.path.toLowerCase().contains(q) ||
          r.type.toLowerCase().contains(q) ||
          r.extractedText.toLowerCase().contains(q);
    }).toList();
    return DatabaseResult.success(matches);
  }
}
