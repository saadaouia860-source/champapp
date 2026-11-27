import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../models/club.dart';
import '../models/joueur.dart';

class SQLHelper {
  SQLHelper._();
  static final SQLHelper instance = SQLHelper._();

  static Database? _database;
  static bool _useWebFallback = false;

  static const String _clubsKey = 'champapp_clubs_v3';
  static const String _joueursKey = 'champapp_joueurs_v3';

  static Future<void> createTables(Database database) async {
    await database.execute(
      'CREATE TABLE Club (Id INTEGER PRIMARY KEY AUTOINCREMENT, Libelle TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE Joueur (Id INTEGER PRIMARY KEY AUTOINCREMENT, Nom TEXT NOT NULL, Prenom TEXT NOT NULL, DateNaiss TEXT NOT NULL, Tel TEXT NOT NULL, Photo TEXT, Role TEXT NOT NULL DEFAULT \'Midfielder\', ClubId INTEGER, FOREIGN KEY (ClubId) REFERENCES Club(Id) ON DELETE SET NULL)',
    );
    final c1 = await database.insert('Club', {'Libelle': 'Sporting Lions'});
    final c2 = await database.insert('Club', {'Libelle': 'Atlas United'});
    await database.insert('Joueur', {
      'Nom': 'Ben Ali',
      'Prenom': 'Karim',
      'DateNaiss': '2001-04-15',
      'Tel': '+216 50 111 222',
      'Photo': '',
      'Role': 'Forward',
      'ClubId': c1,
    });
    await database.insert('Joueur', {
      'Nom': 'Mansouri',
      'Prenom': 'Youssef',
      'DateNaiss': '2000-09-22',
      'Tel': '+216 55 333 444',
      'Photo': '',
      'Role': 'Midfielder',
      'ClubId': c2,
    });
    await database.insert('Joueur', {
      'Nom': 'Trabelsi',
      'Prenom': 'Mehdi',
      'DateNaiss': '1999-06-10',
      'Tel': '+216 22 777 888',
      'Photo': '',
      'Role': 'Defender',
      'ClubId': null,
    });
  }

