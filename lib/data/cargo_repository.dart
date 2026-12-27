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
    this.owners = const {},
  });

  final List<Cargo> cargos;
  final bool isOffline;
  final Map<String, User> owners;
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

  // WATCH REAL-TIME CARGO
  Stream<CargoLoadResult> watch(User user) {
    return _cloud
        .watch(customerID: user.isAdmin ? null : user.id)
        .asyncMap((snapshot) async {
      if (snapshot.isFromCache) {
        return _loadCached(user);
      }

      try {
        return await _sync(user, snapshot.cargos);
      } on FirebaseException catch (e) {
        if (e.code == 'unavailable' && user.isCustomer) {
          return _loadCached(user);
        }

        rethrow;
      }
    });
  }

  // MANUAL REFRESH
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

      return await _sync(user, cargos);
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' && user.isCustomer) {
        return _loadCached(user);
      }

      rethrow;
    }
  }

  // SYNCHRONIZE FIREBASE DATA INTO SQLITE
  Future<CargoLoadResult> _sync(
    User user,
    List<Cargo> cargos,
  ) async {
    final owners = <String, User>{
      user.id: user,
    };

    await _userDao.upsert(user);

    // Fetch and cache cargo owners.
    for (final cargo in cargos) {
      if (!Permissions.canView(user, cargo)) {
        throw StateError('Хандах эрхгүй байна');
      }

      if (!owners.containsKey(cargo.customerID)) {
        final owner = await _cloud.fetchOwner(cargo.customerID);

        await _userDao.upsert(owner);

        owners[owner.id] = owner;
      }
    }

    // Retrieve status histories.
    final histories = <String, List<CargoHistory>>{};

    for (final cargo in cargos) {
      histories[cargo.trckCode] = await _getHistory(cargo);
    }

    // Save cargo and history in one SQLite transaction.
    await _local.replaceSnapshot(
      cargos: cargos,
      histories: histories,
      customerID: user.isAdmin ? null : user.id,
    );

    return CargoLoadResult(
      cargos: cargos,
      owners: owners,
      isOffline: false,
    );
  }

  // RETRIEVE HISTORY, REUSING VALID LOCAL HISTORY
  Future<List<CargoHistory>> _getHistory(Cargo cargo) async {
    final cachedCargo = await _local.getByTrckCode(
      cargo.trckCode,
    );

    if (cachedCargo != null &&
        cachedCargo.customerID == cargo.customerID &&
        cachedCargo.createdAt == cargo.createdAt &&
        cachedCargo.status == cargo.status) {
      final cached = await _historyDao.getByTrckCode(
        cargo.trckCode,
      );

      if (_isCompleteHistory(cargo, cached)) {
        return cached;
      }
    }

    final history = await _cloud.fetchHistory(cargo.trckCode);

    final entries =
        history.where((h) => h.status.index <= cargo.status.index).toList();

    if (!_isCompleteHistory(cargo, entries)) {
      throw StateError('Ачааны түүх дутуу байна');
    }

    return entries;
  }

  // VALIDATE HISTORY
  bool _isCompleteHistory(
    Cargo cargo,
    List<CargoHistory> history,
  ) {
    final expectedStatuses =
        CargoStatus.values.take(cargo.status.index + 1).toSet();

    final actualStatuses = history.map((entry) => entry.status).toSet();

    return history.length == expectedStatuses.length &&
        actualStatuses.containsAll(expectedStatuses) &&
        history.every((h) => h.trckCode == cargo.trckCode);
  }

  // OFFLINE CACHE
  Future<CargoLoadResult> _loadCached(User user) async {
    if (!user.isCustomer) {
      throw StateError(
        'Админ интернэттэй байх шаардлагатай',
      );
    }

    return CargoLoadResult(
      cargos: await _local.getByCustomerID(user.id),
      owners: {user.id: user},
      isOffline: true,
    );
  }

  // GET HISTORY
  Future<List<CargoHistory>> getHistory(
    User user,
    Cargo cargo,
  ) async {
    final cached = await _local.getByTrckCode(cargo.trckCode);

    if (cached == null || !Permissions.canView(user, cached)) {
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

  // CREATE CARGO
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

  // EDIT CARGO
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

  // DELETE CARGO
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

    await _cloud.advanceStatus(
      cargo.trckCode,
      expectedStatus: cargo.status,
    );
  }
}
