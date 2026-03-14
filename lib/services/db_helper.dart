import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/merpati.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('merpatis.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Logic for oldVersion < 2
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE merpati ADD COLUMN bapak_luar TEXT');
      await db.execute('ALTER TABLE merpati ADD COLUMN ibu_luar TEXT');
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE merpati (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        ring TEXT,
        id_bapak INTEGER,
        id_ibu INTEGER,
        bapak_luar TEXT,
        ibu_luar TEXT,
        jenis_kelamin TEXT NOT NULL,
        tanggal_menetas TEXT NOT NULL,
        warna TEXT NOT NULL,
        status TEXT,
        catatan_silsilah_luar TEXT
      )
    ''');
  }

  // Create
  Future<int> createMerpati(Merpati merpati) async {
    final db = await instance.database;
    return await db.insert('merpati', merpati.toMap());
  }

  // Read All
  Future<List<Merpati>> getAllMerpati() async {
    final db = await instance.database;
    final result = await db.query('merpati');
    return result.map((json) => Merpati.fromMap(json)).toList();
  }

  // Read One
  Future<Merpati?> getMerpatiById(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'merpati',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Merpati.fromMap(maps.first);
    } else {
      return null;
    }
  }

  // Update
  Future<int> updateMerpati(Merpati merpati) async {
    final db = await instance.database;
    return db.update(
      'merpati',
      merpati.toMap(),
      where: 'id = ?',
      whereArgs: [merpati.id],
    );
  }

  // Delete
  Future<int> deleteMerpati(int id) async {
    final db = await instance.database;
    return await db.delete(
      'merpati',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Special Function: getIndukan (Bapak dan Ibu NULL)
  Future<List<Merpati>> getIndukan() async {
    final db = await instance.database;
    final result = await db.query(
      'merpati',
      where: 'id_bapak IS NULL AND id_ibu IS NULL',
    );
    return result.map((json) => Merpati.fromMap(json)).toList();
  }

  // Special Function: getAnakan (Bapak ATAU Ibu TIDAK NULL)
  Future<List<Merpati>> getAnakan() async {
    final db = await instance.database;
    final result = await db.query(
      'merpati',
      where: 'id_bapak IS NOT NULL OR id_ibu IS NOT NULL',
    );
    return result.map((json) => Merpati.fromMap(json)).toList();
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
