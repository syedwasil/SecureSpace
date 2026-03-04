import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/vault_file.dart';
import '../services/vault_service.dart';
import '../theme/colors.dart';
import '../widgets/album_card.dart';
import '../widgets/vault_file_card.dart';
import 'file_viewer_screen.dart';
import 'dart:typed_data';

class AlbumsScreen extends StatefulWidget {
  final bool isFakeVault;
  const AlbumsScreen({super.key, this.isFakeVault = false});

  @override
  State<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends State<AlbumsScreen> {
  final VaultService _vault = VaultService();
  List<Album> _albums = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    setState(() => _loading = true);
    final albums = widget.isFakeVault ? <Album>[] : await _vault.getAllAlbums();
    if (mounted) {
      setState(() {
        _albums = albums;
        _loading = false;
      });
    }
  }

  Future<void> _createAlbum() async {
    final name = await _showNameDialog('New Album', '');
    if (name == null || name.trim().isEmpty) return;
    await _vault.createAlbum(name.trim());
    _loadAlbums();
  }

  Future<void> _renameAlbum(Album album) async {
    final name = await _showNameDialog('Rename Album', album.name);
    if (name == null || name.trim().isEmpty) return;
    await _vault.renameAlbum(album.id, name.trim());
    _loadAlbums();
  }

  Future<void> _deleteAlbum(Album album) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Album?'),
        content: Text(
          'Delete "${album.name}"? Files will remain in the vault.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _vault.deleteAlbum(album.id);
    _loadAlbums();
  }

  Future<String?> _showNameDialog(String title, String initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Album name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Albums',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _createAlbum,
                    icon: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGlow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _albums.isEmpty
                      ? _buildEmpty()
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: GridView.builder(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.85,
                            ),
                            itemCount: _albums.length,
                            itemBuilder: (context, index) {
                              final album = _albums[index];
                              return AlbumCard(
                                album: album,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AlbumDetailScreen(album: album),
                                  ),
                                ).then((_) => _loadAlbums()),
                                onLongPress: () => _showAlbumMenu(album),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createAlbum,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.create_new_folder_rounded, color: Colors.white),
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
              Icons.folder_rounded,
              color: AppColors.textHint,
              size: 48,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No albums yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create albums to organize your files',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _createAlbum,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Create Album'),
          ),
        ],
      ),
    );
  }

  void _showAlbumMenu(Album album) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(
              Icons.drive_file_rename_outline_rounded,
              color: AppColors.primary,
            ),
            title: const Text('Rename'),
            onTap: () {
              Navigator.pop(context);
              _renameAlbum(album);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_rounded, color: AppColors.danger),
            title: const Text(
              'Delete Album',
              style: TextStyle(color: AppColors.danger),
            ),
            onTap: () {
              Navigator.pop(context);
              _deleteAlbum(album);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ---- Album Detail ----

class AlbumDetailScreen extends StatefulWidget {
  final Album album;
  const AlbumDetailScreen({super.key, required this.album});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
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
    final files = await _vault.getFilesByAlbum(widget.album.id);
    if (mounted) {
      setState(() {
        _files = files;
        _loading = false;
      });
    }
  }

  Future<Uint8List?> _loadThumbnail(VaultFile file) =>
      _vault.getThumbnailBytes(file);

  Future<void> _removeFromAlbum() async {
    await _vault.moveFilesToAlbum(_selected.toList(), null);
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
    _loadFiles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.album.name),
        backgroundColor: AppColors.surface,
        actions: [
          if (_selectionMode) ...[
            TextButton(
              onPressed: _removeFromAlbum,
              child: const Text(
                'Remove from Album',
                style: TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _selectionMode = false;
                _selected.clear();
              }),
              icon: const Icon(Icons.close),
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _files.isEmpty
              ? const Center(
                  child: Text(
                    'No files in this album',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(4),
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
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FileViewerScreen(
                                  files: _files,
                                  initialIndex: index,
                                ),
                              ),
                            );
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
    );
  }
}
