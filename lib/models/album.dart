class Album {
  final String id;
  final String name;
  final String? coverPath;
  final int fileCount;
  final DateTime dateCreated;

  Album({
    required this.id,
    required this.name,
    this.coverPath,
    this.fileCount = 0,
    required this.dateCreated,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'cover_path': coverPath,
      'file_count': fileCount,
      'date_created': dateCreated.millisecondsSinceEpoch,
    };
  }

  factory Album.fromMap(Map<String, dynamic> map) {
    return Album(
      id: map['id'],
      name: map['name'],
      coverPath: map['cover_path'],
      fileCount: map['file_count'] ?? 0,
      dateCreated: DateTime.fromMillisecondsSinceEpoch(map['date_created']),
    );
  }

  Album copyWith({
    String? id,
    String? name,
    String? coverPath,
    int? fileCount,
    DateTime? dateCreated,
    bool clearCover = false,
  }) {
    return Album(
      id: id ?? this.id,
      name: name ?? this.name,
      coverPath: clearCover ? null : coverPath ?? this.coverPath,
      fileCount: fileCount ?? this.fileCount,
      dateCreated: dateCreated ?? this.dateCreated,
    );
  }
}
