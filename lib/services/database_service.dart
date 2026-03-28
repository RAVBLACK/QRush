import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/team.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const _dbName = 'hackathon_checkin.db';
  static const _tableName = 'teams';
  static const _archiveTableName = 'team_archive';
  static const _settingsTableName = 'app_settings';
  static const _activeHackathonKey = 'active_hackathon';
  static const _legacyHackathonName = 'Legacy Hackathon';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) {
      return _db!;
    }
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, _dbName),
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName(
            teamId TEXT PRIMARY KEY,
            teamName TEXT NOT NULL,
            checkedIn INTEGER NOT NULL DEFAULT 0,
            checkInTime TEXT,
            hackathonName TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('''
          CREATE TABLE $_archiveTableName(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            archivedAt TEXT NOT NULL,
            hackathonName TEXT NOT NULL,
            teamId TEXT NOT NULL,
            teamName TEXT NOT NULL,
            checkedIn INTEGER NOT NULL,
            checkInTime TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE $_settingsTableName(
            settingKey TEXT PRIMARY KEY,
            settingValue TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $_archiveTableName(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              archivedAt TEXT NOT NULL,
              hackathonName TEXT NOT NULL,
              teamId TEXT NOT NULL,
              teamName TEXT NOT NULL,
              checkedIn INTEGER NOT NULL,
              checkInTime TEXT
            )
          ''');
        }

        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $_settingsTableName(
              settingKey TEXT PRIMARY KEY,
              settingValue TEXT NOT NULL
            )
          ''');

          await db.execute("ALTER TABLE $_tableName ADD COLUMN hackathonName TEXT NOT NULL DEFAULT ''");
          await db.update(
            _tableName,
            {'hackathonName': _legacyHackathonName},
            where: "hackathonName = '' OR hackathonName IS NULL",
          );

          await db.insert(
            _settingsTableName,
            {'settingKey': _activeHackathonKey, 'settingValue': _legacyHackathonName},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      },
    );
    return _db!;
  }

  Future<String> getActiveHackathon() async {
    final db = await database;
    final rows = await db.query(
      _settingsTableName,
      where: 'settingKey = ?',
      whereArgs: [_activeHackathonKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return '';
    }
    return rows.first['settingValue'] as String;
  }

  Future<void> setActiveHackathon(String name) async {
    final db = await database;
    await db.insert(
      _settingsTableName,
      {'settingKey': _activeHackathonKey, 'settingValue': name},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getKnownHackathons() async {
    final db = await database;
    final result = <String>{};

    final active = await getActiveHackathon();
    if (active.trim().isNotEmpty) {
      result.add(active);
    }

    final teamRows = await db.rawQuery(
      "SELECT DISTINCT hackathonName FROM $_tableName WHERE hackathonName IS NOT NULL AND hackathonName != ''",
    );
    for (final row in teamRows) {
      final name = (row['hackathonName'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) {
        result.add(name);
      }
    }

    final archiveRows = await db.rawQuery(
      'SELECT DISTINCT hackathonName FROM $_archiveTableName ORDER BY hackathonName ASC',
    );
    for (final row in archiveRows) {
      final name = (row['hackathonName'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) {
        result.add(name);
      }
    }

    final list = result.toList()..sort();
    return list;
  }

  Future<void> replaceTeams(List<Team> teams, {required String hackathonName}) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_tableName);
      for (final team in teams) {
        await txn.insert(
          _tableName,
          team.copyWith(hackathonName: hackathonName).toMap(),
        );
      }
    });

    await setActiveHackathon(hackathonName);
  }

  Future<Team?> getTeamById(String teamId) async {
    final db = await database;
    final hackathonName = await getActiveHackathon();
    final rows = await db.query(
      _tableName,
      where: 'teamId = ? AND hackathonName = ?',
      whereArgs: [teamId, hackathonName],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Team.fromMap(rows.first);
  }

  Future<List<Team>> getAllTeams() async {
    final db = await database;
    final hackathonName = await getActiveHackathon();
    final rows = await db.query(
      _tableName,
      where: 'hackathonName = ?',
      whereArgs: [hackathonName],
      orderBy: 'teamId ASC',
    );
    return rows.map(Team.fromMap).toList();
  }

  Future<int> getTeamCount() async {
    final db = await database;
    final hackathonName = await getActiveHackathon();
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_tableName WHERE hackathonName = ?',
      [hackathonName],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> getCheckedInCount() async {
    final db = await database;
    final hackathonName = await getActiveHackathon();
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_tableName WHERE checkedIn = 1 AND hackathonName = ?',
      [hackathonName],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<Team?> checkInTeam(String teamId, String timestamp) async {
    final db = await database;

    // Guard with checkedIn = 0 so the same team cannot be checked in twice.
    await db.update(
      _tableName,
      {'checkedIn': 1, 'checkInTime': timestamp},
      where: 'teamId = ? AND checkedIn = 0 AND hackathonName = ?',
      whereArgs: [teamId, await getActiveHackathon()],
    );

    return getTeamById(teamId);
  }

  Future<int> getArchivedRecordCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $_archiveTableName');
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> archiveAndResetCurrentData({required String hackathonName}) async {
    final db = await database;
    final currentTeams = await getAllTeams();
    if (currentTeams.isEmpty) {
      return 0;
    }

    final archivedAt = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      for (final team in currentTeams) {
        await txn.insert(_archiveTableName, {
          'archivedAt': archivedAt,
          'hackathonName': hackathonName,
          'teamId': team.teamId,
          'teamName': team.teamName,
          'checkedIn': team.checkedIn ? 1 : 0,
          'checkInTime': team.checkInTime,
        });
      }
      await txn.delete(_tableName);
    });

    return currentTeams.length;
  }

  Future<List<String>> getArchivedHackathons() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT hackathonName FROM $_archiveTableName GROUP BY hackathonName ORDER BY MAX(archivedAt) DESC',
    );
    return rows.map((row) => row['hackathonName'] as String).toList();
  }

  Future<List<Team>> getArchivedTeamsByHackathon(String hackathonName) async {
    final db = await database;
    final rows = await db.query(
      _archiveTableName,
      where: 'hackathonName = ?',
      whereArgs: [hackathonName],
      orderBy: 'teamId ASC',
    );

    return rows
        .map(
          (row) => Team(
            teamId: row['teamId'] as String,
            teamName: row['teamName'] as String,
            checkedIn: (row['checkedIn'] as int? ?? 0) == 1,
            checkInTime: row['checkInTime'] as String?,
            hackathonName: row['hackathonName'] as String?,
          ),
        )
        .toList();
  }
}