  static Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await database.execute(
        "ALTER TABLE Joueur ADD COLUMN Role TEXT NOT NULL DEFAULT 'Midfielder'",
      );
    }
    if (oldVersion < 3) {
      await database.execute('DROP TABLE IF EXISTS Joueur');
      await database.execute(
        'CREATE TABLE Joueur (Id INTEGER PRIMARY KEY AUTOINCREMENT, Nom TEXT NOT NULL, Prenom TEXT NOT NULL, DateNaiss TEXT NOT NULL, Tel TEXT NOT NULL, Photo TEXT, Role TEXT NOT NULL DEFAULT \'Midfielder\', ClubId INTEGER, FOREIGN KEY (ClubId) REFERENCES Club(Id) ON DELETE SET NULL)',
      );
    }
  }

  static Future<Database> db() async {
    if (_database != null) return _database!;
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      _database = await openDatabase(
        'championship.db',
        version: 3,
        onCreate: (d, v) => createTables(d),
        onUpgrade: _onUpgrade,
      );
      return _database!;
    }
    final path = join(await getDatabasesPath(), 'championship.db');
    _database = await openDatabase(
      path,
      version: 3,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) => createTables(d),
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<List> _loadList(SharedPreferences prefs, String key, List seed) async {
    if (!prefs.containsKey(key)) {
      await prefs.setString(key, jsonEncode(seed));
    }
    final raw = jsonDecode(prefs.getString(key) ?? '[]') as List;
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _saveList(SharedPreferences prefs, String key, List items) async {
    await prefs.setString(key, jsonEncode(items));
  }

  int _nextId(List items) {
    if (items.isEmpty) return 1;
    var maxId = 0;
    for (final item in items) {
      final id = (item['Id'] as int?) ?? 0;
      if (id > maxId) maxId = id;
    }
    return maxId + 1;
  }

  Future<List> _clubsFallback(SharedPreferences prefs) async {
    return _loadList(prefs, _clubsKey, [
      {'Id': 1, 'Libelle': 'Sporting Lions'},
      {'Id': 2, 'Libelle': 'Atlas United'},
    ]);
  }

  Future<List> _joueursFallback(SharedPreferences prefs) async {
    return _loadList(prefs, _joueursKey, [
      {
        'Id': 1,
        'Nom': 'Ben Ali',
        'Prenom': 'Karim',
        'DateNaiss': '2001-04-15',
        'Tel': '+216 50 111 222',
        'Photo': '',
        'Role': 'Forward',
        'ClubId': 1,
      },
      {
        'Id': 2,
        'Nom': 'Mansouri',
        'Prenom': 'Youssef',
        'DateNaiss': '2000-09-22',
        'Tel': '+216 55 333 444',
        'Photo': '',
        'Role': 'Midfielder',
        'ClubId': 2,
      },
      {
        'Id': 3,
        'Nom': 'Trabelsi',
        'Prenom': 'Mehdi',
        'DateNaiss': '1999-06-10',
        'Tel': '+216 22 777 888',
        'Photo': '',
        'Role': 'Defender',
        'ClubId': null,
      },
    ]);
  }

  Future<int> insertClub(Club club) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.insert(
          'Club',
          club.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final clubs = await _clubsFallback(prefs);
    final id = _nextId(clubs);
    clubs.add({'Id': id, 'Libelle': club.libelle});
    await _saveList(prefs, _clubsKey, clubs);
    return id;
  }

  Future<List<Club>> getClubs() async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        final rows = await d.query('Club', orderBy: 'Libelle ASC');
        return rows.map(Club.fromMap).toList();
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final clubs = await _clubsFallback(prefs);
    final list = clubs
        .map((m) => Club.fromMap(Map<String, dynamic>.from(m as Map)))
        .toList();
    list.sort(
      (a, b) => a.libelle.toLowerCase().compareTo(b.libelle.toLowerCase()),
    );
    return list;
  }

  Future<int> updateClub(Club club) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.update(
          'Club',
          club.toMap(),
          where: 'Id = ?',
          whereArgs: [club.id],
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final clubs = await _clubsFallback(prefs);
    final idx = clubs.indexWhere((c) => c['Id'] == club.id);
    if (idx == -1) return 0;
    clubs[idx]['Libelle'] = club.libelle;
    await _saveList(prefs, _clubsKey, clubs);
    return 1;
  }

  Future<int> deleteClub(int id) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        await d.update(
          'Joueur',
          {'ClubId': null},
          where: 'ClubId = ?',
          whereArgs: [id],
        );
        return await d.delete('Club', where: 'Id = ?', whereArgs: [id]);
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final clubs = await _clubsFallback(prefs);
    clubs.removeWhere((c) => c['Id'] == id);
    await _saveList(prefs, _clubsKey, clubs);
    final joueurs = await _joueursFallback(prefs);
    for (final rawJ in joueurs) {
      final j = Map<String, dynamic>.from(rawJ as Map);
      if (j['ClubId'] == id) {
        j['ClubId'] = null;
      }
    }
    await _saveList(prefs, _joueursKey, joueurs);
    return 1;
  }

  Future<int> insertJoueur(Joueur joueur) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.insert(
          'Joueur',
          joueur.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final joueurs = await _joueursFallback(prefs);
    final id = _nextId(joueurs);
    joueurs.add({
      'Id': id,
      'Nom': joueur.nom,
      'Prenom': joueur.prenom,
      'DateNaiss': joueur.dateNaiss,
      'Tel': joueur.tel,
      'Photo': joueur.photo,
      'Role': joueur.role,
      'ClubId': joueur.clubId,
    });
    await _saveList(prefs, _joueursKey, joueurs);
    return id;
  }

  Future<List<Joueur>> getJoueurs({
    int? clubId,
    bool freeAgentsOnly = false,
    String? query,
  }) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        final where = <String>[];
        final args = <dynamic>[];
        if (freeAgentsOnly) {
          where.add('j.ClubId IS NULL');
        } else if (clubId != null) {
          where.add('j.ClubId = ?');
          args.add(clubId);
        }
        if (query != null && query.trim().isNotEmpty) {
          final p = '%${query.trim()}%';
          where.add(
            '(j.Nom LIKE ? OR j.Prenom LIKE ? OR COALESCE(c.Libelle, \'Free Agent\') LIKE ? OR j.Tel LIKE ? OR j.Role LIKE ?)',
          );
          args.addAll([p, p, p, p, p]);
        }
        final wSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
        final rows = await d.rawQuery(
          'SELECT j.*, c.Libelle AS ClubLibelle FROM Joueur j LEFT JOIN Club c ON j.ClubId = c.Id $wSql ORDER BY j.Nom ASC, j.Prenom ASC',
          args,
        );
        return rows.map(Joueur.fromMap).toList();
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final clubs = await _clubsFallback(prefs);
    final joueurs = await _joueursFallback(prefs);
    final clubNames = <int, String>{
      for (final c in clubs) (c['Id'] as int): ((c['Libelle'] as String?) ?? ''),
    };
    final q = (query ?? '').trim().toLowerCase();
    final out = <Joueur>[];
    for (final rawJ in joueurs) {
      final j = Map<String, dynamic>.from(rawJ as Map);
      final cid = j['ClubId'] as int?;
      if (freeAgentsOnly && cid != null) continue;
      if (!freeAgentsOnly && clubId != null && cid != clubId) continue;

      final cName = cid == null ? 'Free Agent' : (clubNames[cid] ?? '');
      final nom = (j['Nom'] as String?) ?? '';
      final prenom = (j['Prenom'] as String?) ?? '';
      final tel = (j['Tel'] as String?) ?? '';
      final role = (j['Role'] as String?) ?? '';
      if (q.isNotEmpty) {
        final match = nom.toLowerCase().contains(q) ||
            prenom.toLowerCase().contains(q) ||
            cName.toLowerCase().contains(q) ||
            tel.toLowerCase().contains(q) ||
            role.toLowerCase().contains(q);
        if (!match) continue;
      }
      out.add(Joueur.fromMap({...j, 'ClubLibelle': cName}));
    }
    out.sort((a, b) {
      final cmp = a.nom.toLowerCase().compareTo(b.nom.toLowerCase());
      return cmp != 0
          ? cmp
          : a.prenom.toLowerCase().compareTo(b.prenom.toLowerCase());
    });
    return out;
  }

  Future<int> updateJoueur(Joueur joueur) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.update(
          'Joueur',
          joueur.toMap(),
          where: 'Id = ?',
          whereArgs: [joueur.id],
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final joueurs = await _joueursFallback(prefs);
    final idx = joueurs.indexWhere((j) => j['Id'] == joueur.id);
    if (idx == -1) return 0;
    joueurs[idx] = {
      'Id': joueur.id,
      'Nom': joueur.nom,
      'Prenom': joueur.prenom,
      'DateNaiss': joueur.dateNaiss,
      'Tel': joueur.tel,
      'Photo': joueur.photo,
      'Role': joueur.role,
      'ClubId': joueur.clubId,
    };
    await _saveList(prefs, _joueursKey, joueurs);
    return 1;
  }

  Future<int> releaseToFreeMarket(int joueurId) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.update(
          'Joueur',
          {'ClubId': null},
          where: 'Id = ?',
          whereArgs: [joueurId],
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final joueurs = await _joueursFallback(prefs);
    final idx = joueurs.indexWhere((j) => j['Id'] == joueurId);
    if (idx == -1) return 0;
    joueurs[idx]['ClubId'] = null;
    await _saveList(prefs, _joueursKey, joueurs);
    return 1;
  }

  Future<int> signFreeAgent(int joueurId, int clubId) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.update(
          'Joueur',
          {'ClubId': clubId},
          where: 'Id = ?',
          whereArgs: [joueurId],
        );
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final joueurs = await _joueursFallback(prefs);
    final idx = joueurs.indexWhere((j) => j['Id'] == joueurId);
    if (idx == -1) return 0;
    joueurs[idx]['ClubId'] = clubId;
    await _saveList(prefs, _joueursKey, joueurs);
    return 1;
  }

  Future<int> deleteJoueur(int id) async {
    if (!_useWebFallback) {
      try {
        final d = await db();
        return await d.delete('Joueur', where: 'Id = ?', whereArgs: [id]);
      } catch (_) {
        if (!kIsWeb) rethrow;
        _useWebFallback = true;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final joueurs = await _joueursFallback(prefs);
    joueurs.removeWhere((j) => j['Id'] == id);
    await _saveList(prefs, _joueursKey, joueurs);
    return 1;
  }
}