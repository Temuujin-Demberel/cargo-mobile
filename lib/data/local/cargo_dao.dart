import 'package:sqflite/sqflite.dart';

import '../../models/cargo.dart';
import '../../models/cargo_history.dart';
import '../../models/cargo_status.dart';

class CargoDao {
  CargoDao(this._db);

  final Database _db;

  Future<int> insert(Cargo cargo) async {
    if (cargo.status != CargoStatus.registered) {
      throw StateError('Шинэ ачаа бүртгүүлсэн төлөвтэй байна');
    }

    return _db.transaction((txn) async {
      final id = await txn.insert('cargo', cargo.toJson());

      final history = CargoHistory(
        trckCode: cargo.trckCode,
        status: CargoStatus.registered,
        changedAt: cargo.createdAt,
      );

      await txn.insert('cargo_history', history.toJson());

      return id;
    });
  }

  Future<Cargo?> getByTrckCode(String trckCode) async {
    final rows = await _db.query(
      'cargo',
      where: 'trckCode = ?',
      whereArgs: [trckCode],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return Cargo.fromJson(rows.first);
  }

  Future<List<Cargo>> getAll() async {
    final rows = await _db.query('cargo', orderBy: 'createdAt DESC');

    return rows.map(Cargo.fromJson).toList();
  }

  Future<List<Cargo>> getByCustomerID(String customerID) async {
    final rows = await _db.query(
      'cargo',
      where: 'customerID = ?',
      whereArgs: [customerID],
      orderBy: 'createdAt DESC',
    );

    return rows.map(Cargo.fromJson).toList();
  }

  Future<void> advanceStatus(String trckCode) async {
    await _db.transaction((txn) async {
      final rows = await txn.query(
        'cargo',
        where: 'trckCode = ?',
        whereArgs: [trckCode],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('Ачаа олдсонгүй');
      }

      final cargo = Cargo.fromJson(rows.first);

      final nextStatus = CargoStatusRules.next(cargo.status);

      if (nextStatus == null ||
          !CargoStatusRules.canTransition(cargo, nextStatus)) {
        throw StateError('Төлөв шилжүүлэх боломжгүй');
      }

      await txn.update(
        'cargo',
        {'status': nextStatus.name},
        where: 'trckCode = ?',
        whereArgs: [trckCode],
      );

      final history = CargoHistory(
        trckCode: trckCode,
        status: nextStatus,
        changedAt: DateTime.now().toUtc(),
      );

      await txn.insert('cargo_history', history.toJson());
    });
  }

  Future<void> replaceSnapshot({
    required List<Cargo> cargos,
    required Map<String, List<CargoHistory>> histories,
    String? customerID,
  }) async {
    await _db.transaction((txn) async {
      if (customerID == null) {
        await txn.delete('cargo');
      } else {
        await txn.delete(
          'cargo',
          where: 'customerID = ?',
          whereArgs: [customerID],
        );
      }

      for (final cargo in cargos) {
        if (customerID != null && cargo.customerID != customerID) {
          throw StateError('Invalid cargo owner');
        }

        // A deleted tracking code may have been registered by another user.
        // Remove any stale copy (and its history) before caching the new one.
        await txn.delete(
          'cargo',
          where: 'trckCode = ?',
          whereArgs: [cargo.trckCode],
        );
        await txn.insert('cargo', cargo.toJson());

        final history = histories[cargo.trckCode];

        if (history == null) {
          throw StateError('Cargo history missing');
        }

        for (final entry in history) {
          await txn.insert('cargo_history', entry.toJson());
        }
      }
    });
  }
}
