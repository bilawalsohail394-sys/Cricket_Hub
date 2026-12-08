import 'package:sqflite/sqflite.dart';

import '../models/player.dart';

class PlayerRepository {
  const PlayerRepository({required this.database});

  final Database database;

  Future<bool> nameExists(String name, {int? excludePlayerId}) async {
    final normalized = name.trim().toLowerCase();
    final rows = await database.rawQuery(
      '''
      SELECT player_id FROM Players
      WHERE lower(trim(name)) = ?
      ${excludePlayerId == null ? '' : 'AND player_id != ?'}
      LIMIT 1
      ''',
      excludePlayerId == null ? [normalized] : [normalized, excludePlayerId],
    );
    return rows.isNotEmpty;
  }

  Future<int> insert(Player player) async {
    if (await nameExists(player.name)) {
      throw ArgumentError('A player with this name already exists');
    }
    return database.insert('Players', player.toMap()..remove('player_id'));
  }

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

  Future<int> update(Player player) async {
    final playerId = player.playerId;
    if (playerId == null) {
      throw ArgumentError.value(
        playerId,
        'player.playerId',
        'Must not be null',
      );
    }
    if (await nameExists(player.name, excludePlayerId: playerId)) {
      throw ArgumentError('A player with this name already exists');
    }
    return database.update(
      'Players',
      player.toMap()..remove('player_id'),
      where: 'player_id = ?',
      whereArgs: [playerId],
    );
  }

  Future<int> delete(int playerId) async {
    final deliveryRows = await database.rawQuery(
      '''
      SELECT COUNT(*) AS count FROM Deliveries
      WHERE striker_id = ? OR non_striker_id = ? OR bowler_id = ?
         OR dismissed_player_id = ?
      ''',
      [playerId, playerId, playerId, playerId],
    );
    if ((deliveryRows.first['count'] as int) > 0) {
      throw ArgumentError('This player has recorded deliveries');
    }

    final squadRows = await database.query(
      'MatchSquads',
      where: 'player_id = ?',
      whereArgs: [playerId],
      limit: 1,
    );
    if (squadRows.isNotEmpty) {
      throw ArgumentError('This player belongs to an existing match squad');
    }

    final teamRows = await database.query(
      'Teams',
      where: 'captain_id = ? OR vice_captain_id = ?',
      whereArgs: [playerId, playerId],
      limit: 1,
    );
    if (teamRows.isNotEmpty) {
      throw ArgumentError(
        'Change this player assignment from captain or vice-captain first',
      );
    }

    return database.transaction((transaction) async {
      await transaction.delete(
        'TeamPlayers',
        where: 'player_id = ?',
        whereArgs: [playerId],
      );
      return transaction.delete(
        'Players',
        where: 'player_id = ?',
        whereArgs: [playerId],
      );
    });
  }

  Future<List<Player>> searchAndFilter({
    String query = '',
    String? role,
  }) async {
    final conditions = <String>[];
    final arguments = <Object>[];
    if (query.trim().isNotEmpty) {
      conditions.add('name LIKE ?');
      arguments.add('%${query.trim()}%');
    }
    if (role != null && role != 'All') {
      conditions.add('role = ?');
      arguments.add(role);
    }
    final rows = await database.query(
      'Players',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Player.fromMap).toList(growable: false);
  }
}
