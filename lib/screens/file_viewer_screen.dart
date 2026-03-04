import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../models/vault_file.dart';
import '../services/vault_service.dart';
import '../theme/colors.dart';
import 'video_player_screen.dart';

class FileViewerScreen extends StatefulWidget {
  final List<VaultFile> files;
  final int initialIndex;

  const FileViewerScreen({
    super.key,
    required this.files,
    this.initialIndex = 0,
  });

  @override
  State<FileViewerScreen> createState() => _FileViewerScreenState();
}

class _FileViewerScreenState extends State<FileViewerScreen> {
  final VaultService _vault = VaultService();
  late PageController _pageController;
  int _currentIndex = 0;
  final Map<String, String> _decryptedPaths = {};
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _decryptCurrentAndAdjacent();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _decryptCurrentAndAdjacent() async {
    final indices = <int>{
      _currentIndex,
      if (_currentIndex > 0) _currentIndex - 1,
      if (_currentIndex < widget.files.length - 1) _currentIndex + 1,
    };
    for (final i in indices) {
      if (i < 0 || i >= widget.files.length) continue;
      final file = widget.files[i];
      if (!_decryptedPaths.containsKey(file.id)) {
        try {
          final path = await _vault.openFile(file);
          if (mounted) {
            setState(() => _decryptedPaths[file.id] = path);
          }
        } catch (_) {}
      }
    }
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    _decryptCurrentAndAdjacent();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
  }

  Future<void> _deleteFile() async {
    final file = widget.files[_currentIndex];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('PURGE ITEM?',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
        content: const Text('Move this object to the trash sector?'),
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
    if (confirm != true || !mounted) return;
    await _vault.moveToTrash([file.id]);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _restoreFile() async {
    final file = widget.files[_currentIndex];
    final messenger = ScaffoldMessenger.of(context);

    messenger.showSnackBar(
      const SnackBar(
          content: Text('RESTORING OBJECT TO PUBLIC SOURCE...'),
          backgroundColor: AppColors.primary),
    );

    final success = await _vault.restoreToGallery(file);

    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(success
            ? 'OBJECT RESTORED SUCCESSFULLY'
            : 'RESTORATION PROTOCOL FAILED'),
        backgroundColor: success ? AppColors.success : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.files[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Content
          GestureDetector(
            onTap: _toggleControls,
            child: current.isVideo
                ? _buildVideoViewer(current)
                : _buildPhotoGallery(),
          ),

          // Header Glow
          if (_showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 120,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),
            ),

          // Header Controls
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    const Spacer(),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'OBJECT ${_currentIndex + 1}/${widget.files.length}',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1),
                        ),
                        Text(
                          current.originalName.toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _deleteFile,
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Footer Controls
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _FooterAction(
                      icon: Icons.settings_backup_restore_rounded,
                      label: 'RESTORE',
                      onTap: _restoreFile,
                    ),
                    _FooterAction(
                      icon: Icons.ios_share_rounded,
                      label: 'EXPORT',
                      onTap: () => _vault.exportFile(current),
                    ),
                    _FooterAction(
                      icon: Icons.info_outline_rounded,
                      label: 'METADATA',
                      onTap: () => _showMetadata(current),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGallery() {
    return PhotoViewGallery.builder(
      pageController: _pageController,
      itemCount: widget.files.length,
      onPageChanged: _onPageChanged,
      loadingBuilder: (_, __) => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
      builder: (context, index) {
        final path = _decryptedPaths[widget.files[index].id];
        if (path == null) {
          return PhotoViewGalleryPageOptions.customChild(
              child: const SizedBox());
        }
        return PhotoViewGalleryPageOptions(
          imageProvider: FileImage(File(path)),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
        );
      },
    );
  }

  Widget _buildVideoViewer(VaultFile file) {
    final path = _decryptedPaths[file.id];
    if (path == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    return VideoPlayerScreen(filePath: path, embedded: true);
  }

  void _showMetadata(VaultFile file) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('OBJECT METADATA',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: 2)),
            const SizedBox(height: 24),
            _metaRow('NAME', file.originalName),
            _metaRow('SIZE', file.formattedSize),
            _metaRow('MIME', file.mimeType),
            _metaRow('HASH', file.id.substring(0, 16).toUpperCase()),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textHint,
                  letterSpacing: 1)),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _FooterAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FooterAction(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1),
          ),
        ],
      ),
    );
  }
}
