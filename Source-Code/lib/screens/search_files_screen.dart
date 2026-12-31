import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class SearchFilesScreen extends StatefulWidget {
  const SearchFilesScreen({super.key});

  @override
  State<SearchFilesScreen> createState() => _SearchFilesScreenState();
}

class _SearchFilesScreenState extends State<SearchFilesScreen> {
  final TextEditingController _queryController = TextEditingController();
  String _selectedType = 'All';

  static const List<String> _types = [
    'All',
    'PDF',
    'TXT',
    'DOC',
    'DOCX',
    'Markdown',
    'Unsupported',
  ];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  List<IndexedFile> get _results {
    final q = _queryController.text.trim().toLowerCase();
    return SampleIndexData.files.where((file) {
      final matchesType = _selectedType == 'All' || file.type == _selectedType;
      if (!matchesType) return false;
      if (q.isEmpty) return true;
      return file.title.toLowerCase().contains(q) ||
          file.folder.toLowerCase().contains(q) ||
          file.type.toLowerCase().contains(q) ||
          file.sizeLabel.toLowerCase().contains(q) ||
          file.modifiedDate.toLowerCase().contains(q) ||
          file.snippet.toLowerCase().contains(q) ||
          file.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  TextSpan _highlightText(
    String source,
    String query,
    TextStyle baseStyle,
    Color highlightBg,
    Color highlightFg,
  ) {
    final q = query.trim();
    if (q.isEmpty) return TextSpan(text: source, style: baseStyle);

    final lowerSource = source.toLowerCase();
    final lowerQuery = q.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;

    while (true) {
      final index = lowerSource.indexOf(lowerQuery, start);
      if (index < 0) {
        spans.add(TextSpan(text: source.substring(start), style: baseStyle));
        break;
      }
      if (index > start) {
        spans.add(
          TextSpan(text: source.substring(start, index), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: source.substring(index, index + q.length),
          style: baseStyle.copyWith(
            backgroundColor: highlightBg,
            color: highlightFg,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = index + q.length;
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
      appBar: AppBar(title: const Text('Search Files')),
      body: ResponsiveContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _queryController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search file names, text, type, size, or date...',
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
                          selected: _selectedType == type,
                          onSelected: (_) => setState(() => _selectedType = type),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMD),
            Text(
              '${results.length} matching file${results.length == 1 ? '' : 's'}',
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
                            Icons.search_off_outlined,
                            size: 48,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(height: AppTokens.spaceSM),
                          Text(
                            'No files match your search.',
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
                        final file = results[index];
                        final iconColor = file.isSupported
                            ? colors.primary
                            : colors.error;
                        final snippetText = file.isSupported
                            ? file.snippet
                            : 'Unsupported file (.${file.extension}). Only PDF, TXT, DOC, DOCX, and Markdown files are indexed.';
                        final metaText =
                            '${file.type} • ${file.sizeLabel} • Modified ${file.modifiedDate} • ${file.folder}';

                        return Card(
                          child: ListTile(
                            leading: Icon(file.icon, color: iconColor),
                            title: RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: _highlightText(
                                file.title,
                                query,
                                theme.textTheme.titleMedium ?? const TextStyle(),
                                colors.tertiaryContainer,
                                colors.onTertiaryContainer,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  text: _highlightText(
                                    snippetText,
                                    query,
                                    (theme.textTheme.bodyMedium ??
                                            const TextStyle())
                                        .copyWith(
                                      color: file.isSupported
                                          ? colors.onSurface
                                          : colors.error,
                                    ),
                                    colors.tertiaryContainer,
                                    colors.onTertiaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                RichText(
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  text: _highlightText(
                                    metaText,
                                    query,
                                    (theme.textTheme.bodySmall ??
                                            const TextStyle())
                                        .copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                    colors.tertiaryContainer,
                                    colors.onTertiaryContainer,
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: true,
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
