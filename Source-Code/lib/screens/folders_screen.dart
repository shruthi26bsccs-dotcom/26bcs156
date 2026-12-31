import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class FoldersScreen extends StatelessWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entries = SampleIndexData.folderCounts().entries.toList();
    final isWide = !AppTokens.isCompact(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Folders')),
      body: ResponsiveContainer(
        child: isWide
            ? GridView.builder(
                itemCount: entries.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppTokens.spaceMD,
                  crossAxisSpacing: AppTokens.spaceMD,
                  childAspectRatio: 2.8,
                ),
                itemBuilder: (context, index) => _FolderCard(
                  name: entries[index].key,
                  count: entries[index].value,
                  colors: colors,
                  theme: theme,
                ),
              )
            : ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.spaceSM + 2),
                itemBuilder: (context, index) => _FolderCard(
                  name: entries[index].key,
                  count: entries[index].value,
                  colors: colors,
                  theme: theme,
                ),
              ),
      ),
    );
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.name,
    required this.count,
    required this.colors,
    required this.theme,
  });

  final String name;
  final int count;
  final ColorScheme colors;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(AppTokens.spaceSM + 2),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(AppTokens.radiusSM),
          ),
          child: Icon(Icons.folder_outlined, color: colors.onSecondaryContainer),
        ),
        title: Text(name, style: theme.textTheme.titleMedium),
        subtitle: Text('$count indexed file${count == 1 ? '' : 's'}'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
