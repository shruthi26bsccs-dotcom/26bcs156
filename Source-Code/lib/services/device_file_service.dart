import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/indexed_file.dart';

/// Represents a file or folder path selected by the user on the local device.
/// All metadata stays strictly on-device via [SharedPreferences].
class LocalSelection {
  const LocalSelection({
    required this.name,
    required this.path,
    required this.isFolder,
    required this.addedAt,
    this.extension = '',
    this.sizeBytes,
    this.createdDate,
    this.modifiedDate,
  });

  final String name;
  final String path;
  final bool isFolder;
  final String addedAt;
  final String extension;
  final int? sizeBytes;
  final String? createdDate;
  final String? modifiedDate;

  bool get isSupported =>
      isFolder || SupportedFileTypes.isExtensionSupported(extension);

  String get type => isFolder
      ? 'Folder'
      : SupportedFileTypes.typeLabelForExtension(extension);

  String get displayName => name.trim().isEmpty ? 'Untitled file' : name;

  String get displayLocation =>
      path.trim().isEmpty ? 'Unknown location' : path;

  String get displaySize {
    final bytes = sizeBytes;
    if (bytes == null || bytes < 0) return 'Unknown size';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get displayCreatedDate =>
      (createdDate != null && createdDate!.trim().isNotEmpty)
          ? createdDate!
          : 'Unknown';

  String get displayModifiedDate =>
      (modifiedDate != null && modifiedDate!.trim().isNotEmpty)
          ? modifiedDate!
          : 'Unknown';

  Map<String, dynamic> toJson() => {
        'name': name,
        'path': path,
        'isFolder': isFolder,
        'addedAt': addedAt,
        'extension': extension,
        'sizeBytes': sizeBytes,
        'createdDate': createdDate,
        'modifiedDate': modifiedDate,
      };

  /// Safely parses stored JSON even when fields are missing or malformed.
  factory LocalSelection.fromJson(Map<String, dynamic> json) {
    final rawSize = json['sizeBytes'];
    int? parsedSize;
    if (rawSize is int) {
      parsedSize = rawSize;
    } else if (rawSize is num) {
      parsedSize = rawSize.toInt();
    } else if (rawSize is String) {
      parsedSize = int.tryParse(rawSize);
    }

    return LocalSelection(
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Untitled file',
      path: (json['path'] as String?)?.trim().isNotEmpty == true
          ? (json['path'] as String).trim()
          : 'Unknown location',
      isFolder: json['isFolder'] is bool ? json['isFolder'] as bool : false,
      addedAt: (json['addedAt'] as String?)?.trim().isNotEmpty == true
          ? (json['addedAt'] as String).trim()
          : 'Unknown',
      extension: (json['extension'] as String?)?.trim().toLowerCase() ?? '',
      sizeBytes: parsedSize,
      createdDate: json['createdDate'] is String
          ? (json['createdDate'] as String).trim()
          : null,
      modifiedDate: json['modifiedDate'] is String
          ? (json['modifiedDate'] as String).trim()
          : null,
    );
  }
}

/// Manages local on-device file and folder selections without network access.
class DeviceFileService {
  static const String _storageKey = 'secondbrain_local_selections_v1';

  Future<List<LocalSelection>> loadSelections() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LocalSelection.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSelections(List<LocalSelection> selections) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(selections.map((s) => s.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<List<LocalSelection>> addSelection({
    required String path,
    required bool isFolder,
    int? sizeBytes,
    String? createdDate,
    String? modifiedDate,
  }) async {
    final normalized = path.trim();
    if (normalized.isEmpty) return loadSelections();

    final segments = normalized
        .split(RegExp(r'[/\\]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final name = segments.isNotEmpty ? segments.last : normalized;
    String ext = '';
    if (!isFolder && name.contains('.')) {
      ext = name.split('.').last.toLowerCase();
    }

    final current = await loadSelections();
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final updated = [
      LocalSelection(
        name: name,
        path: normalized,
        isFolder: isFolder,
        addedAt: today,
        extension: ext,
        sizeBytes: sizeBytes,
        createdDate: createdDate ?? today,
        modifiedDate: modifiedDate ?? today,
      ),
      ...current.where((item) => item.path != normalized),
    ];

    await saveSelections(updated);
    return updated;
  }

  Future<List<LocalSelection>> removeSelection(String path) async {
    final current = await loadSelections();
    final updated = current.where((item) => item.path != path).toList();
    await saveSelections(updated);
    return updated;
  }
}
