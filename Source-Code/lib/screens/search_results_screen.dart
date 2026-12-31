import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../services/hybrid_search_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final HybridSearchService _searchService = HybridSearchService();
  late final TextEditingController _queryController;

  String _typeFilter = 'All';
  String _sortBy = 'Relevance';

  static const List<String> _types = [
    'All',
    'PDF',
    'TXT',
    'DOC',
    'DOCX',
    'Markdown',
  ];

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  List<RankedSearchResult> get _results {
    final list = _searchService.search(
      rawQuery: _queryController.text,
      files: SampleIndexData.files,
      typeFilter: _typeFilter,
    );

    if (_sortBy == 'Name') {
      list.sort((a, b) => a.file.title.compareTo(b.file.title));
    } else if (_sortBy == 'Modified') {
      list.sort((a, b) => b.file.modifiedDate.compareTo(a.file.modifiedDate));
    } else if (_sortBy == 'Type') {
      list.sort((a, b) => a.file.type.compareTo(b.file.type));
    } else {
      list.sort((a, b) => b.score.compareTo(a.score));
    }
    return list;
  }

  TextSpan _highlight(
    String text,
    String query,
    TextStyle baseStyle,
    Color bg,
    Color fg,
  ) {
    final terms = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2)
        .toList();
    if (terms.isEmpty) return TextSpan(text: text, style: baseStyle);

    final pattern = RegExp(
      terms.map(RegExp.escape).join('|'),
      caseSensitive: false,
    );
    final spans = <TextSpan>[];
    int start = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(
          TextSpan(text: text.substring(start, match.start), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: baseStyle.copyWith(
            backgroundColor: bg,
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = _queryController.text;
    final results = _results;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Results'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort results',
            icon: const Icon(Icons.sort),
            onSelected: (value) => setState(() => _sortBy = value),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Relevance', child: Text('Sort by Relevance')),
              PopupMenuItem(value: 'Name', child: Text('Sort by Name')),
              PopupMenuItem(value: 'Modified', child: Text('Sort by Modified Date')),
              PopupMenuItem(value: 'Type', child: Text('Sort by Type')),
            ],
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _queryController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Try "Find my college notes" or "PDF design"...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _queryController.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMD),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _types
                    .map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(right: AppTokens.spaceSM),
                        child: FilterChip(
                          label: Text(type),
                          selected: _typeFilter == type,
                          onSelected: (_) => setState(() => _typeFilter = type),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMD),
            Text(
              '${results.length} result${results.length == 1 ? '' : 's'} • Sorted by $_sortBy',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.find_in_page_outlined,
                            size: 48,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(height: AppTokens.spaceSM),
                          Text(
                            'No matching documents found.',
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.spaceSM + 2),
                      itemBuilder: (context, index) {
                        final result = results[index];
                        final file = result.file;
                        final percent = (result.score * 100).round();

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppTokens.spaceMD),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      file.icon,
                                      color: file.isSupported
                                          ? colors.primary
                                          : colors.error,
                                    ),
                                    const SizedBox(width: AppTokens.spaceSM + 4),
                                    Expanded(
                                      child: RichText(
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        text: _highlight(
                                          file.title,
                                          query,
                                          theme.textTheme.titleMedium ??
                                              const TextStyle(),
                                          colors.tertiaryContainer,
                                          colors.onTertiaryContainer,
                                        ),
                                      ),
                                    ),
                                    if (query.trim().isNotEmpty)
                                      Chip(
                                        label: Text('$percent%'),
                                        backgroundColor:
                                            colors.primaryContainer,
                                        side: BorderSide.none,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppTokens.spaceXS),
                                Text(
                                  '${file.type} • ${file.folder} • Modified ${file.modifiedDate}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: AppTokens.spaceSM),
                                RichText(
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  text: _highlight(
                                    file.snippet,
                                    query,
                                    theme.textTheme.bodyMedium ??
                                        const TextStyle(),
                                    colors.tertiaryContainer,
                                    colors.onTertiaryContainer,
                                  ),
                                ),
                                if (result.matchReasons.isNotEmpty) ...[
                                  const SizedBox(height: AppTokens.spaceSM),
                                  Wrap(
                                    spacing: AppTokens.spaceXS + 2,
                                    runSpacing: AppTokens.spaceXS,
                                    children: result.matchReasons
                                        .map(
                                          (reason) => Chip(
                                            label: Text(
                                              reason,
                                              style:
                                                  theme.textTheme.labelSmall,
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
