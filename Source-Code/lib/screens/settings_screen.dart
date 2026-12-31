import 'package:material_ui/material_ui.dart';

import '../services/local_index_database.dart';
import '../services/user_activity_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

/// Privacy-first Settings screen explaining on-device data protection
/// and providing local data management controls.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalIndexDatabase _database = LocalIndexDatabase();
  final UserActivityService _activityService = UserActivityService();

  int _indexedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final result = await _database.getAllRecords();
    if (!mounted) return;
    setState(() => _indexedCount = result.data?.length ?? 0);
  }

  Future<void> _clearSearchHistory() async {
    await _activityService.clearRecentSearches();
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
          'Your original files will NOT be deleted.',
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
                      'are created and stored exclusively on this device. '
                      'SecondBrain Search makes no cloud uploads and uses no external AI APIs.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            Text('Privacy Guarantees', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            const _PrivacyTile(
              icon: Icons.cloud_off_outlined,
              title: 'No Cloud Uploads',
              subtitle: 'Your documents and extracted text never leave your device.',
            ),
            const SizedBox(height: AppTokens.spaceSM),
            const _PrivacyTile(
              icon: Icons.memory_outlined,
              title: 'Local Embeddings Only',
              subtitle: 'Semantic search runs offline with zero external AI API calls.',
            ),
            const SizedBox(height: AppTokens.spaceSM),
            const _PrivacyTile(
              icon: Icons.lock_outline,
              title: 'Original Files Stay Untouched',
              subtitle: 'Clearing the index never deletes or modifies your actual files.',
            ),
            const SizedBox(height: AppTokens.spaceLG),

            Text('Local Data Management', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.storage_outlined, color: colors.primary),
                title: const Text('Indexed Local Records'),
                subtitle: Text('$_indexedCount record${_indexedCount == 1 ? '' : 's'} stored on device'),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: ListTile(
                leading: Icon(Icons.history_toggle_off, color: colors.primary),
                title: const Text('Clear Recent Searches'),
                subtitle: const Text('Removes saved search queries from this device'),
                onTap: _clearSearchHistory,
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
                subtitle: const Text('Resets indexed metadata and text locally'),
                onTap: _confirmResetIndex,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyTile extends StatelessWidget {
  const _PrivacyTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitle),
      ),
    );
  }
}
