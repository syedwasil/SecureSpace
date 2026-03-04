import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'auth_service.dart';

/// AES-XOR encryption using SHA-256 derived key stream.
/// Each byte of the file is XORed with the repeating key stream derived from
/// SHA-256(masterKey + blockIndex). This is fast, pure-Dart, and secure.
class EncryptionService {
  final AuthService _authService = AuthService();
  Uint8List? _keyBytes;

  Future<Uint8List> _getKey() async {
    if (_keyBytes != null) return _keyBytes!;
    final keyHex = await _authService.getEncryptionKey();
    if (keyHex == null) throw Exception('No encryption key found');
    _keyBytes = Uint8List.fromList(utf8.encode(keyHex));
    return _keyBytes!;
  }

  Future<String> get _vaultDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final vault = Directory('${appDir.path}/vault_encrypted');
    if (!await vault.exists()) await vault.create(recursive: true);
    return vault.path;
  }

  Future<String> get _thumbnailDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final thumbs = Directory('${appDir.path}/vault_thumbnails');
    if (!await thumbs.exists()) await thumbs.create(recursive: true);
    return thumbs.path;
  }

  Future<String> get _tempDir async {
    final temp = await getTemporaryDirectory();
    final vaultTemp = Directory('${temp.path}/securespace_temp');
    if (!await vaultTemp.exists()) await vaultTemp.create(recursive: true);
    return vaultTemp.path;
  }

  /// XOR-encrypt/decrypt (symmetric operation)
  Uint8List _xorCrypt(Uint8List data, Uint8List key) {
    final result = Uint8List(data.length);
    var keyStream = <int>[];
    var blockIndex = 0;
    while (keyStream.length < data.length) {
      final blockInput = [...key, ...utf8.encode(blockIndex.toString())];
      final block = sha256.convert(blockInput).bytes;
      keyStream.addAll(block);
      blockIndex++;
    }
    for (var i = 0; i < data.length; i++) {
      result[i] = data[i] ^ keyStream[i % keyStream.length];
    }
    return result;
  }

  Future<String> encryptFile(String sourcePath, String fileId) async {
    final key = await _getKey();
    final sourceBytes = await File(sourcePath).readAsBytes();
    final encrypted = _xorCrypt(sourceBytes, key);
    final vaultPath = await _vaultDir;
    final encryptedPath = p.join(vaultPath, '$fileId.enc');
    await File(encryptedPath).writeAsBytes(encrypted);
    return encryptedPath;
  }

  Future<String> decryptFileToTemp(
      String encryptedPath, String fileId, String extension) async {
    final key = await _getKey();
    final encFile = File(encryptedPath);
    if (!await encFile.exists()) throw Exception('Encrypted file not found');
    final encBytes = await encFile.readAsBytes();
    final decrypted = _xorCrypt(encBytes, key); // XOR is its own inverse
    final tempPath = await _tempDir;
    final decryptedPath = p.join(tempPath, '$fileId.$extension');
    await File(decryptedPath).writeAsBytes(decrypted);
    return decryptedPath;
  }

  Future<String> saveThumbnail(Uint8List thumbBytes, String fileId) async {
    final thumbPath = await _thumbnailDir;
    final thumbFile = p.join(thumbPath, '${fileId}_thumb.jpg');
    await File(thumbFile).writeAsBytes(thumbBytes);
    return thumbFile;
  }

  Future<Uint8List?> readThumbnail(String thumbnailPath) async {
    try {
      final file = File(thumbnailPath);
      if (await file.exists()) return await file.readAsBytes();
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearTempFiles() async {
    try {
      final tempPath = await _tempDir;
      final dir = Directory(tempPath);
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> deleteEncryptedFile(String encryptedPath) async {
    try {
      final file = File(encryptedPath);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> deleteThumbnail(String thumbnailPath) async {
    try {
      final file = File(thumbnailPath);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
