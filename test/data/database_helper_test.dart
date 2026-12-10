import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/database_helper.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;

  setUp(() async {
    database = await DatabaseHelper.openForTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => database.close());

  test(
    'creates all tables, enables foreign keys, and indexes deliveries',
    () async {
      final tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tableNames = tables.map((row) => row['name']).toSet();
      expect(
        tableNames,
        containsAll({
          'Players',
          'Teams',
          'TeamPlayers',
          'Matches',
          'MatchSquads',
          'Deliveries',
          'InningsLineups',
          'InningsSelections',
        }),
      );

      final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
      expect(foreignKeys.single['foreign_keys'], 1);

      final indexes = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );
      expect(
        indexes.map((row) => row['name']),
        contains('idx_deliveries_match_innings'),
      );
    },
  );

  test('rejects invalid roles and match overs through constraints', () async {
    await expectLater(
      database.insert('Players', {'name': 'Invalid', 'role': 'Keeper'}),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      database.insert('Matches', {
        'team_a_id': 1,
        'team_b_id': 2,
        'overs': 0,
        'match_date': DateTime.utc(2026).toIso8601String(),
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('upgrades an existing version 2 database without losing deliveries', () async {
    await database.close();
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (oldDatabase, version) async {
          await oldDatabase.execute('''
            CREATE TABLE Players (
              player_id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              role TEXT NOT NULL
            )
          ''');
          await oldDatabase.execute('''
            CREATE TABLE Matches (
              match_id INTEGER PRIMARY KEY AUTOINCREMENT,
              team_a_id INTEGER NOT NULL,
              team_b_id INTEGER NOT NULL,
              overs INTEGER NOT NULL,
              match_date TEXT NOT NULL,
              status TEXT NOT NULL
            )
          ''');
          await oldDatabase.execute('''
            CREATE TABLE Deliveries (
              delivery_id INTEGER PRIMARY KEY AUTOINCREMENT,
              match_id INTEGER NOT NULL,
              innings INTEGER NOT NULL,
              over_no INTEGER NOT NULL,
              ball_no INTEGER NOT NULL,
              striker_id INTEGER NOT NULL,
              non_striker_id INTEGER NOT NULL,
              bowler_id INTEGER NOT NULL,
              runs_off_bat INTEGER NOT NULL DEFAULT 0,
              extra_runs INTEGER NOT NULL DEFAULT 0,
              is_wicket INTEGER NOT NULL DEFAULT 0,
              is_legal INTEGER NOT NULL DEFAULT 1
            )
          ''');
        },
      ),
    );
    await database.close();

    database = await DatabaseHelper.openForTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );

    final deliveryColumns = await database.rawQuery('PRAGMA table_info(Deliveries)');
    expect(
      deliveryColumns.map((row) => row['name']),
      containsAll({'completed_runs', 'is_boundary'}),
    );
    final tableNames = (await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    ))
        .map((row) => row['name'])
        .toSet();
    expect(tableNames, containsAll({'InningsLineups', 'InningsSelections'}));
  });
}
