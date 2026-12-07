import 'package:sqflite/sqflite.dart';

import '../models/delivery.dart';

class DeliveryRepository {
  const DeliveryRepository({required this.database});

  final Database database;

  Future<int> insert(Delivery delivery) =>
      database.insert('Deliveries', delivery.toMap()..remove('delivery_id'));

  Future<Delivery?> getById(int deliveryId) async {
    final rows = await database.query(
      'Deliveries',
      where: 'delivery_id = ?',
      whereArgs: [deliveryId],
      limit: 1,
    );
    return rows.isEmpty ? null : Delivery.fromMap(rows.first);
  }

  Future<List<Delivery>> deliveriesForMatch(int matchId) async {
    final rows = await database.query(
      'Deliveries',
      where: 'match_id = ?',
      whereArgs: [matchId],
      orderBy: 'delivery_id',
    );
    return rows.map(Delivery.fromMap).toList(growable: false);
  }

  Future<List<Delivery>> deliveriesForInnings({
    required int matchId,
    required int innings,
  }) async {
    final rows = await database.query(
      'Deliveries',
      where: 'match_id = ? AND innings = ?',
      whereArgs: [matchId, innings],
      orderBy: 'delivery_id',
    );
    return rows.map(Delivery.fromMap).toList(growable: false);
  }

  Future<int> update(Delivery delivery) {
    final deliveryId = delivery.deliveryId;
    if (deliveryId == null) {
      throw ArgumentError.value(
        deliveryId,
        'delivery.deliveryId',
        'Must not be null',
      );
    }
    return database.update(
      'Deliveries',
      delivery.toMap()..remove('delivery_id'),
      where: 'delivery_id = ?',
      whereArgs: [deliveryId],
    );
  }

  Future<int> delete(int deliveryId) => database.delete(
    'Deliveries',
    where: 'delivery_id = ?',
    whereArgs: [deliveryId],
  );

  Future<int?> deleteLastDelivery({
    required int matchId,
    required int innings,
  }) => database.transaction((transaction) async {
    final rows = await transaction.query(
      'Deliveries',
      columns: ['delivery_id'],
      where: 'match_id = ? AND innings = ?',
      whereArgs: [matchId, innings],
      orderBy: 'delivery_id DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final deliveryId = rows.first['delivery_id'] as int;
    await transaction.delete(
      'Deliveries',
      where: 'delivery_id = ?',
      whereArgs: [deliveryId],
    );
    return deliveryId;
  });
}
