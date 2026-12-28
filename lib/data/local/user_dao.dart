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

  Future<void> upsert(User user, {bool replaceStalePhone = false}) async {
    await _db.transaction((txn) async {
      // Only an authenticated, verified profile may replace an old local UID.
      // This removes stale cache entries, never Firestore documents.
      if (replaceStalePhone) {
        final stale = await txn.query(
          'user',
          columns: ['id'],
          where: 'phone = ? AND id <> ?',
          whereArgs: [user.phone, user.id],
        );
        for (final row in stale) {
          final oldId = row['id'] as String;
          await txn.delete(
            'cargo',
            where: 'customerID = ?',
            whereArgs: [oldId],
          );
          await txn.delete('user', where: 'id = ?', whereArgs: [oldId]);
        }
      }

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
