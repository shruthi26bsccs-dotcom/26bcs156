import 'indexed_file.dart';

/// Combined filter criteria that work alongside keyword, natural-language,
/// and semantic search in SecondBrain Search.
class SearchFilterOptions {
  const SearchFilterOptions({
    this.fileType = 'All',
    this.folder = 'All',
    this.dateRange = 'All',
    this.sizeRange = 'All',
    this.category = 'All',
  });

  final String fileType;
  final String folder;
  final String dateRange;
  final String sizeRange;
  final String category;

  static const List<String> fileTypes = [
    'All',
    'PDF',
    'TXT',
    'DOC',
    'DOCX',
    'Markdown',
  ];

  static const List<String> dateRanges = [
    'All',
    'Today',
    'Last 7 Days',
    'This Month',
  ];

  static const List<String> sizeRanges = [
    'All',
    'Small (< 100 KB)',
    'Medium (100 KB - 1 MB)',
    'Large (> 1 MB)',
  ];

  static const List<String> categories = [
    'All',
    'Engineering',
    'Personal',
    'Work',
    'Knowledge',
    'College',
  ];

  bool get hasActiveFilters =>
      fileType != 'All' ||
      folder != 'All' ||
      dateRange != 'All' ||
      sizeRange != 'All' ||
      category != 'All';

  SearchFilterOptions copyWith({
    String? fileType,
    String? folder,
    String? dateRange,
    String? sizeRange,
    String? category,
  }) {
    return SearchFilterOptions(
      fileType: fileType ?? this.fileType,
      folder: folder ?? this.folder,
      dateRange: dateRange ?? this.dateRange,
      sizeRange: sizeRange ?? this.sizeRange,
      category: category ?? this.category,
    );
  }

  SearchFilterOptions clear() => const SearchFilterOptions();

  bool matches(IndexedFile file) {
    if (fileType != 'All' && file.type != fileType) return false;
    if (folder != 'All' && file.folder != folder) return false;
    if (category != 'All' &&
        !file.folder.toLowerCase().contains(category.toLowerCase())) {
      return false;
    }

    if (dateRange != 'All') {
      final updated = file.updatedAt.toLowerCase();
      if (dateRange == 'Today') {
        if (!updated.contains('m ago') && !updated.contains('h ago')) {
          return false;
        }
      } else if (dateRange == 'Last 7 Days') {
        if (updated.contains('11d') || updated.contains('mo ago')) {
          return false;
        }
      }
    }

    if (sizeRange != 'All') {
      final kb = _parseSizeKb(file.sizeLabel);
      if (sizeRange.startsWith('Small') && kb >= 100) return false;
      if (sizeRange.startsWith('Medium') && (kb < 100 || kb > 1024)) {
        return false;
      }
      if (sizeRange.startsWith('Large') && kb <= 1024) return false;
    }

    return true;
  }

  double _parseSizeKb(String label) {
    final parts = label.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 0;
    final value = double.tryParse(parts.first) ?? 0;
    final unit = parts.length > 1 ? parts[1].toUpperCase() : 'KB';
    if (unit == 'MB') return value * 1024;
    if (unit == 'B') return value / 1024;
    return value;
  }
}
