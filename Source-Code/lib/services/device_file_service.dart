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
  });

  final String name;
  final String path;
  final bool isFolder;
  final String addedAt;
  final String extension;

  bool get isSupported =>
      isFolder || SupportedFileTypes.isExtensionSupported(extension);

  Map<String, dynamic> toJson() => {
        'name': name,
        'path': path,
        'isFolder': isFolder,
        'addedAt': addedAt,
        'extension': extension,
      };

  factory LocalSelection.fromJson(Map<String, dynamic> json) => LocalSelection(
        name: json['name'] as String? ?? '',
        path: json['path'] as String? ?? '',
        isFolder: json['isFolder'] as bool? ?? false,
        addedAt: json['addedAt'] as String? ?? '',
        extension: json['extension'] as String? ?? '',
      );
}

/// Manages local on-device file and folder selections without network access.
class DeviceFileService {
  static const String _storageKey = 'secondbrain_local_selections_v1';

  Future<List<LocalSelection>> loadSelections() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(LocalSelection.fromJson)
        .toList();
  }

  Future<void> saveSelections(List<LocalSelection> selections) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(selections.map((s) => s.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<List<LocalSelection>> addSelection({
    required String path,
    required bool isFolder,
  }) async {
    final normalized = path.trim();
    if (normalized.isEmpty) return loadSelections();

    final segments = normalized.split(RegExp(r'[/\\]+')).where((s) => s.isNotEmpty).toList();
    final name = segments.isNotEmpty ? segments.last : normalized;
    String ext = '';
    if (!isFolder && name.contains('.')) {
      ext = name.split('.').last.toLowerCase();
    }

    final current = await loadSelections();
    final now = DateTime.now();
    final timestamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final updated = [
      LocalSelection(
        name: name,
        path: normalized,
        isFolder: isFolder,
        addedAt: timestamp,
        extension: ext,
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
