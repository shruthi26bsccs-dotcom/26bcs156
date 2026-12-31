import 'dart:math' as math;

class SemanticSearchMatch<T> {
  const SemanticSearchMatch({
    required this.item,
    required this.score,
  });

  final T item;
  final double score;
}

/// Lightweight, 100% on-device semantic embedding & similarity engine.
/// Uses deterministic feature hashing over tokens, character trigrams, and
/// local concept synonyms with L2-normalized vectors. No cloud AI services.
class LocalSemanticSearch {
  const LocalSemanticSearch({this.dimensions = 128});

  final int dimensions;

  static const Map<String, List<String>> _conceptSynonyms = {
    'study': ['college', 'exam', 'revision', 'learning', 'notes'],
    'plan': ['schedule', 'timeline', 'weekly', 'agenda', 'tasks'],
    'notes': ['markdown', 'summary', 'scratchpad', 'ideas', 'reading'],
    'design': ['ui', 'theme', 'color', 'typography', 'layout'],
    'search': ['find', 'lookup', 'index', 'semantic', 'query'],
    'meeting': ['agenda', 'action', 'tasks', 'work', 'team'],
    'report': ['research', 'summary', 'document', 'analysis'],
    'invoice': ['bill', 'payment', 'receipt', 'finance'],
  };

  /// Generates a normalized local embedding vector for [text].
  List<double> embed(String text) {
    final vector = List<double>.filled(dimensions, 0.0);
    final tokens = _tokenize(text);
    if (tokens.isEmpty) return vector;

    for (final token in tokens) {
      // Direct token weight
      _addFeature(vector, 'tok:$token', 1.5);

      // Character trigram features for fuzzy / morphological similarity
      if (token.length >= 3) {
        for (var i = 0; i <= token.length - 3; i++) {
          _addFeature(vector, 'tri:${token.substring(i, i + 3)}', 0.4);
        }
      }

      // Local synonym/concept expansion
      final synonyms = _conceptSynonyms[token];
      if (synonyms != null) {
        for (final syn in synonyms) {
          _addFeature(vector, 'syn:$syn', 0.6);
        }
      }
    }

    return _l2Normalize(vector);
  }

  /// Computes cosine similarity in [0.0, 1.0] between two embedding vectors.
  double cosineSimilarity(List<double> a, List<double> b) {
    final len = math.min(a.length, b.length);
    double dot = 0;
    double normA = 0;
    double normB = 0;
    for (var i = 0; i < len; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0 || normB == 0) return 0;
    return (dot / (math.sqrt(normA) * math.sqrt(normB))).clamp(0.0, 1.0);
  }

  /// Ranks [items] locally against [query] using cosine similarity.
  List<SemanticSearchMatch<T>> rankItems<T>({
    required String query,
    required List<T> items,
    required String Function(T item) textOf,
    double minScore = 0.05,
  }) {
    final queryVec = embed(query);
    final matches = <SemanticSearchMatch<T>>[];

    for (final item in items) {
      final docVec = embed(textOf(item));
      final score = cosineSimilarity(queryVec, docVec);
      if (score >= minScore) {
        matches.add(SemanticSearchMatch<T>(item: item, score: score));
      }
    }

    matches.sort((a, b) => b.score.compareTo(a.score));
    return matches;
  }

  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2)
        .toList();
  }

  void _addFeature(List<double> vector, String feature, double weight) {
    var hash = 0x811c9dc5;
    for (final code in feature.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    final index = hash % dimensions;
    final sign = (hash & 1) == 0 ? 1.0 : -1.0;
    vector[index] += sign * weight;
  }

  List<double> _l2Normalize(List<double> vector) {
    double sumSq = 0;
    for (final v in vector) {
      sumSq += v * v;
    }
    if (sumSq == 0) return vector;
    final norm = math.sqrt(sumSq);
    return vector.map((v) => v / norm).toList();
  }
}
