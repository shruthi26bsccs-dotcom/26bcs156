import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/indexed_file.dart';
import 'package:rainwater_calculator/models/search_filter_options.dart';
import 'package:rainwater_calculator/services/device_file_service.dart';
import 'package:rainwater_calculator/services/hybrid_search_service.dart';
import 'package:rainwater_calculator/services/local_semantic_search.dart';
import 'package:rainwater_calculator/services/natural_query_parser.dart';
import 'package:rainwater_calculator/services/text_extraction_service.dart';

void main() {
  group('File metadata & missing info handling', () {
    test('LocalSelection.fromJson handles missing and malformed fields', () {
      final selection = LocalSelection.fromJson({'sizeBytes': 'bad'});
      expect(selection.displayName, 'Untitled file');
      expect(selection.displayLocation, 'Unknown location');
      expect(selection.displaySize, 'Unknown size');
      expect(selection.displayCreatedDate, 'Unknown');
      expect(selection.displayModifiedDate, 'Unknown');
    });

    test('SupportedFileTypes identifies supported and unsupported extensions', () {
      expect(SupportedFileTypes.isExtensionSupported('pdf'), isTrue);
      expect(SupportedFileTypes.isExtensionSupported('txt'), isTrue);
      expect(SupportedFileTypes.isExtensionSupported('doc'), isTrue);
      expect(SupportedFileTypes.isExtensionSupported('docx'), isTrue);
      expect(SupportedFileTypes.isExtensionSupported('md'), isTrue);
      expect(SupportedFileTypes.isExtensionSupported('zip'), isFalse);
    });
  });

  group('TextExtractionService', () {
    final service = TextExtractionService();

    test('extracts TXT and Markdown locally', () {
      final txt = service.extractFromBytes(
        bytes: utf8.encode('Hello SecondBrain'),
        extension: 'txt',
      );
      expect(txt.status, ExtractionStatus.success);
      expect(txt.text, 'Hello SecondBrain');
    });

    test('handles empty, damaged, encrypted, and unsupported files', () {
      expect(
        service.extractFromBytes(bytes: [], extension: 'txt').status,
        ExtractionStatus.empty,
      );
      expect(
        service.extractFromBytes(
          bytes: utf8.encode('not a pdf'),
          extension: 'pdf',
        ).status,
        ExtractionStatus.damaged,
      );
      expect(
        service.extractFromBytes(
          bytes: utf8.encode('%PDF-1.4 /Encrypt'),
          extension: 'pdf',
        ).status,
        ExtractionStatus.passwordProtected,
      );
      expect(
        service.extractFromBytes(
          bytes: utf8.encode('EncryptedPackage'),
          extension: 'docx',
        ).status,
        ExtractionStatus.passwordProtected,
      );
      expect(
        service.extractFromBytes(
          bytes: utf8.encode('binary'),
          extension: 'zip',
        ).status,
        ExtractionStatus.unsupported,
      );
    });
  });

  group('NaturalQueryParser', () {
    final parser = NaturalQueryParser();

    test('extracts keywords, dates, and file types from everyday language', () {
      final p1 = parser.parse('Find my March invoice pdf');
      expect(p1.keywords, contains('invoice'));
      expect(p1.dateTerms, contains('Mar'));
      expect(p1.fileTypes, contains('PDF'));

      final p2 = parser.parse('Show my college notes');
      expect(p2.keywords, contains('college'));
      expect(p2.fileTypes, contains('Markdown'));
    });
  });

  group('LocalSemanticSearch & HybridSearchService', () {
    const semantic = LocalSemanticSearch();
    final hybrid = HybridSearchService();

    test('computes higher similarity for related text', () {
      final a = semantic.embed('college exam study revision notes');
      final b = semantic.embed('weekly study plan for dbms revision');
      final c = semantic.embed('backup archive zip binary');
      expect(
        semantic.cosineSimilarity(a, b),
        greaterThan(semantic.cosineSimilarity(a, c)),
      );
    });

    test('ranks matching documents using hybrid search', () {
      final results = hybrid.search(
        rawQuery: 'Find my college study plan pdf',
        files: SampleIndexData.files,
      );
      expect(results, isNotEmpty);
      expect(results.first.file.title, contains('Study Plan'));
    });
  });

  group('SearchFilterOptions', () {
    test('combines fileType, category, and size filters together', () {
      const filters = SearchFilterOptions(
        fileType: 'PDF',
        category: 'Personal',
        sizeRange: 'Large (> 1 MB)',
      );
      final matches =
          SampleIndexData.files.where((f) => filters.matches(f)).toList();
      expect(matches.length, 1);
      expect(matches.first.title, 'Weekly Study Plan.pdf');
    });
  });
}
