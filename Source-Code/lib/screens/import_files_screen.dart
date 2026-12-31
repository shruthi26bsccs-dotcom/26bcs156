import 'package:material_ui/material_ui.dart';

import '../models/indexed_file.dart';
import '../services/device_file_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/responsive_container.dart';

class ImportFilesScreen extends StatefulWidget {
  const ImportFilesScreen({super.key});

  @override
  State<ImportFilesScreen> createState() => _ImportFilesScreenState();
}

class _ImportFilesScreenState extends State<ImportFilesScreen> {
  final DeviceFileService _deviceFileService = DeviceFileService();

  String? _previewPath;
  String? _previewName;
  String _previewExt = '';
  bool _isImporting = false;
  double _progress = 0;
  String? _statusMessage;
  bool _isError = false;

  void _setPreviewFromPath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) return;

    final segments =
        trimmed.split(RegExp(r'[/\\]+')).where((s) => s.isNotEmpty).toList();
    final name = segments.isNotEmpty ? segments.last : trimmed;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';

    setState(() {
      _previewPath = trimmed;
      _previewName = name;
      _previewExt = ext;
      _statusMessage = null;
      _isError = false;
      _progress = 0;
    });
  }

  Future<void> _browseFile() async {
    final controller = TextEditingController();
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Browse Local File'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select a file path from your device (PDF, TXT, DOC, DOCX, or MD).',
            ),
            const SizedBox(height: AppTokens.spaceMD),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'File path',
                hintText: '/storage/emulated/0/Documents/notes.md',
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
            child: const Text('Preview'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (picked != null && picked.trim().isNotEmpty) {
      _setPreviewFromPath(picked);
    }
  }

  Future<void> _importLocally() async {
    final path = _previewPath;
    if (path == null || path.isEmpty) return;

    final supported = SupportedFileTypes.isExtensionSupported(_previewExt);
    if (!supported) {
      setState(() {
        _isImporting = false;
        _progress = 0;
        _isError = true;
        _statusMessage =
            'Unsupported file type (.${_previewExt.isEmpty ? 'unknown' : _previewExt}). '
            'Please choose a PDF, TXT, DOC, DOCX, or Markdown file.';
      });
      return;
    }

    setState(() {
      _isImporting = true;
      _progress = 0.25;
      _statusMessage = null;
      _isError = false;
    });

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() => _progress = 0.65);

    await _deviceFileService.addSelection(path: path, isFolder: false);
    if (!mounted) return;

    setState(() {
      _isImporting = false;
      _progress = 1;
      _isError = false;
      _statusMessage =
          '"$_previewName" was imported and saved locally on your device.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasPreview = _previewPath != null;
    final isSupported = SupportedFileTypes.isExtensionSupported(_previewExt);

    return Scaffold(
      appBar: AppBar(title: const Text('Import Files')),
      body: ResponsiveContainer(
        child: ListView(
          children: [
            // Drag-and-drop / browse dropzone card
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTokens.radiusLG),
                onTap: _isImporting ? null : _browseFile,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceLG,
                    vertical: AppTokens.spaceXL,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppTokens.spaceMD),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusPill),
                        ),
                        child: Icon(
                          Icons.cloud_off_outlined,
                          size: AppTokens.iconLG,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMD),
                      Text(
                        'Drop a file here or browse',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.spaceSM),
                      Text(
                        'Supports PDF, TXT, DOC, DOCX, and Markdown (.md).\n'
                        'Drag-and-drop is supported on web/desktop; all files are processed locally.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.spaceLG),
                      FilledButton.icon(
                        onPressed: _isImporting ? null : _browseFile,
                        icon: const Icon(Icons.folder_open_outlined),
                        label: const Text('Browse Device'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceLG),

            // File preview section
            if (hasPreview) ...[
              Text('File Preview', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppTokens.spaceSM),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceMD),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            SupportedFileTypes.iconForExtension(_previewExt),
                            color: isSupported ? colors.primary : colors.error,
                            size: AppTokens.iconLG,
                          ),
                          const SizedBox(width: AppTokens.spaceMD),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _previewName ?? '',
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  'Type: ${SupportedFileTypes.typeLabelForExtension(_previewExt)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isSupported
                                        ? colors.onSurfaceVariant
                                        : colors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Clear preview',
                            icon: const Icon(Icons.close),
                            onPressed: _isImporting
                                ? null
                                : () => setState(() {
                                      _previewPath = null;
                                      _previewName = null;
                                      _previewExt = '';
                                      _statusMessage = null;
                                      _progress = 0;
                                    }),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSM),
                      Text(
                        _previewPath ?? '',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMD),
                      if (_isImporting || _progress > 0) ...[
                        LinearProgressIndicator(value: _progress),
                        const SizedBox(height: AppTokens.spaceSM),
                        Text(
                          _isImporting
                              ? 'Processing locally on device...'
                              : 'Complete',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMD),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _isImporting ? null : _importLocally,
                          icon: const Icon(Icons.download_done_outlined),
                          label: const Text('Import Locally'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMD),
            ],

            // Clear success / error message banner
            if (_statusMessage != null)
              Card(
                color: _isError
                    ? colors.errorContainer
                    : colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceMD),
                  child: Row(
                    children: [
                      Icon(
                        _isError
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: _isError
                            ? colors.onErrorContainer
                            : colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: AppTokens.spaceSM + 4),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _isError
                                ? colors.onErrorContainer
                                : colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
