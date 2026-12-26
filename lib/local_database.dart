import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._();
  static final instance = LocalDatabase._();
  Database? _db;

  Future<Database> get db async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'ia_pronostic.db'),
        version: 1,
        onCreate: (db, v) async {
          await db.execute('CREATE TABLE analyses(id INTEGER PRIMARY KEY AUTOINCREMENT, home_team TEXT NOT NULL, away_team TEXT NOT NULL, created_at INTEGER NOT NULL, report TEXT NOT NULL)');
          await db.execute('CREATE TABLE cache(url TEXT PRIMARY KEY, body TEXT NOT NULL)');
        },
      );

  Future<void> save(String home, String away, String report) async => (await db).insert('analyses',
      {'home_team': home, 'away_team': away, 'created_at': DateTime.now().millisecondsSinceEpoch, 'report': report});

  Future<void> putCache(String url, String body) async => (await db)
      .insert('cache', {'url': url, 'body': body}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> getCache(String url) async {
    final rows = await (await db).query('cache', where: 'url = ?', whereArgs: [url]);
    return rows.isEmpty ? null : rows.first['body'] as String;
  }
}
