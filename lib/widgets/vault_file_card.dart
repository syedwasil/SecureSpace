import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/vault_file.dart';
import '../theme/colors.dart';

class VaultFileCard extends StatelessWidget {
  final VaultFile file;
  final bool isSelected;
  final bool selectionMode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Future<Uint8List?> Function(VaultFile)? thumbnailLoader;

  const VaultFileCard({
    super.key,
    required this.file,
    required this.isSelected,
    required this.selectionMode,
    this.onTap,
    this.onLongPress,
    this.thumbnailLoader,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedScale(
        scale: isSelected ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    const BoxShadow(
                      color: AppColors.primaryGlow,
                      blurRadius: 15,
                      spreadRadius: -2,
                    )
                  ]
                : [],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Thumbnail
                _buildThumbnail(),

                // Gradient Overlay
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),

                // Video/Image Indicator
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      file.isVideo
                          ? Icons.play_arrow_rounded
                          : Icons.image_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),

                // Selection checkmark
                if (selectionMode)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? AppColors.primary
                            : Colors.black.withValues(alpha: 0.3),
                        border: Border.all(
                          color:
                              isSelected ? AppColors.primary : Colors.white60,
                          width: 1.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 12)
                          : null,
                    ),
                  ),

                // Neon pulse border for selection
                if (isSelected)
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if (thumbnailLoader != null && file.thumbnailPath != null) {
      return FutureBuilder<Uint8List?>(
        future: thumbnailLoader!(file),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.done &&
              snap.data != null) {
            return Image.memory(
              snap.data!,
              fit: BoxFit.cover,
            );
          }
          return _placeholder();
        },
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.surface,
      child: Center(
        child: Icon(
          file.isVideo ? Icons.videocam_outlined : Icons.photo_outlined,
          color: AppColors.textHint.withValues(alpha: 0.2),
          size: 32,
        ),
      ),
    );
  }
}
