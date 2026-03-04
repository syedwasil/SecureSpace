import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/vault_file.dart';
import '../models/album.dart';

class DatabaseService {
  static Database? _database;
  static const String _dbName = 'securespace.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE vault_files (
        id TEXT PRIMARY KEY,
        original_name TEXT NOT NULL,
        encrypted_path TEXT NOT NULL,
        thumbnail_path TEXT,
        mime_type TEXT NOT NULL,
        size INTEGER NOT NULL,
        date_added INTEGER NOT NULL,
        album_id TEXT,
        is_trashed INTEGER DEFAULT 0,
        trashed_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE albums (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        cover_path TEXT,
        file_count INTEGER DEFAULT 0,
        date_created INTEGER NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_files_album ON vault_files(album_id)');
    await db.execute(
      'CREATE INDEX idx_files_trashed ON vault_files(is_trashed)',
    );
  }

  // ---- FILE OPERATIONS ----

  Future<void> insertFile(VaultFile file) async {
    final db = await database;
    await db.insert(
      'vault_files',
      file.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<VaultFile>> getAllFiles({bool includeTrash = false}) async {
    final db = await database;
    final result = await db.query(
      'vault_files',
      where: includeTrash ? null : 'is_trashed = 0',
      orderBy: 'date_added DESC',
    );
    return result.map((m) => VaultFile.fromMap(m)).toList();
  }

  Future<List<VaultFile>> getFilesByAlbum(String albumId) async {
    final db = await database;
    final result = await db.query(
      'vault_files',
      where: 'album_id = ? AND is_trashed = 0',
      whereArgs: [albumId],
      orderBy: 'date_added DESC',
    );
    return result.map((m) => VaultFile.fromMap(m)).toList();
  }

  Future<List<VaultFile>> getTrashedFiles() async {
    final db = await database;
    final result = await db.query(
      'vault_files',
      where: 'is_trashed = 1',
      orderBy: 'trashed_at DESC',
    );
    return result.map((m) => VaultFile.fromMap(m)).toList();
  }

  Future<List<VaultFile>> searchFiles(String query) async {
    final db = await database;
    final result = await db.query(
      'vault_files',
      where: 'original_name LIKE ? AND is_trashed = 0',
      whereArgs: ['%$query%'],
      orderBy: 'date_added DESC',
    );
    return result.map((m) => VaultFile.fromMap(m)).toList();
  }

  Future<void> updateFile(VaultFile file) async {
    final db = await database;
    await db.update(
      'vault_files',
      file.toMap(),
      where: 'id = ?',
      whereArgs: [file.id],
    );
  }

  Future<void> moveToTrash(String id) async {
    final db = await database;
    await db.update(
      'vault_files',
      {'is_trashed': 1, 'trashed_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restoreFromTrash(String id) async {
    final db = await database;
    await db.update(
      'vault_files',
      {'is_trashed': 0, 'trashed_at': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> permanentDeleteFile(String id) async {
    final db = await database;
    await db.delete('vault_files', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> moveFileToAlbum(String fileId, String? albumId) async {
    final db = await database;
    await db.update(
      'vault_files',
      {'album_id': albumId},
      where: 'id = ?',
      whereArgs: [fileId],
    );
  }

  Future<Map<String, int>> getStats() async {
    final db = await database;
    final total =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM vault_files WHERE is_trashed = 0',
          ),
        ) ??
        0;
    final photos =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM vault_files WHERE is_trashed = 0 AND mime_type LIKE 'image/%'",
          ),
        ) ??
        0;
    final videos =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM vault_files WHERE is_trashed = 0 AND mime_type LIKE 'video/%'",
          ),
        ) ??
        0;
    final totalSize =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COALESCE(SUM(size), 0) FROM vault_files WHERE is_trashed = 0',
          ),
        ) ??
        0;
    return {
      'total': total,
      'photos': photos,
      'videos': videos,
      'totalSize': totalSize,
    };
  }

  // ---- ALBUM OPERATIONS ----

  Future<void> insertAlbum(Album album) async {
    final db = await database;
    await db.insert(
      'albums',
      album.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Album>> getAllAlbums() async {
    final db = await database;
    // Get albums with live file counts
    final result = await db.rawQuery('''
      SELECT a.*, COUNT(f.id) AS file_count,
             (SELECT f2.thumbnail_path FROM vault_files f2 
              WHERE f2.album_id = a.id AND f2.is_trashed = 0 
              ORDER BY f2.date_added DESC LIMIT 1) AS cover_path
      FROM albums a
      LEFT JOIN vault_files f ON f.album_id = a.id AND f.is_trashed = 0
      GROUP BY a.id
      ORDER BY a.date_created DESC
    ''');
    return result.map((m) => Album.fromMap(m)).toList();
  }

  Future<void> updateAlbum(Album album) async {
    final db = await database;
    await db.update(
      'albums',
      {'name': album.name},
      where: 'id = ?',
      whereArgs: [album.id],
    );
  }

  Future<void> deleteAlbum(String id) async {
    final db = await database;
    // Unlink files from album
    await db.update(
      'vault_files',
      {'album_id': null},
      where: 'album_id = ?',
      whereArgs: [id],
    );
    await db.delete('albums', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> emptyTrash() async {
    final db = await database;
    // Return encrypted paths for deletion
    await db.delete('vault_files', where: 'is_trashed = 1');
  }

  Future<List<String>> getTrashedFilePaths() async {
    final db = await database;
    final result = await db.query(
      'vault_files',
      columns: ['encrypted_path', 'thumbnail_path'],
      where: 'is_trashed = 1',
    );
    final paths = <String>[];
    for (final m in result) {
      paths.add(m['encrypted_path'] as String);
      if (m['thumbnail_path'] != null) {
        paths.add(m['thumbnail_path'] as String);
      }
    }
    return paths;
  }
}
