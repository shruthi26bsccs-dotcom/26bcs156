import 'dart:convert';
import 'dart:io';

import '../models/indexed_file.dart';

enum ExtractionStatus {
  success,
  empty,
  damaged,
  passwordProtected,
  unsupported,
}

class TextExtractionResult {
  const TextExtractionResult({
    required this.status,
    this.text = '',
    this.message = '',
  });

  final ExtractionStatus status;
  final String text;
  final String message;

  bool get isSuccess => status == ExtractionStatus.success;
}

/// Extracts searchable text locally from supported file types without network access.
/// Gracefully reports empty, damaged, password-protected, or unsupported files.
class TextExtractionService {
  Future<TextExtractionResult> extractFromFile(File file) async {
    final name = file.path.split(RegExp(r'[/\\]+')).last;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';

    if (!SupportedFileTypes.isExtensionSupported(ext)) {
      return TextExtractionResult(
        status: ExtractionStatus.unsupported,
        message:
            'Unsupported file type (.${ext.isEmpty ? 'unknown' : ext}). '
            'Supported types: PDF, TXT, DOC, DOCX, Markdown.',
      );
    }

    try {
      if (!await file.exists()) {
        return const TextExtractionResult(
          status: ExtractionStatus.damaged,
          message: 'File could not be found or is no longer accessible.',
        );
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const TextExtractionResult(
          status: ExtractionStatus.empty,
          message: 'This file is empty and contains no readable text.',
        );
      }

      return extractFromBytes(bytes: bytes, extension: ext);
    } on FileSystemException {
      return const TextExtractionResult(
        status: ExtractionStatus.damaged,
        message: 'Could not read this file. It may be damaged or inaccessible.',
      );
    } catch (_) {
      return const TextExtractionResult(
        status: ExtractionStatus.damaged,
        message: 'An unexpected error occurred while reading this file.',
      );
    }
  }

  TextExtractionResult extractFromBytes({
    required List<int> bytes,
    required String extension,
  }) {
    final ext = extension.toLowerCase().replaceFirst('.', '');
    if (!SupportedFileTypes.isExtensionSupported(ext)) {
      return TextExtractionResult(
        status: ExtractionStatus.unsupported,
        message: 'Unsupported file type (.$ext).',
      );
    }

    if (bytes.isEmpty) {
      return const TextExtractionResult(
        status: ExtractionStatus.empty,
        message: 'This file is empty and contains no readable text.',
      );
    }

    try {
      switch (ext) {
        case 'txt':
        case 'md':
          final text = utf8.decode(bytes, allowMalformed: true).trim();
          if (text.isEmpty) {
            return const TextExtractionResult(
              status: ExtractionStatus.empty,
              message: 'This file contains no readable text.',
            );
          }
          return TextExtractionResult(
            status: ExtractionStatus.success,
            text: text,
            message: 'Extracted ${text.length} characters locally.',
          );

        case 'pdf':
          final raw = latin1.decode(bytes, allowInvalid: true);
          if (!raw.contains('%PDF-')) {
            return const TextExtractionResult(
              status: ExtractionStatus.damaged,
              message: 'This PDF appears damaged or invalid.',
            );
          }
          if (raw.contains('/Encrypt')) {
            return const TextExtractionResult(
              status: ExtractionStatus.passwordProtected,
              message:
                  'This PDF is password-protected and cannot be indexed locally.',
            );
          }
          final extracted = _extractReadableRuns(raw);
          if (extracted.isEmpty) {
            return const TextExtractionResult(
              status: ExtractionStatus.empty,
              message: 'No extractable text found in this PDF.',
            );
          }
          return TextExtractionResult(
            status: ExtractionStatus.success,
            text: extracted,
            message: 'Extracted text from PDF locally.',
          );

        case 'doc':
        case 'docx':
          final raw = latin1.decode(bytes, allowInvalid: true);
          if (raw.contains('EncryptedPackage') || raw.contains('EncryptionInfo')) {
            return const TextExtractionResult(
              status: ExtractionStatus.passwordProtected,
              message:
                  'This document is password-protected and cannot be indexed locally.',
            );
          }
          final extracted = _extractReadableRuns(raw);
          if (extracted.isEmpty) {
            return const TextExtractionResult(
              status: ExtractionStatus.empty,
              message: 'No readable text found in this document.',
            );
          }
          return TextExtractionResult(
            status: ExtractionStatus.success,
            text: extracted,
            message: 'Extracted text from ${ext.toUpperCase()} locally.',
          );

        default:
          return TextExtractionResult(
            status: ExtractionStatus.unsupported,
            message: 'Unsupported file type (.$ext).',
          );
      }
    } catch (_) {
      return const TextExtractionResult(
        status: ExtractionStatus.damaged,
        message: 'This file appears damaged and could not be processed.',
      );
    }
  }

  /// Pulls clean printable ASCII runs from binary document bytes.
  String _extractReadableRuns(String raw) {
    final matches = RegExp(r'[A-Za-z0-9 ,.;:!?@#()\-/]{12,}').allMatches(raw);
    return matches
        .map((m) => m.group(0)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .take(80)
        .join(' ');
  }
}
