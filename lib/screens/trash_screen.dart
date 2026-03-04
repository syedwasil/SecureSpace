import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/vault_file.dart';
import '../services/vault_service.dart';
import '../theme/colors.dart';
import '../widgets/vault_file_card.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final VaultService _vault = VaultService();
  List<VaultFile> _files = [];
  bool _loading = true;
  bool _selectionMode = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    setState(() => _loading = true);
    final files = await _vault.getTrashedFiles();
    if (mounted) {
      setState(() {
        _files = files;
        _loading = false;
      });
    }
  }

  Future<Uint8List?> _loadThumbnail(VaultFile file) =>
      _vault.getThumbnailBytes(file);

  Future<void> _restoreSelected() async {
    await _vault.restoreFromTrash(_selected.toList());
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _loadFiles();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Files restored to vault'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _deleteSelectedPermanently() async {
    final count = _selected.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Permanently Delete?'),
        content: Text(
          'Delete $count file${count > 1 ? 's' : ''} forever? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete Forever',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final toDelete = _files.where((f) => _selected.contains(f.id)).toList();
    await _vault.permanentDelete(toDelete);
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _loadFiles();
  }

  Future<void> _emptyTrash() async {
    if (_files.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Empty Trash?'),
        content: Text(
          'Permanently delete all ${_files.length} files in trash? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Empty Trash',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _vault.emptyTrash();
    _loadFiles();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Trash emptied')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trash',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (_files.isNotEmpty)
              Text(
                '${_files.length} item${_files.length > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          if (_selectionMode) ...[
            IconButton(
              onPressed: _restoreSelected,
              tooltip: 'Restore',
              icon: const Icon(Icons.restore_rounded, color: AppColors.success),
            ),
            IconButton(
              onPressed: _deleteSelectedPermanently,
              tooltip: 'Delete Forever',
              icon: const Icon(
                Icons.delete_forever_rounded,
                color: AppColors.danger,
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _selectionMode = false;
                _selected.clear();
              }),
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
            ),
          ] else
            TextButton(
              onPressed: _emptyTrash,
              child: const Text(
                'Empty Trash',
                style: TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _files.isEmpty
          ? _buildEmpty()
          : Column(
              children: [
                // Info banner
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Files in trash are still encrypted. Long-press to select.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemCount: _files.length,
                      itemBuilder: (context, index) {
                        final file = _files[index];
                        return VaultFileCard(
                          file: file,
                          isSelected: _selected.contains(file.id),
                          selectionMode: _selectionMode,
                          thumbnailLoader: _loadThumbnail,
                          onTap: () {
                            if (_selectionMode) {
                              setState(() {
                                if (_selected.contains(file.id)) {
                                  _selected.remove(file.id);
                                  if (_selected.isEmpty) _selectionMode = false;
                                } else {
                                  _selected.add(file.id);
                                }
                              });
                            }
                          },
                          onLongPress: () => setState(() {
                            _selectionMode = true;
                            _selected.add(file.id);
                          }),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.textHint,
              size: 48,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Trash is empty',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Deleted files will appear here',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
