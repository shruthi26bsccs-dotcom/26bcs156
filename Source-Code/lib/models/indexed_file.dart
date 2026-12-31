import 'package:material_ui/material_ui.dart';

/// Supported file extensions for SecondBrain Search indexing.
abstract final class SupportedFileTypes {
  static const Set<String> extensions = {'pdf', 'txt', 'doc', 'docx', 'md'};

  static const List<String> labels = [
    'PDF',
    'TXT',
    'DOC',
    'DOCX',
    'Markdown',
  ];

  static bool isExtensionSupported(String ext) =>
      extensions.contains(ext.toLowerCase().replaceFirst('.', ''));

  static String typeLabelForExtension(String ext) {
    switch (ext.toLowerCase().replaceFirst('.', '')) {
      case 'pdf':
        return 'PDF';
      case 'txt':
        return 'TXT';
      case 'doc':
        return 'DOC';
      case 'docx':
        return 'DOCX';
      case 'md':
        return 'Markdown';
      default:
        return 'Unsupported';
    }
  }

  static IconData iconForExtension(String ext) {
    switch (ext.toLowerCase().replaceFirst('.', '')) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'txt':
        return Icons.article_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      case 'md':
        return Icons.menu_book_outlined;
      default:
        return Icons.block_outlined;
    }
  }
}

class IndexedFile {
  const IndexedFile({
    required this.id,
    required this.title,
    required this.folder,
    required this.extension,
    required this.sizeLabel,
    required this.modifiedDate,
    required this.updatedAt,
    required this.snippet,
    required this.tags,
  });

  final String id;
  final String title;
  final String folder;
  final String extension;
  final String sizeLabel;
  final String modifiedDate;
  final String updatedAt;
  final String snippet;
  final List<String> tags;

  bool get isSupported => SupportedFileTypes.isExtensionSupported(extension);
  String get type => SupportedFileTypes.typeLabelForExtension(extension);
  IconData get icon => SupportedFileTypes.iconForExtension(extension);
}

abstract final class SampleIndexData {
  static const List<IndexedFile> files = [
    IndexedFile(
      id: 'f1',
      title: 'Project Architecture Notes.md',
      folder: 'Engineering / Design',
      extension: 'md',
      sizeLabel: '42 KB',
      modifiedDate: '31 Dec 2026',
      updatedAt: '12m ago',
      snippet:
          'Modular offline-first Flutter architecture using Material 3 and shared_preferences.',
      tags: ['architecture', 'flutter', 'offline'],
    ),
    IndexedFile(
      id: 'f2',
      title: 'Weekly Study Plan.pdf',
      folder: 'Personal / Planning',
      extension: 'pdf',
      sizeLabel: '1.2 MB',
      modifiedDate: '31 Dec 2026',
      updatedAt: '2h ago',
      snippet:
          'Schedule for DBMS revision, algorithm practice, and mobile app lab submission.',
      tags: ['study', 'schedule', 'college'],
    ),
    IndexedFile(
      id: 'f3',
      title: 'Meeting Action Items.txt',
      folder: 'Work / Meetings',
      extension: 'txt',
      sizeLabel: '8 KB',
      modifiedDate: '30 Dec 2026',
      updatedAt: 'Yesterday',
      snippet:
          'Finalize dashboard layout, test responsive breakpoints, and commit changelog.',
      tags: ['meeting', 'tasks'],
    ),
    IndexedFile(
      id: 'f4',
      title: 'Research Summary Report.docx',
      folder: 'Knowledge / Reports',
      extension: 'docx',
      sizeLabel: '310 KB',
      modifiedDate: '29 Dec 2026',
      updatedAt: '2d ago',
      snippet:
          'Comparison of local full-text search indexing approaches for mobile devices.',
      tags: ['research', 'search', 'indexing'],
    ),
    IndexedFile(
      id: 'f5',
      title: 'Legacy Lab Notes.doc',
      folder: 'College / Archive',
      extension: 'doc',
      sizeLabel: '196 KB',
      modifiedDate: '27 Dec 2026',
      updatedAt: '4d ago',
      snippet:
          'Earlier semester notes on SQL normalization and transaction management.',
      tags: ['college', 'dbms', 'legacy'],
    ),
    IndexedFile(
      id: 'f6',
      title: 'UI Color & Typography Spec.pdf',
      folder: 'Engineering / Design',
      extension: 'pdf',
      sizeLabel: '840 KB',
      modifiedDate: '26 Dec 2026',
      updatedAt: '5d ago',
      snippet:
          'Consistent spacing scale, light/dark seed palette, and card corner radius rules.',
      tags: ['design', 'ui', 'tokens'],
    ),
    IndexedFile(
      id: 'f7',
      title: 'Backup_Archive_2026.zip',
      folder: 'Personal / Backups',
      extension: 'zip',
      sizeLabel: '14.5 MB',
      modifiedDate: '20 Dec 2026',
      updatedAt: '11d ago',
      snippet: 'Unsupported file type (.zip) — skipped by the text indexer.',
      tags: ['backup'],
    ),
  ];

  static Map<String, int> folderCounts() {
    final counts = <String, int>{};
    for (final file in files) {
      counts[file.folder] = (counts[file.folder] ?? 0) + 1;
    }
    return counts;
  }
}
