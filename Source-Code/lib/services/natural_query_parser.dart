/// Structured representation of an everyday-language search query.
class ParsedQuery {
  const ParsedQuery({
    required this.rawQuery,
    required this.keywords,
    required this.dateTerms,
    required this.fileTypes,
  });

  final String rawQuery;
  final List<String> keywords;
  final List<String> dateTerms;
  final List<String> fileTypes;

  bool get isEmpty =>
      keywords.isEmpty && dateTerms.isEmpty && fileTypes.isEmpty;

  String get summary {
    final parts = <String>[];
    if (keywords.isNotEmpty) {
      parts.add('Keywords: ${keywords.join(', ')}');
    }
    if (dateTerms.isNotEmpty) {
      parts.add('Date: ${dateTerms.join(', ')}');
    }
    if (fileTypes.isNotEmpty) {
      parts.add('Type: ${fileTypes.join(', ')}');
    }
    return parts.join(' • ');
  }
}

/// Parses everyday-language queries such as "Find my March invoice"
/// or "Show my college notes" into keywords, date hints, and file types.
class NaturalQueryParser {
  static const Set<String> _stopWords = {
    'find',
    'show',
    'get',
    'open',
    'search',
    'look',
    'give',
    'list',
    'me',
    'my',
    'the',
    'a',
    'an',
    'for',
    'from',
    'in',
    'on',
    'of',
    'to',
    'with',
    'all',
    'please',
    'where',
    'is',
    'are',
    'file',
    'files',
    'document',
    'documents',
  };

  static const Map<String, String> _monthAliases = {
    'jan': 'Jan',
    'january': 'Jan',
    'feb': 'Feb',
    'february': 'Feb',
    'mar': 'Mar',
    'march': 'Mar',
    'apr': 'Apr',
    'april': 'Apr',
    'may': 'May',
    'jun': 'Jun',
    'june': 'Jun',
    'jul': 'Jul',
    'july': 'Jul',
    'aug': 'Aug',
    'august': 'Aug',
    'sep': 'Sep',
    'sept': 'Sep',
    'september': 'Sep',
    'oct': 'Oct',
    'october': 'Oct',
    'nov': 'Nov',
    'november': 'Nov',
    'dec': 'Dec',
    'december': 'Dec',
    'today': 'Today',
    'yesterday': 'Yesterday',
  };

  static const Map<String, String> _typeAliases = {
    'pdf': 'PDF',
    'pdfs': 'PDF',
    'txt': 'TXT',
    'text': 'TXT',
    'doc': 'DOC',
    'docx': 'DOCX',
    'word': 'DOCX',
    'md': 'Markdown',
    'markdown': 'Markdown',
    'note': 'Markdown',
    'notes': 'Markdown',
  };

  ParsedQuery parse(String rawInput) {
    final cleaned = rawInput
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    final tokens =
        cleaned.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final keywords = <String>[];
    final dateTerms = <String>[];
    final fileTypes = <String>[];

    for (final token in tokens) {
      if (_stopWords.contains(token)) continue;

      if (_monthAliases.containsKey(token)) {
        final label = _monthAliases[token]!;
        if (!dateTerms.contains(label)) dateTerms.add(label);
        continue;
      }

      if (RegExp(r'^(19|20)\d{2}$').hasMatch(token)) {
        if (!dateTerms.contains(token)) dateTerms.add(token);
        continue;
      }

      if (_typeAliases.containsKey(token)) {
        final label = _typeAliases[token]!;
        if (!fileTypes.contains(label)) fileTypes.add(label);
        continue;
      }

      if (!keywords.contains(token)) {
        keywords.add(token);
      }
    }

    return ParsedQuery(
      rawQuery: rawInput,
      keywords: keywords,
      dateTerms: dateTerms,
      fileTypes: fileTypes,
    );
  }
}
