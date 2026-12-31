import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class _RecentFileItem {
  const _RecentFileItem({
    required this.title,
    required this.folder,
    required this.updatedAt,
    required this.icon,
  });

  final String title;
  final String folder;
  final String updatedAt;
  final IconData icon;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onCalculate});

  final VoidCallback? onCalculate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const int _indexedFileCount = 128;

  static const List<_RecentFileItem> _recentFiles = [
    _RecentFileItem(
      title: 'Project Architecture Notes.md',
      folder: 'Engineering / Design',
      updatedAt: '12m ago',
      icon: Icons.description_outlined,
    ),
    _RecentFileItem(
      title: 'Weekly Study Plan.pdf',
      folder: 'Personal / Planning',
      updatedAt: '2h ago',
      icon: Icons.picture_as_pdf_outlined,
    ),
    _RecentFileItem(
      title: 'Meeting Action Items.txt',
      folder: 'Work / Meetings',
      updatedAt: 'Yesterday',
      icon: Icons.article_outlined,
    ),
    _RecentFileItem(
      title: 'Research Reading List.md',
      folder: 'Knowledge / Books',
      updatedAt: '2d ago',
      icon: Icons.menu_book_outlined,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    widget.onCalculate?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = !AppTokens.isCompact(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: App name + welcome message
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTokens.spaceSM + 2),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppTokens.radiusMD),
                      ),
                      child: Icon(
                        Icons.psychology_alt_outlined,
                        color: colors.onPrimaryContainer,
                        size: AppTokens.iconLG,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceMD),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConfig.appName,
                            style: theme.textTheme.headlineMedium,
                          ),
                          Text(
                            'Welcome back! Ready to search your knowledge base.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceLG),

                // Search bar
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _triggerSearch(),
                  decoration: InputDecoration(
                    hintText: 'Search notes, PDFs, tags, or snippets...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _triggerSearch,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLG),

                // Indexed-file count + summary card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceLG),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppTokens.spaceMD - 2),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMD),
                          ),
                          child: Icon(
                            Icons.folder_copy_outlined,
                            color: colors.onSecondaryContainer,
                            size: AppTokens.iconLG,
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceMD),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Indexed Files',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                '$_indexedFileCount',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Chip(
                          avatar: const Icon(Icons.offline_pin_outlined, size: 16),
                          label: const Text('Offline Ready'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLG),

                // Quick links
                Text('Quick Links', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppTokens.spaceSM + 4),
                Wrap(
                  spacing: AppTokens.spaceSM + 4,
                  runSpacing: AppTokens.spaceSM + 4,
                  children: [
                    _QuickLinkChip(
                      icon: Icons.search,
                      label: 'Smart Search',
                      onTap: _triggerSearch,
                    ),
                    _QuickLinkChip(
                      icon: Icons.history,
                      label: 'Recent Activity',
                      onTap: _triggerSearch,
                    ),
                    _QuickLinkChip(
                      icon: Icons.label_outline,
                      label: 'Tags',
                      onTap: _triggerSearch,
                    ),
                    _QuickLinkChip(
                      icon: Icons.menu_book_outlined,
                      label: 'User Guide',
                      onTap: _triggerSearch,
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceLG),

                // Recently opened files
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recently Opened Files',
                      style: theme.textTheme.titleLarge,
                    ),
                    TextButton(
                      onPressed: _triggerSearch,
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceSM),
                if (isWide)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _recentFiles.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppTokens.spaceSM + 4,
                      crossAxisSpacing: AppTokens.spaceSM + 4,
                      childAspectRatio: 3.1,
                    ),
                    itemBuilder: (context, index) =>
                        _RecentFileCard(item: _recentFiles[index]),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _recentFiles.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppTokens.spaceSM + 2),
                    itemBuilder: (context, index) =>
                        _RecentFileCard(item: _recentFiles[index]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickLinkChip extends StatelessWidget {
  const _QuickLinkChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ActionChip(
      avatar: Icon(icon, size: AppTokens.iconSM, color: colors.primary),
      label: Text(label),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSM,
        vertical: AppTokens.spaceSM,
      ),
    );
  }
}

class _RecentFileCard extends StatelessWidget {
  const _RecentFileCard({required this.item});

  final _RecentFileItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(AppTokens.spaceSM + 2),
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppTokens.radiusSM),
          ),
          child: Icon(item.icon, color: colors.primary, size: AppTokens.iconMD),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          item.folder,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: Text(
          item.updatedAt,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        onTap: () {},
      ),
    );
  }
}
