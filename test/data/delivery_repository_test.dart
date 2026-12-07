import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/models/cricket_match.dart';
import 'package:cricket_hub/data/models/delivery.dart';
import 'package:cricket_hub/data/models/player.dart';
import 'package:cricket_hub/data/models/team.dart';
import 'package:cricket_hub/data/repositories/delivery_repository.dart';
import 'package:cricket_hub/data/repositories/match_repository.dart';
import 'package:cricket_hub/data/repositories/player_repository.dart';
import 'package:cricket_hub/data/repositories/team_repository.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;
  late DeliveryRepository deliveries;
  late int matchId;
  late int batterId;
  late int nonStrikerId;
  late int bowlerId;

  setUp(() async {
    database = await createTestDatabase();
    deliveries = DeliveryRepository(database: database);
    final players = PlayerRepository(database: database);
    final teams = TeamRepository(database: database);
    final matches = MatchRepository(database: database);
    batterId = await players.insert(
      const Player(name: 'Batter One', role: 'Batter'),
    );
    nonStrikerId = await players.insert(
      const Player(name: 'Batter Two', role: 'Batter'),
    );
    bowlerId = await players.insert(
      const Player(name: 'Bowler One', role: 'Bowler'),
    );
    final teamA = await teams.insert(const Team(teamName: 'Blue'));
    final teamB = await teams.insert(const Team(teamName: 'Gold'));
    matchId = await matches.insert(
      CricketMatch(
        teamAId: teamA,
        teamBId: teamB,
        overs: 10,
        matchDate: DateTime.utc(2026, 12, 7),
      ),
    );
  });

  tearDown(() => database.close());

  Delivery sampleDelivery({int? id, int runs = 1}) => Delivery(
    deliveryId: id,
    matchId: matchId,
    innings: 1,
    overNo: 0,
    ballNo: 1,
    strikerId: batterId,
    nonStrikerId: nonStrikerId,
    bowlerId: bowlerId,
    runsOffBat: runs,
  );

  test('creates, reads, filters, and updates delivery records', () async {
    final deliveryId = await deliveries.insert(sampleDelivery());

    expect((await deliveries.getById(deliveryId))?.runsOffBat, 1);
    expect(
      (await deliveries.deliveriesForInnings(
        matchId: matchId,
        innings: 1,
      )).single.deliveryId,
      deliveryId,
    );
    expect((await deliveries.deliveriesForMatch(matchId)).length, 1);
    expect(await deliveries.update(sampleDelivery(id: deliveryId, runs: 4)), 1);
    expect((await deliveries.getById(deliveryId))?.runsOffBat, 4);
  });

  test(
    'deletes the most recently recorded delivery and handles empty innings',
    () async {
      final firstId = await deliveries.insert(sampleDelivery());
      final lastId = await deliveries.insert(sampleDelivery(runs: 2));

      expect(
        await deliveries.deleteLastDelivery(matchId: matchId, innings: 1),
        lastId,
      );
      expect(await deliveries.getById(firstId), isNotNull);
      expect(await deliveries.getById(lastId), isNull);
      expect(
        await deliveries.deleteLastDelivery(matchId: matchId, innings: 2),
        isNull,
      );
    },
  );

  test('deletes a delivery by id', () async {
    final id = await deliveries.insert(sampleDelivery());
    expect(await deliveries.delete(id), 1);
    expect(await deliveries.getById(id), isNull);
  });
}
