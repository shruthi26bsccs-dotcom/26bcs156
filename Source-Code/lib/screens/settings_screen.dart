import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/device_file_service.dart';
import '../services/folder_sync_service.dart';
import '../services/local_index_database.dart';
import '../services/user_activity_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

/// Privacy-first Settings screen covering folders, indexing, storage info,
/// search history, and safe index management.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _autoIndexKey = 'secondbrain_auto_index_v1';

  final LocalIndexDatabase _database = LocalIndexDatabase();
  final DeviceFileService _deviceFileService = DeviceFileService();
  final UserActivityService _activityService = UserActivityService();
  final FolderSyncService _folderSyncService = FolderSyncService();

  bool _autoIndex = true;
  bool _isRebuilding = false;
  int _folderCount = 0;
  int _indexedCount = 0;
  int _searchHistoryCount = 0;
  int _storageBytes = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final autoIndex = prefs.getBool(_autoIndexKey) ?? true;
    final selections = await _deviceFileService.loadSelections();
    final recordsResult = await _database.getAllRecords();
    final records = recordsResult.data ?? [];
    final searches = await _activityService.getRecentSearches();

    int totalBytes = 0;
    for (final r in records) {
      totalBytes += r.extractedText.length + r.name.length + r.path.length;
    }

    if (!mounted) return;
    setState(() {
      _autoIndex = autoIndex;
      _folderCount = selections.where((s) => s.isFolder).length;
      _indexedCount = records.length;
      _searchHistoryCount = searches.length;
      _storageBytes = totalBytes;
    });
  }

  String get _storageLabel {
    if (_storageBytes < 1024) return '$_storageBytes B';
    if (_storageBytes < 1024 * 1024) {
      return '${(_storageBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(_storageBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _toggleAutoIndex(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoIndexKey, value);
    if (!mounted) return;
    setState(() => _autoIndex = value);
  }

  Future<void> _rebuildIndex() async {
    setState(() => _isRebuilding = true);
    final report = await _folderSyncService.manualReindex();
    await _loadStats();
    if (!mounted) return;
    setState(() => _isRebuilding = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Re-index complete: ${report.total} scanned, '
          '${report.added} added, ${report.updated} updated, '
          '${report.deleted} removed.',
        ),
      ),
    );
  }

  Future<void> _confirmClearSearchHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Search History?'),
        content: const Text(
          'This removes your saved recent search queries from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _activityService.clearRecentSearches();
    await _loadStats();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recent search history cleared locally.')),
    );
  }

  Future<void> _confirmResetIndex() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Local Index?'),
        content: const Text(
          'This removes all indexed text, metadata, and local records from this device. '
          'Your original files will NEVER be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear Index'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await _database.clearAll();
    await _loadStats();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Local index cleared safely.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Privacy')),
      body: ResponsiveContainer(
        child: ListView(
          children: [
            // On-device privacy guarantee card
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceLG),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: AppTokens.iconLG,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(width: AppTokens.spaceMD),
                        Expanded(
                          child: Text(
                            '100% On-Device Privacy',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMD),
                    Text(
                      'All file contents, extracted text, metadata, and semantic embeddings '
                      'are stored exclusively on this device. No cloud uploads or external AI APIs.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // Folders & Indexing
            Text('Folders & Indexing', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.folder_outlined, color: colors.primary),
                title: const Text('Permitted Folders'),
                subtitle: Text(
                  '$_folderCount folder${_folderCount == 1 ? '' : 's'} selected on device',
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: SwitchListTile(
                secondary: Icon(Icons.autorenew, color: colors.primary),
                title: const Text('Auto-Check for Changes'),
                subtitle: const Text(
                  'Detect added, changed, renamed, or deleted files',
                ),
                value: _autoIndex,
                onChanged: _toggleAutoIndex,
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // Storage Information
            Text('Storage Information', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.storage_outlined, color: colors.primary),
                title: const Text('Local Index Storage'),
                subtitle: Text(
                  '$_indexedCount record${_indexedCount == 1 ? '' : 's'} • $_storageLabel estimated text',
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // Search History & Index Management
            Text('History & Index Management', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.history_toggle_off, color: colors.primary),
                title: const Text('Clear Search History'),
                subtitle: Text(
                  '$_searchHistoryCount saved recent search${_searchHistoryCount == 1 ? '' : 'es'}',
                ),
                onTap: _confirmClearSearchHistory,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.refresh, color: colors.primary),
                title: const Text('Rebuild Index'),
                subtitle: Text(
                  _isRebuilding
                      ? 'Re-indexing permitted folders locally...'
                      : 'Scans permitted folders and refreshes all records',
                ),
                trailing: _isRebuilding
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                onTap: _isRebuilding ? null : _rebuildIndex,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.delete_outline, color: colors.error),
                title: Text(
                  'Clear Local Index',
                  style: TextStyle(color: colors.error),
                ),
                subtitle: const Text(
                  'Removes indexed data only — original files are never deleted',
                ),
                onTap: _confirmResetIndex,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
