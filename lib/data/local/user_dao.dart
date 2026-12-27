import 'package:sqflite/sqflite.dart';

import '../../models/user.dart';

class UserDao {
  UserDao(this._db);

  final Database _db;

  Future<User?> getById(String id) async {
    final rows = await _db.query(
      'user',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return User.fromJson(rows.first);
  }

  Future<void> upsert(User user) async {
    await _db.transaction((txn) async {
      final updated = await txn.update(
        'user',
        user.toJson(),
        where: 'id = ?',
        whereArgs: [user.id],
      );

      if (updated == 0) {
        await txn.insert('user', user.toJson());
      }
    });
  }
}
