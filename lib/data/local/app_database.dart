import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const _dbName = 'cargo.db';
const _dbVersion = 1;

Future<Database> openAppDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), _dbName);

  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: _dbVersion,
      onConfigure: (db) {
        return db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user (
            id TEXT PRIMARY KEY NOT NULL,
            username TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            firstName TEXT NOT NULL DEFAULT '',
            lastName TEXT NOT NULL DEFAULT '',
            image TEXT NOT NULL DEFAULT '',
            role TEXT NOT NULL DEFAULT 'customer'
              CHECK (role IN ('customer', 'admin'))
          )
        ''');

        await db.execute('''
          CREATE TABLE cargo (
            trckCode TEXT PRIMARY KEY NOT NULL,
            customerID TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            weight REAL CHECK (weight > 0 AND weight <= 1000),
            price INTEGER NOT NULL DEFAULT 0 CHECK (price >= 0),
            status TEXT NOT NULL DEFAULT 'registered'
              CHECK (status IN (
                'registered',
                'arrivedStorage',
                'inTransit',
                'arrivedUB',
                'delivered'
              )),
            createdAt TEXT NOT NULL,

            FOREIGN KEY (customerID)
              REFERENCES user(id)
              ON DELETE RESTRICT
          )
        ''');

        await db.execute('''
          CREATE TABLE cargo_history (
            trckCode TEXT NOT NULL,
            status TEXT NOT NULL
              CHECK (status IN (
                'registered',
                'arrivedStorage',
                'inTransit',
                'arrivedUB',
                'delivered'
              )),
            changedAt TEXT NOT NULL,

            PRIMARY KEY (trckCode, status),

            FOREIGN KEY (trckCode)
              REFERENCES cargo(trckCode)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_cargo_customer
          ON cargo(customerID)
        ''');

        await db.execute('''
          CREATE INDEX idx_cargo_status
          ON cargo(status)
        ''');
      },
    ),
  );
}
