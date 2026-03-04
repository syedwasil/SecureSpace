import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/vault_file.dart';
import '../services/vault_service.dart';
import '../theme/colors.dart';
import '../widgets/vault_file_card.dart';
import 'file_viewer_screen.dart';

class GalleryScreen extends StatefulWidget {
  final bool isFakeVault;
  const GalleryScreen({super.key, this.isFakeVault = false});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final VaultService _vault = VaultService();
  List<VaultFile> _files = [];
  List<VaultFile> _filteredFiles = [];
  bool _loading = true;
  bool _selectionMode = false;
  final Set<String> _selected = {};
  String _filterType = 'all'; // all, image, video
  String _sortBy = 'date'; // date, name, size
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _searchController.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFiles() async {
    setState(() => _loading = true);
    final files =
        widget.isFakeVault ? <VaultFile>[] : await _vault.getAllFiles();
    if (mounted) {
      setState(() {
        _files = files;
        _loading = false;
        _applyFilter();
      });
    }
  }

  void _applyFilter() {
    var filtered = List<VaultFile>.from(_files);
    final q = _searchController.text.toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered
          .where((f) => f.originalName.toLowerCase().contains(q))
          .toList();
    }
    if (_filterType == 'image') {
      filtered = filtered.where((f) => f.isImage).toList();
    } else if (_filterType == 'video') {
      filtered = filtered.where((f) => f.isVideo).toList();
    }
    if (_sortBy == 'date') {
      filtered.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    } else if (_sortBy == 'name') {
      filtered.sort((a, b) => a.originalName.compareTo(b.originalName));
    } else if (_sortBy == 'size') {
      filtered.sort((a, b) => b.size.compareTo(a.size));
    }
    setState(() => _filteredFiles = filtered);
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
        if (_selected.isEmpty) _selectionMode = false;
      } else {
        _selected.add(id);
      }
    });
  }

  void _startSelection(String id) {
    setState(() {
      _selectionMode = true;
      _selected.add(id);
    });
  }

  Future<void> _deleteSelected() async {
    final confirm = await _showDeleteConfirm();
    if (confirm != true) return;
    final ids = _selected.toList();
    await _vault.moveToTrash(ids);
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _loadFiles();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('OBJECTS MOVED TO TRASH SECTOR'),
          backgroundColor: AppColors.secondary),
    );
  }

  Future<bool?> _showDeleteConfirm() {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('PURGE SELECTION?',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
        content: Text('Move ${_selected.length} items to the trash sector?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('PURGE',
                style: TextStyle(
                    color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Future<void> _importFiles() async {
    final imported = await _vault.importFromGallery();
    if (!mounted) return;
    if (imported.isNotEmpty) {
      _loadFiles();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${imported.length} OBJECTS SECURED'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<Uint8List?> _loadThumbnail(VaultFile file) =>
      _vault.getThumbnailBytes(file);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchAndFilter(),
            Expanded(child: _buildGrid()),
          ],
        ),
      ),
      floatingActionButton: _selectionMode
          ? null
          : FloatingActionButton(
              onPressed: _importFiles,
              backgroundColor: AppColors.primary,
              child:
                  const Icon(Icons.add_rounded, color: Colors.white, size: 32),
            ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'STORAGE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'GALLERY',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 28,
                      letterSpacing: -1,
                    ),
              ),
            ],
          ),
          if (_selectionMode)
            Row(
              children: [
                IconButton(
                  onPressed: _deleteSelected,
                  icon: const Icon(Icons.delete_sweep_rounded,
                      color: AppColors.danger),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _selectionMode = false;
                    _selected.clear();
                  }),
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textPrimary),
                ),
              ],
            )
          else
            IconButton(
              onPressed: _showSortMenu,
              icon: const Icon(Icons.filter_list_rounded,
                  color: AppColors.textPrimary),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'SEARCH DATA...',
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 20, color: AppColors.primary),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _applyFilter();
                      },
                      icon: const Icon(Icons.clear, size: 16),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _filterBtn('ALL', _filterType == 'all', () => _setFilter('all')),
              const SizedBox(width: 8),
              _filterBtn(
                  'PHOTOS', _filterType == 'image', () => _setFilter('image')),
              const SizedBox(width: 8),
              _filterBtn(
                  'VIDEOS', _filterType == 'video', () => _setFilter('video')),
              const Spacer(),
              Text(
                '${_filteredFiles.length} ITEMS',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHint,
                    letterSpacing: 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active ? AppColors.primary : AppColors.border, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: active ? AppColors.primary : AppColors.textSecondary,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  void _setFilter(String type) {
    setState(() => _filterType = type);
    _applyFilter();
  }

  Widget _buildGrid() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_filteredFiles.isEmpty) return _buildEmpty();

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: _filteredFiles.length,
      itemBuilder: (context, index) {
        final file = _filteredFiles[index];
        return VaultFileCard(
          file: file,
          isSelected: _selected.contains(file.id),
          selectionMode: _selectionMode,
          thumbnailLoader: _loadThumbnail,
          onTap: () {
            if (_selectionMode) {
              _toggleSelection(file.id);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FileViewerScreen(
                    files: _filteredFiles,
                    initialIndex: index,
                  ),
                ),
              ).then((_) => _loadFiles());
            }
          },
          onLongPress: () => _startSelection(file.id),
        );
      },
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 64, color: AppColors.textHint.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          const Text(
            'SECTOR EMPTY',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.textHint,
                letterSpacing: 2),
          ),
          const SizedBox(height: 8),
          const Text('No objects detected in this data tier',
              style: TextStyle(fontSize: 12, color: AppColors.textHint)),
        ],
      ),
    );
  }

  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SORT PROTOCOL',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: 2)),
            const SizedBox(height: 16),
            _sortTile('TIMESTAMP', _sortBy == 'date', 'date'),
            _sortTile('ALPHABETICAL', _sortBy == 'name', 'name'),
            _sortTile('DATA SIZE', _sortBy == 'size', 'size'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sortTile(String label, bool active, String value) {
    return ListTile(
      title: Text(label,
          style: TextStyle(
              color: active ? AppColors.secondary : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 1)),
      trailing: active
          ? const Icon(Icons.check_circle_rounded, color: AppColors.secondary)
          : null,
      onTap: () {
        setState(() => _sortBy = value);
        _applyFilter();
        Navigator.pop(context);
      },
    );
  }
}
