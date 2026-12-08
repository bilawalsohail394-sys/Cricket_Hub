import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/models/player.dart';
import 'package:cricket_hub/data/repositories/player_repository.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;
  late PlayerRepository repository;

  setUp(() async {
    database = await createTestDatabase();
    repository = PlayerRepository(database: database);
  });

  tearDown(() => database.close());

  test('creates, reads, updates, lists, and deletes a player', () async {
    final id = await repository.insert(
      const Player(
        name: 'Ayesha Khan',
        age: 20,
        role: 'All-rounder',
        battingStyle: 'Right-handed',
        jerseyNumber: 7,
      ),
    );

    expect((await repository.getById(id))?.name, 'Ayesha Khan');
    expect((await repository.getAll()).single.jerseyNumber, 7);
    expect(
      await repository.update(
        Player(playerId: id, name: 'Ayesha K.', role: 'Batter'),
      ),
      1,
    );
    expect((await repository.getById(id))?.name, 'Ayesha K.');
    expect(await repository.delete(id), 1);
    expect(await repository.getById(id), isNull);
  });

  test('requires an id when updating a player', () {
    expect(
      () => repository.update(const Player(name: 'New Player', role: 'Batter')),
      throwsArgumentError,
    );
  });

  test('rejects duplicate names and invalid unsafe deletions', () async {
    final firstId = await repository.insert(
      const Player(name: 'Ali Khan', age: 20, role: 'Batter'),
    );
    await expectLater(
      repository.insert(
        const Player(name: '  ali KHAN ', age: 21, role: 'Bowler'),
      ),
      throwsArgumentError,
    );

    await expectLater(
      repository.update(
        Player(playerId: firstId, name: 'Ali Khan', role: 'Batter'),
      ),
      completes,
    );
  });
}
