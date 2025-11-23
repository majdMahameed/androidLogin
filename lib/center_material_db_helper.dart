import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class MaterialDbHelper {
  static Database? _database;

  // Central database for all materials
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb("materials.db");
    return _database!;
  }

  static Future<Database> _initDb(String dbName) async {
    final dbpath = await getDatabasesPath();
    final path = join(dbpath, dbName);
    return await openDatabase(
      path,
      version: 6,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE mat(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            min_value REAL NOT NULL CHECK(min_value >= 0),
            max_value REAL NOT NULL CHECK(max_value >= 0),
            amount INTEGER NOT NULL CHECK(amount >= 0),
            imagePath TEXT,
            usage_count INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < newVersion) {
          await db.execute('ALTER TABLE mat ADD COLUMN usage_count INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
  }

  static Future<int> insertMaterial(
    String name,
    num minVal,
    num maxVal,
    int amount, {
    String? imagePath,
  }) async {
    final db = await database;
    // Try to find an exact match
    final existing = await db.query(
      'mat',
      where: 'name = ? AND min_value = ? AND max_value = ? AND amount = ? AND (imagePath IS ? OR imagePath = ?)',
      whereArgs: [name, minVal, maxVal, amount, imagePath, imagePath],
    );
    if (existing.isNotEmpty) {
      // Just return the id, do not increment usage_count here
      return existing.first['id'] as int;
    }
    // Insert new and return its id
    final data = {
      'name': name,
      'min_value': minVal,
      'max_value': maxVal,
      'amount': amount,
      'imagePath': imagePath,
      'usage_count': 0,
    };
    final insertedId = await db.insert('mat', data);
    return insertedId;
  }

  static Future<void> updateUsageCount(int id, int newCount) async {
    final db = await database;
    if (newCount <= 0) {
      // Print usage count before removing
      print('Material $id usage_count reached 0. Removing from DB.');
      await deleteMaterialById(id);
    } else {
      await db.update(
        'mat',
        {'usage_count': newCount},
        where: 'id = ?',
        whereArgs: [id],
      );
      // Print usage count after updating
      print('Material $id usage_count updated to $newCount');
    }
  }

  static Future<void> deleteMaterialById(int id) async {
    final db = await database;
    await db.delete('mat', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Map<String, dynamic>>> getAllMaterials() async {
    final db = await database;
    return await db.query('mat');
  }

  static Future<Map<String, dynamic>?> getMaterialById(int id) async {
    final db = await database;
    final result = await db.query('mat', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> searchMaterials(String matName) async {
    final db = await database;
    return await db.query(
      'mat',
      where: 'name LIKE ?',
      whereArgs: ['%$matName%'],
    );
  }

  static Future<String?> updateMaterialById(
    int id,
    String newName,
    num minVal,
    num maxVal,
    int amount, {
    String? imagePath,
  }) async {
    final db = await database;
    final target = await db.query('mat', where: 'id = ?', whereArgs: [id]);
    if (target.isEmpty) {
      return 'Material not found';
    }
    final data = {
      'name': newName,
      'min_value': minVal,
      'max_value': maxVal,
      'amount': amount,
      if (imagePath != null) 'imagePath': imagePath,
    };
    await db.update(
      'mat',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
    return null; // Success
  }

  static Future<void> deleteDB() async {
    final dbpath = await getDatabasesPath();
    final path = join(dbpath, "materials.db");
    await deleteDatabase(path);
  }

}