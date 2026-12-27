import 'package:firebase_core/firebase_core.dart';

import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../models/cargo_history.dart';
import '../models/user.dart';
import '../core/permissions.dart';

import 'local/cargo_dao.dart';
import 'local/cargo_history_dao.dart';
import 'local/user_dao.dart';
import 'firebase/cargo_cloud_repository.dart';

class CargoLoadResult {
  const CargoLoadResult({
    required this.cargos,
    required this.isOffline,
  });

  final List<Cargo> cargos;
  final bool isOffline;
}

class CargoRepository {
  CargoRepository(
    this._local,
    this._cloud,
    this._historyDao,
    this._userDao,
  );

  final CargoDao _local;
  final CargoCloudRepository _cloud;
  final CargoHistoryDao _historyDao;
  final UserDao _userDao;

  // LOAD AND SYNCHRONIZE
  Future<CargoLoadResult> load(
    User user, {
    bool offlineOnly = false,
  }) async {
    if (offlineOnly) {
      return _loadCached(user);
    }

    try {
      final cargos = await _cloud.fetchCargos(
        customerID: user.isAdmin ? null : user.id,
      );

      // Ensure foreign key references exist in SQLite.
      await _userDao.upsert(user);

      if (user.isAdmin) {
        final ownerIDs = cargos
            .map((cargo) => cargo.customerID)
            .toSet();

        for (final uid in ownerIDs) {
          final owner = await _cloud.fetchOwner(uid);
          await _userDao.upsert(owner);
        }
      }

      // Retrieve cargo history.
      final histories = <String, List<CargoHistory>>{};

      for (final cargo in cargos) {
        final history = await _cloud.fetchHistory(
          cargo.trckCode,
        );

        final expectedStatuses = CargoStatus.values
            .take(cargo.status.index + 1)
            .toSet();

        final entries = history
            .where((h) => expectedStatuses.contains(h.status))
            .toList();

        if (entries.length != expectedStatuses.length ||
            !entries.map((h) => h.status)
                .toSet()
                .containsAll(expectedStatuses)) {
          throw StateError('Ачааны түүх дутуу байна');
        }

        histories[cargo.trckCode] = entries;
      }

      // Synchronize SQLite atomically.
      await _local.replaceSnapshot(
        cargos: cargos,
        histories: histories,
        customerID: user.isAdmin ? null : user.id,
      );

      return CargoLoadResult(
        cargos: cargos,
        isOffline: false,
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' && user.isCustomer) {
        return _loadCached(user);
      }

      rethrow;
    }
  }

  // OFFLINE CACHE
  Future<CargoLoadResult> _loadCached(User user) async {
    if (!user.isCustomer) {
      throw StateError('Админ интернэттэй байх шаардлагатай');
    }

    return CargoLoadResult(
      cargos: await _local.getByCustomerID(user.id),
      isOffline: true,
    );
  }

  // GET HISTORY
  Future<List<CargoHistory>> getHistory(
    User user,
    Cargo cargo,
  ) {
    if (!Permissions.canView(user, cargo)) {
      throw StateError('Хандах эрхгүй байна');
    }

    return _historyDao.getByTrckCode(cargo.trckCode);
  }

  // GET OWNER
  Future<User?> getOwner(User user, Cargo cargo) {
    if (!Permissions.canView(user, cargo)) {
      throw StateError('Хандах эрхгүй байна');
    }

    return _userDao.getById(cargo.customerID);
  }

  // CREATE
  Future<void> create(
    User user,
    String trckCode,
    String description,
  ) async {
    final cargo = Cargo(
      trckCode: trckCode.trim().toUpperCase(),
      customerID: user.id,
      description: description.trim(),
      createdAt: DateTime.now().toUtc(),
    );

    if (!Permissions.canCreate(user, cargo)) {
      throw StateError('Ачаа нэмэх эрхгүй байна');
    }

    await _cloud.create(cargo);
  }

  // EDIT
  Future<void> updateDescription(
    User user,
    Cargo cargo,
    String description,
  ) async {
    if (!Permissions.canEdit(user, cargo)) {
      throw StateError('Ачааг засах боломжгүй');
    }

    await _cloud.updateDescription(
      cargo.trckCode,
      description,
    );
  }

  // DELETE
  Future<void> delete(User user, Cargo cargo) async {
    if (!Permissions.canDelete(user, cargo)) {
      throw StateError('Ачааг устгах боломжгүй');
    }

    await _cloud.deleteCargo(cargo.trckCode);
  }

  // REGISTER WEIGHT
  Future<void> setWeight(
    User user,
    Cargo cargo,
    double weight,
  ) async {
    if (!Permissions.canSetWeight(user, cargo)) {
      throw StateError('Жин бүртгэх боломжгүй');
    }

    await _cloud.setWeight(cargo.trckCode, weight);
  }

  // ADVANCE STATUS
  Future<void> advanceStatus(
    User user,
    Cargo cargo,
  ) async {
    if (!Permissions.canAdvanceStatus(user, cargo)) {
      throw StateError('Төлөв шилжүүлэх боломжгүй');
    }

    await _cloud.advanceStatus(cargo.trckCode);
  }
}