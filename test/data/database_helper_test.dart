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
}
