import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import '../models/vault_file.dart';
import '../models/album.dart';
import 'database_service.dart';
import 'encryption_service.dart';

class VaultService {
  final DatabaseService _db = DatabaseService();
  final EncryptionService _enc = EncryptionService();
  final _uuid = const Uuid();

  // ---- IMPORT ----

  Future<List<VaultFile>> importFromGallery({bool videosOnly = false}) async {
    final picker = ImagePicker();
    List<XFile> files = [];
    if (videosOnly) {
      final video = await picker.pickVideo(source: ImageSource.gallery);
      if (video != null) files.add(video);
    } else {
      files = await picker.pickMultiImage();
    }
    if (files.isEmpty) return [];
    return _processFiles(files.map((f) => f.path).toList());
  }

  Future<List<VaultFile>> importFromFilePicker() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.media,
    );
    if (result == null || result.files.isEmpty) return [];
    final paths =
        result.files.where((f) => f.path != null).map((f) => f.path!).toList();
    return _processFiles(paths);
  }

  Future<List<VaultFile>> _processFiles(List<String> paths,
      {bool deleteOriginal = false}) async {
    final imported = <VaultFile>[];
    for (final path in paths) {
      try {
        final file = File(path);
        if (!await file.exists()) continue;

        final fileId = _uuid.v4();
        final originalName = p.basename(path);
        final mimeType = lookupMimeType(path) ?? 'application/octet-stream';
        final size = await file.length();
        final isImage = mimeType.startsWith('image/');

        // Encrypt the file
        final encryptedPath = await _enc.encryptFile(path, fileId);

        // Generate thumbnail for images
        String? thumbnailPath;
        if (isImage) {
          thumbnailPath = await _generateImageThumbnail(path, fileId);
        }

        final vaultFile = VaultFile(
          id: fileId,
          originalName: originalName,
          encryptedPath: encryptedPath,
          thumbnailPath: thumbnailPath,
          mimeType: mimeType,
          size: size,
          dateAdded: DateTime.now(),
        );

        await _db.insertFile(vaultFile);
        imported.add(vaultFile);

        // Delete original if requested
        if (deleteOriginal) {
          try {
            await file.delete();
          } catch (e) {
            debugPrint('Failed to delete original file: $e');
          }
        }
      } catch (e) {
        // Skip failed files
      }
    }
    return imported;
  }

  Future<String?> _generateImageThumbnail(
    String imagePath,
    String fileId,
  ) async {
    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      // Store a compressed version as thumbnail (first 100KB max)
      final thumbBytes =
          bytes.length > 100 * 1024 ? bytes.sublist(0, 100 * 1024) : bytes;
      return await _enc.saveThumbnail(Uint8List.fromList(thumbBytes), fileId);
    } catch (e) {
      return null;
    }
  }

  // ---- ACCESS ----

  Future<List<VaultFile>> getAllFiles() => _db.getAllFiles();
  Future<List<VaultFile>> getTrashedFiles() => _db.getTrashedFiles();
  Future<List<VaultFile>> getFilesByAlbum(String albumId) =>
      _db.getFilesByAlbum(albumId);
  Future<List<VaultFile>> searchFiles(String query) => _db.searchFiles(query);
  Future<Map<String, int>> getStats() => _db.getStats();

  /// Decrypt a file to temp for viewing
  Future<String> openFile(VaultFile file) async {
    final ext = file.fileExtension.isEmpty ? 'bin' : file.fileExtension;
    return await _enc.decryptFileToTemp(file.encryptedPath, file.id, ext);
  }

  Future<Uint8List?> getThumbnailBytes(VaultFile file) async {
    if (file.thumbnailPath == null) return null;
    return await _enc.readThumbnail(file.thumbnailPath!);
  }

  // ---- TRASH ----

  Future<void> moveToTrash(List<String> fileIds) async {
    for (final id in fileIds) {
      await _db.moveToTrash(id);
    }
  }

  Future<void> restoreFromTrash(List<String> fileIds) async {
    for (final id in fileIds) {
      await _db.restoreFromTrash(id);
    }
  }

  Future<void> permanentDelete(List<VaultFile> files) async {
    for (final file in files) {
      await _enc.deleteEncryptedFile(file.encryptedPath);
      if (file.thumbnailPath != null) {
        await _enc.deleteThumbnail(file.thumbnailPath!);
      }
      await _db.permanentDeleteFile(file.id);
    }
  }

  Future<void> emptyTrash() async {
    final paths = await _db.getTrashedFilePaths();
    for (final path in paths) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _db.emptyTrash();
  }

  // ---- ALBUMS ----

  Future<List<Album>> getAllAlbums() => _db.getAllAlbums();

  Future<Album> createAlbum(String name) async {
    final album = Album(
      id: _uuid.v4(),
      name: name,
      dateCreated: DateTime.now(),
    );
    await _db.insertAlbum(album);
    return album;
  }

  Future<void> renameAlbum(String albumId, String newName) async {
    final albums = await _db.getAllAlbums();
    final album = albums.firstWhere((a) => a.id == albumId);
    await _db.updateAlbum(album.copyWith(name: newName));
  }

  Future<void> deleteAlbum(String albumId) async {
    await _db.deleteAlbum(albumId);
  }

  Future<void> moveFilesToAlbum(List<String> fileIds, String? albumId) async {
    for (final id in fileIds) {
      await _db.moveFileToAlbum(id, albumId);
    }
  }

  // ---- EXPORT ----

  Future<void> exportFile(VaultFile file) async {
    final tempPath = await openFile(file);
    await Share.shareXFiles([XFile(tempPath)], subject: file.originalName);
  }

  // ---- RESTORATION ----

  Future<bool> restoreToGallery(VaultFile file) async {
    try {
      final tempPath = await openFile(file);
      final result = await ImageGallerySaver.saveFile(tempPath);
      if (result != null && result['isSuccess'] == true) {
        // Optionally delete from vault after successful restoration
        // await permanentDelete([file]);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Restoration failed: $e');
      return false;
    }
  }

  // ---- CLEANUP ----

  Future<void> clearTempFiles() async {
    await _enc.clearTempFiles();
  }

  Future<int> getVaultStorageBytes() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final vaultDir = Directory('${appDir.path}/vault_encrypted');
      if (!await vaultDir.exists()) return 0;
      int total = 0;
      await for (final entity in vaultDir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) total += await entity.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }
}
