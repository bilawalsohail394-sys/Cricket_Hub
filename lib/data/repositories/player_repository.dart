import 'package:sqflite/sqflite.dart';

import '../models/player.dart';

class PlayerRepository {
  const PlayerRepository({required this.database});

  final Database database;

  Future<int> insert(Player player) =>
      database.insert('Players', player.toMap()..remove('player_id'));

  Future<Player?> getById(int playerId) async {
    final rows = await database.query(
      'Players',
      where: 'player_id = ?',
      whereArgs: [playerId],
      limit: 1,
    );
    return rows.isEmpty ? null : Player.fromMap(rows.first);
  }

  Future<List<Player>> getAll() async {
    final rows = await database.query(
      'Players',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Player.fromMap).toList(growable: false);
  }

  Future<int> update(Player player) {
    final playerId = player.playerId;
    if (playerId == null) {
      throw ArgumentError.value(
        playerId,
        'player.playerId',
        'Must not be null',
      );
    }
    return database.update(
      'Players',
      player.toMap()..remove('player_id'),
      where: 'player_id = ?',
      whereArgs: [playerId],
    );
  }

  Future<int> delete(int playerId) =>
      database.delete('Players', where: 'player_id = ?', whereArgs: [playerId]);
}
