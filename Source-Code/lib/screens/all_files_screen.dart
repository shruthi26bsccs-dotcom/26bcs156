import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class AllFilesScreen extends StatefulWidget {
  const AllFilesScreen({super.key});

  @override
  State<AllFilesScreen> createState() => _AllFilesScreenState();
}

class _AllFilesScreenState extends State<AllFilesScreen> {
  String _sortBy = 'Name';

  List<IndexedFile> get _sortedFiles {
    final list = List<IndexedFile>.from(SampleIndexData.files);
    if (_sortBy == 'Name') {
      list.sort((a, b) => a.title.compareTo(b.title));
    } else if (_sortBy == 'Type') {
      list.sort((a, b) => a.type.compareTo(b.type));
    } else if (_sortBy == 'Modified') {
      list.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final files = _sortedFiles;
    final supportedCount = files.where((f) => f.isSupported).length;
    final unsupportedCount = files.length - supportedCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Files'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort files',
            icon: const Icon(Icons.sort),
            onSelected: (value) => setState(() => _sortBy = value),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Name', child: Text('Sort by Name')),
              PopupMenuItem(value: 'Type', child: Text('Sort by Type')),
              PopupMenuItem(
                value: 'Modified',
                child: Text('Sort by Modified Date'),
              ),
            ],
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$supportedCount supported • $unsupportedCount unsupported • Sorted by $_sortBy',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMD),
            Expanded(
              child: ListView.separated(
                itemCount: files.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.spaceSM + 2),
                itemBuilder: (context, index) {
                  final file = files[index];
                  final badgeBg = file.isSupported
                      ? colors.primaryContainer.withValues(alpha: 0.6)
                      : colors.errorContainer;
                  final badgeFg = file.isSupported
                      ? colors.primary
                      : colors.onErrorContainer;

                  return Card(
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(AppTokens.spaceSM),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusSM),
                        ),
                        child: Icon(file.icon, color: badgeFg),
                      ),
                      title: Text(
                        file.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        file.isSupported
                            ? '${file.type} • ${file.sizeLabel} • Modified ${file.modifiedDate}'
                            : 'Unsupported (.${file.extension}) • ${file.sizeLabel} • Modified ${file.modifiedDate}',
                        style: file.isSupported
                            ? null
                            : TextStyle(color: colors.error),
                      ),
                      trailing: Chip(
                        label: Text(
                          file.isSupported ? file.type : 'Unsupported',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeFg,
                          ),
                        ),
                        backgroundColor: badgeBg,
                        side: BorderSide.none,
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
