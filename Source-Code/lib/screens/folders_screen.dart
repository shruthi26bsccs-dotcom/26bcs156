import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../services/device_file_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  final DeviceFileService _deviceFileService = DeviceFileService();
  List<LocalSelection> _selections = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSelections();
  }

  Future<void> _loadSelections() async {
    final items = await _deviceFileService.loadSelections();
    if (!mounted) return;
    setState(() {
      _selections = items;
      _loading = false;
    });
  }

  Future<void> _promptAddSelection({required bool isFolder}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFolder ? 'Choose Device Folder' : 'Choose Device File'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isFolder
                  ? 'Enter or select a local folder path to index on this device.'
                  : 'Enter or select a local file path (PDF, TXT, DOC, DOCX, MD).',
            ),
            const SizedBox(height: AppTokens.spaceMD),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: isFolder ? 'Folder path' : 'File path',
                hintText: isFolder
                    ? '/storage/emulated/0/Documents/Notes'
                    : '/storage/emulated/0/Documents/lecture.pdf',
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Text(
              'Privacy: All selected files remain on this device.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(isFolder ? 'Add Folder' : 'Add File'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.trim().isEmpty) return;
    final updated = await _deviceFileService.addSelection(
      path: result,
      isFolder: isFolder,
    );
    if (!mounted) return;
    setState(() => _selections = updated);
  }

  Future<void> _removeSelection(String path) async {
    final updated = await _deviceFileService.removeSelection(path);
    if (!mounted) return;
    setState(() => _selections = updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entries = SampleIndexData.folderCounts().entries.toList();
    final isWide = !AppTokens.isCompact(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Folders & Device Files')),
      body: ResponsiveContainer(
        child: ListView(
          children: [
            // On-device privacy banner
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceMD),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, color: colors.primary),
                    const SizedBox(width: AppTokens.spaceSM + 4),
                    Expanded(
                      child: Text(
                        'All selected files and folders stay strictly on your device and are never uploaded.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMD),

            // Picker action buttons
            Wrap(
              spacing: AppTokens.spaceSM + 4,
              runSpacing: AppTokens.spaceSM + 4,
              children: [
                FilledButton.icon(
                  onPressed: () => _promptAddSelection(isFolder: true),
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('Choose Folder'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _promptAddSelection(isFolder: false),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Choose File'),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // User-selected device paths
            Text('Selected on This Device', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppTokens.spaceMD),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_selections.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceMD),
                  child: Text(
                    'No local files or folders selected yet. Use the buttons above to add paths from your device.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ..._selections.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.spaceSM),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        item.isFolder
                            ? Icons.folder_outlined
                            : SupportedFileTypes.iconForExtension(
                                item.extension,
                              ),
                        color: item.isSupported ? colors.primary : colors.error,
                      ),
                      title: Text(item.name, style: theme.textTheme.titleMedium),
                      subtitle: Text(
                        item.isSupported
                            ? '${item.path} • Added ${item.addedAt}'
                            : 'Unsupported (.${item.extension}) • ${item.path}',
                        style: item.isSupported
                            ? null
                            : TextStyle(color: colors.error),
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _removeSelection(item.path),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.spaceLG),

            // Indexed folders overview
            Text('Indexed Folders', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            if (isWide)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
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
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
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
          ],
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
