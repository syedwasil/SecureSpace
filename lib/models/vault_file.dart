class VaultFile {
  final String id;
  final String originalName;
  final String encryptedPath;
  final String? thumbnailPath;
  final String mimeType;
  final int size;
  final DateTime dateAdded;
  final String? albumId;
  final bool isTrashed;
  final DateTime? trashedAt;

  VaultFile({
    required this.id,
    required this.originalName,
    required this.encryptedPath,
    this.thumbnailPath,
    required this.mimeType,
    required this.size,
    required this.dateAdded,
    this.albumId,
    this.isTrashed = false,
    this.trashedAt,
  });

  bool get isImage => mimeType.startsWith('image/');
  bool get isVideo => mimeType.startsWith('video/');

  String get fileExtension {
    final parts = originalName.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'original_name': originalName,
      'encrypted_path': encryptedPath,
      'thumbnail_path': thumbnailPath,
      'mime_type': mimeType,
      'size': size,
      'date_added': dateAdded.millisecondsSinceEpoch,
      'album_id': albumId,
      'is_trashed': isTrashed ? 1 : 0,
      'trashed_at': trashedAt?.millisecondsSinceEpoch,
    };
  }

  factory VaultFile.fromMap(Map<String, dynamic> map) {
    return VaultFile(
      id: map['id'],
      originalName: map['original_name'],
      encryptedPath: map['encrypted_path'],
      thumbnailPath: map['thumbnail_path'],
      mimeType: map['mime_type'],
      size: map['size'],
      dateAdded: DateTime.fromMillisecondsSinceEpoch(map['date_added']),
      albumId: map['album_id'],
      isTrashed: map['is_trashed'] == 1,
      trashedAt: map['trashed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['trashed_at'])
          : null,
    );
  }

  VaultFile copyWith({
    String? id,
    String? originalName,
    String? encryptedPath,
    String? thumbnailPath,
    String? mimeType,
    int? size,
    DateTime? dateAdded,
    String? albumId,
    bool? isTrashed,
    DateTime? trashedAt,
    bool clearAlbumId = false,
    bool clearTrashedAt = false,
  }) {
    return VaultFile(
      id: id ?? this.id,
      originalName: originalName ?? this.originalName,
      encryptedPath: encryptedPath ?? this.encryptedPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      mimeType: mimeType ?? this.mimeType,
      size: size ?? this.size,
      dateAdded: dateAdded ?? this.dateAdded,
      albumId: clearAlbumId ? null : albumId ?? this.albumId,
      isTrashed: isTrashed ?? this.isTrashed,
      trashedAt: clearTrashedAt ? null : trashedAt ?? this.trashedAt,
    );
  }
}
