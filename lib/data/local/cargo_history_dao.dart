import 'package:sqflite/sqflite.dart';

import '../../models/cargo_history.dart';

class CargoHistoryDao {
  CargoHistoryDao(this._db);

  final Database _db;

  Future<List<CargoHistory>> getByTrckCode(
    String trckCode,
  ) async {
    final rows = await _db.query(
      'cargo_history',
      where: 'trckCode = ?',
      whereArgs: [trckCode],
      orderBy: 'changedAt ASC',
    );

    return rows.map(CargoHistory.fromJson).toList();
  }
}
