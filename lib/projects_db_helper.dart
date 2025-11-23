import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/material.dart';
import 'project_materials_db_helper.dart';
import 'dart:io';

class ProjectsDbHelper {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDb("projects.db");
    return _database!;
  }

  static Future<Database> _initDb(String dbname) async {
    final dbpath = await getDatabasesPath();
    final path = join(dbpath, dbname);
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE projects(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            imagePath TEXT
          )
        ''');
      },
    );
  }

  static Future<String?> insertProject(String name, {String? imagePath}) async {
    final db = await database;
    // Check for duplicate name
    final existing = await db.query('projects', where: 'name = ?', whereArgs: [name]);
    if (existing.isNotEmpty) {
      return 'A project with this name already exists.';
    }
    final data = {
      'name': name,
      'imagePath': imagePath,
    };
    await db.insert('projects', data);
    return null; // Success
  }

  static Future<List<Map<String, dynamic>>> getAllProjects() async {
    final db = await database;
    return await db.query('projects');
  }

  static Future<Map<String, dynamic>?> getProjectById(int id) async {
    final db = await database;
    final result = await db.query('projects', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> searchProjects(String projName) async {
    final db = await database;
    return await db.query(
      'projects',
      where: 'name LIKE ?',
      whereArgs: ['%$projName%'],
    );
  }

  static Future<String?> updateProjectById(int id, String newName, {String? imagePath}) async {
    final db = await database;
    final target = await db.query('projects', where: 'id = ?', whereArgs: [id]);
    if (target.isEmpty) {
      return 'Project not found';
    }
    // Check for duplicate name (excluding current project)
    final duplicate = await db.query(
      'projects',
      where: 'name = ? AND id != ?',
      whereArgs: [newName, id],
    );
    if (duplicate.isNotEmpty) {
      return 'A project with this name already exists.';
    }

    // --- Begin: Rename materials DB file if project name changes ---
    final oldName = target.first['name'];
    if (oldName != newName) {
      final dbPath = await getDatabasesPath();
      final oldDbFile = File(join(dbPath, 'project_${oldName}.db'));
      final newDbFile = File(join(dbPath, 'project_${newName}.db'));
      if (await oldDbFile.exists()) {
        await oldDbFile.rename(newDbFile.path);
      }
    }
    // --- End: Rename materials DB file ---

    final data = {
      'name': newName,
      if (imagePath != null) 'imagePath': imagePath,
    };
    await db.update(
      'projects',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
    return null; // Success
  }

  static Future<bool> deleteProjectById(int id, BuildContext context) async {
    final db = await database;

    // Get the project name to construct the project DB name
    final project = await getProjectById(id);
    if (project == null) return false;
    final projectDbName = "project_${project['name']}.db";

    // Clear all materials from the project's materials DB
    await ProjectMaterialsDbHelper.clearProjectMaterials(projectDbName, context);

    // Optionally, delete the project materials database file itself:
    // import 'dart:io';
    // final dbPath = await getDatabasesPath();
    // final file = File(join(dbPath, projectDbName));
    // if (await file.exists()) await file.delete();

    // Now delete the project from the projects table
    final count = await db.delete(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }
}