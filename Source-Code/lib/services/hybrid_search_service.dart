import '../models/indexed_file.dart';
import 'local_semantic_search.dart';
import 'natural_query_parser.dart';

class RankedSearchResult {
  const RankedSearchResult({
    required this.file,
    required this.score,
    required this.keywordScore,
    required this.metadataScore,
    required this.semanticScore,
    required this.matchReasons,
  });

  final IndexedFile file;
  final double score;
  final double keywordScore;
  final double metadataScore;
  final double semanticScore;
  final List<String> matchReasons;
}

/// Combines keyword search, file details matching, natural-language parsing,
/// and on-device semantic similarity to rank documents accurately.
class HybridSearchService {
  HybridSearchService({
    NaturalQueryParser? queryParser,
    LocalSemanticSearch? semanticSearch,
  })  : _queryParser = queryParser ?? NaturalQueryParser(),
        _semanticSearch = semanticSearch ?? const LocalSemanticSearch();

  final NaturalQueryParser _queryParser;
  final LocalSemanticSearch _semanticSearch;

  List<RankedSearchResult> search({
    required String rawQuery,
    required List<IndexedFile> files,
    String typeFilter = 'All',
  }) {
    final filtered = files
        .where((f) => typeFilter == 'All' || f.type == typeFilter)
        .toList();

    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      return filtered
          .map(
            (f) => RankedSearchResult(
              file: f,
              score: 1.0,
              keywordScore: 0,
              metadataScore: 0,
              semanticScore: 0,
              matchReasons: const [],
            ),
          )
          .toList();
    }

    final parsed = _queryParser.parse(trimmed);
    final queryVec = _semanticSearch.embed(trimmed);
    final results = <RankedSearchResult>[];

    for (final file in filtered) {
      final titleLower = file.title.toLowerCase();
      final snippetLower = file.snippet.toLowerCase();
      final folderLower = file.folder.toLowerCase();
      final dateLower = file.modifiedDate.toLowerCase();
      final typeLower = file.type.toLowerCase();
      final tagsLower = file.tags.map((t) => t.toLowerCase()).toList();

      final reasons = <String>[];
      double kwScore = 0;
      double metaScore = 0;

      // 1. Keyword matches across name, text, folder, tags
      for (final kw in parsed.keywords) {
        if (titleLower.contains(kw)) {
          kwScore += 0.55;
          if (!reasons.contains('Name')) reasons.add('Name');
        }
        if (snippetLower.contains(kw)) {
          kwScore += 0.35;
          if (!reasons.contains('Text')) reasons.add('Text');
        }
        if (folderLower.contains(kw) || tagsLower.any((t) => t.contains(kw))) {
          kwScore += 0.25;
          if (!reasons.contains('Tag/Folder')) reasons.add('Tag/Folder');
        }
      }
      kwScore = kwScore.clamp(0.0, 1.0);

      // 2. Metadata matches (dates & file types from natural-language query)
      for (final date in parsed.dateTerms) {
        if (dateLower.contains(date.toLowerCase()) ||
            file.updatedAt.toLowerCase().contains(date.toLowerCase())) {
          metaScore += 0.5;
          if (!reasons.contains('Date')) reasons.add('Date');
        }
      }
      for (final type in parsed.fileTypes) {
        if (typeLower == type.toLowerCase()) {
          metaScore += 0.5;
          if (!reasons.contains('Type')) reasons.add('Type');
        }
      }
      metaScore = metaScore.clamp(0.0, 1.0);

      // 3. On-device semantic similarity
      final docText =
          '${file.title} ${file.folder} ${file.type} ${file.snippet} ${file.tags.join(' ')}';
      final docVec = _semanticSearch.embed(docText);
      final semScore = _semanticSearch.cosineSimilarity(queryVec, docVec);
      if (semScore >= 0.15 && !reasons.contains('Semantic')) {
        reasons.add('Semantic');
      }

      // Weighted hybrid score
      final totalScore =
          (kwScore * 0.45) + (metaScore * 0.25) + (semScore * 0.30);

      if (totalScore >= 0.08 || kwScore > 0 || metaScore > 0) {
        results.add(
          RankedSearchResult(
            file: file,
            score: totalScore.clamp(0.0, 1.0),
            keywordScore: kwScore,
            metadataScore: metaScore,
            semanticScore: semScore,
            matchReasons: reasons,
          ),
        );
      }
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }
}
