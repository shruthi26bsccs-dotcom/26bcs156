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
          file.snippet.toLowerCase().contains(q) ||
          file.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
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
                hintText: 'Search PDF, TXT, DOC, DOCX, or Markdown...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _queryController.text.isEmpty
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
                        return Card(
                          child: ListTile(
                            leading: Icon(file.icon, color: iconColor),
                            title: Text(
                              file.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file.isSupported
                                      ? file.snippet
                                      : 'Unsupported file (.${file.extension}). Only PDF, TXT, DOC, DOCX, and Markdown files are indexed.',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: file.isSupported
                                      ? null
                                      : TextStyle(color: colors.error),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${file.type} • ${file.sizeLabel} • Modified ${file.modifiedDate}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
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
