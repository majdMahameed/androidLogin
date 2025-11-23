import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'center_material_db_helper.dart';
import 'package:flutter/material.dart';

class ProjectMaterialsDbHelper {
  static Future<Database> getDatabase(String dbName) async {
    final dbpath = await getDatabasesPath();
    final path = join(dbpath, dbName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE project_materials(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            material_id INTEGER NOT NULL,
            amount INTEGER NOT NULL CHECK(amount >= 0),
            min_value REAL NOT NULL,
            max_value REAL NOT NULL,
            note TEXT
          )
        ''');
      },
    );
  }

  // Add a material to the project and increment usage count in central DB
  static Future<void> insertProjectMaterial(
    String dbName,
    int materialId,
    int amount,
    num minValue,
    num maxValue, {
    String? note,
    required BuildContext context,
  }) async {
    final db = await getDatabase(dbName);
    await db.insert('project_materials', {
      'material_id': materialId,
      'amount': amount,
      'min_value': minValue,
      'max_value': maxValue,
      'note': note,
    });

    // Increment usage_count in central DB
    final mat = await MaterialDbHelper.getMaterialById(materialId);
    if (mat != null) {
      final usageCount = (mat['usage_count'] is int)
          ? mat['usage_count']
          : int.tryParse(mat['usage_count'].toString()) ?? 1;
      await MaterialDbHelper.updateUsageCount(materialId, usageCount + 1);

      final updatedMat = await MaterialDbHelper.getMaterialById(materialId);
      if (updatedMat != null) {
        final updatedUsage = (updatedMat['usage_count'] is int)
            ? updatedMat['usage_count']
            : int.tryParse(updatedMat['usage_count'].toString()) ?? 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Material $materialId usage_count after insert: $updatedUsage')),
        );
      }
    }
  }

  // Get all materials for this project (with their central material info)
  static Future<List<Map<String, dynamic>>> getAllProjectMaterials(String dbName) async {
    final db = await getDatabase(dbName);
    // Only returns material_id and amount; join with central DB in your app if you want more info
    return await db.query('project_materials');
  }

  // Update amount or note for a material in this project
  static Future<void> updateProjectMaterial(
    String dbName,
    int rowId,
    int amount,
    num minVal,
    num maxVal, {
    String? note,
    required BuildContext context,
    int? materialId, // Pass this if you want to show usage_count for update
  }) async {
    final db = await getDatabase(dbName);
    final data = {
      'amount': amount,
      'min_value': minVal,
      'max_value': maxVal,
      if (note != null) 'note': note,
    };
    await db.update(
      'project_materials',
      data,
      where: 'id = ?',
      whereArgs: [rowId],
    );

    // Show usage_count if materialId is provided
    if (materialId != null) {
      final mat = await MaterialDbHelper.getMaterialById(materialId);
      if (mat != null) {
        final usageCount = (mat['usage_count'] is int)
            ? mat['usage_count']
            : int.tryParse(mat['usage_count'].toString()) ?? 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Material $materialId usage_count after update: $usageCount')),
        );
      }
    }
  }

  // Remove a material from this project and decrement usage count in central DB
  static Future<void> deleteProjectMaterial(
    String dbName,
    int rowId,
    int materialId,
    BuildContext context,
  ) async {
    final db = await getDatabase(dbName);
    await db.delete(
      'project_materials',
      where: 'id = ?',
      whereArgs: [rowId],
    );

    // Decrement usage_count or delete from central DB
    final mat = await MaterialDbHelper.getMaterialById(materialId);
    if (mat != null) {
      final usageCount = (mat['usage_count'] is int)
          ? mat['usage_count']
          : int.tryParse(mat['usage_count'].toString()) ?? 1;

      await MaterialDbHelper.updateUsageCount(materialId, usageCount - 1);

      // Fetch again to see the updated usage_count (if still exists)
      final updatedMat = await MaterialDbHelper.getMaterialById(materialId);
      if (updatedMat != null) {
        final updatedUsage = (updatedMat['usage_count'] is int)
            ? updatedMat['usage_count']
            : int.tryParse(updatedMat['usage_count'].toString()) ?? 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Material $materialId usage_count after delete: $updatedUsage')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Material $materialId deleted from central DB (usage_count reached 0)')),
        );
      }
    }
  }

  // Optional: clear all materials from this project
  static Future<void> clearProjectMaterials(String dbName, BuildContext context) async {
    final db = await getDatabase(dbName);
    final mats = await db.query('project_materials');
    // Collect both rowId and materialId for each row
    final rows = mats.map((mat) => {'rowId': mat['id'] as int, 'materialId': mat['material_id'] as int}).toList();

    for (final row in rows) {
      await deleteProjectMaterial(dbName, row['rowId']!, row['materialId']!, context);
    }
  }

  static Future<List<num>> calculateMaterials(String dbName) async {
    num sum_min = 0;
    num sum_max = 0;
    num amount_multiply = 1;
    final materials = await getAllProjectMaterials(dbName);
    for (final mat in materials) {
      final min = mat['min_value'] ?? 0;
      final max = mat['max_value'] ?? 0;
      final amount = mat['amount'] ?? 1;
      amount_multiply = amount is num ? amount : num.parse(amount.toString());
      sum_min += min is num ? min * amount_multiply : num.parse(min.toString());
      sum_max += max is num ? max * amount_multiply : num.parse(max.toString());
    }
    return [sum_min, sum_max];
  }
}