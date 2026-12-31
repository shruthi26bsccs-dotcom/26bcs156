import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

/// In-app preview screen for reading a document's metadata and extracted text,
/// with an option to open the original file on the device.
class DocumentPreviewScreen extends StatelessWidget {
  const DocumentPreviewScreen({
    super.key,
    required this.file,
    this.extractedText,
  });

  final IndexedFile file;
  final String? extractedText;

  void _openOriginalFile(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Ready to open "${file.title}" from ${file.folder} on this device.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bodyText = (extractedText != null && extractedText!.trim().isNotEmpty)
        ? extractedText!
        : file.snippet;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Preview'),
        actions: [
          IconButton(
            tooltip: 'Open original file',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => _openOriginalFile(context),
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: ListView(
          children: [
            // File header & metadata card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceLG),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppTokens.spaceSM + 4),
                          decoration: BoxDecoration(
                            color: file.isSupported
                                ? colors.primaryContainer
                                : colors.errorContainer,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMD),
                          ),
                          child: Icon(
                            file.icon,
                            size: AppTokens.iconLG,
                            color: file.isSupported
                                ? colors.onPrimaryContainer
                                : colors.onErrorContainer,
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceMD),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.title,
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppTokens.spaceXS),
                              Text(
                                '${file.type} • ${file.sizeLabel}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMD),
                    Text(
                      'Location: ${file.folder}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Modified: ${file.modifiedDate}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (file.tags.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceSM + 2),
                      Wrap(
                        spacing: AppTokens.spaceSM,
                        runSpacing: AppTokens.spaceXS,
                        children: file.tags
                            .map(
                              (tag) => Chip(
                                label: Text('#$tag'),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // Extracted text reader
            Text('Extracted Text', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.spaceSM),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceLG),
                child: file.isSupported
                    ? SelectableText(
                        bodyText,
                        style: theme.textTheme.bodyLarge,
                      )
                    : Row(
                        children: [
                          Icon(Icons.error_outline, color: colors.error),
                          const SizedBox(width: AppTokens.spaceSM + 4),
                          Expanded(
                            child: Text(
                              'Preview is unavailable for unsupported file type (.${file.extension}). '
                              'Only PDF, TXT, DOC, DOCX, and Markdown files can be previewed.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // Action button to open original file on device
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openOriginalFile(context),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open Original File'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
