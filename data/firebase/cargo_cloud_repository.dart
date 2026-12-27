import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/cargo.dart';
import '../../models/cargo_status.dart';
import '../../models/cargo_history.dart';
import '../../core/pricing.dart';
import '../../models/user.dart';

class CargoCloudRepository {
  CargoCloudRepository(this._db, this._pricing);

  final FirebaseFirestore _db;
  final Pricing _pricing;

  CollectionReference<Map<String, dynamic>> get _cargo =>
      _db.collection('cargo');

  CollectionReference<Map<String, dynamic>> _history(
    String trckCode,
  ) =>
      _cargo.doc(trckCode).collection('history');

  // CREATE CARGO
  Future<void> create(Cargo cargo) async {
    if (cargo.status != CargoStatus.registered ||
        cargo.weight != null ||
        cargo.price != 0) {
      throw StateError('Шинэ ачааны мэдээлэл буруу байна');
    }

    if (!RegExp(r'^[A-Z0-9]{8,20}$').hasMatch(cargo.trckCode)) {
      throw ArgumentError('Трак код буруу байна');
    }

    final batch = _db.batch();

    final cargoRef = _cargo.doc(cargo.trckCode);

    final history = CargoHistory(
      trckCode: cargo.trckCode,
      status: CargoStatus.registered,
      changedAt: cargo.createdAt,
    );

    batch.set(cargoRef, cargo.toJson());

    batch.set(
      _history(cargo.trckCode).doc(CargoStatus.registered.name),
      history.toJson(),
    );

    await batch.commit();
  }

  // GET SINGLE CARGO
  Future<Cargo?> getByTrckCode(String trckCode) async {
    final doc = await _cargo.doc(trckCode).get();

    final data = doc.data();

    if (data == null) return null;

    return Cargo.fromJson(data);
  }

  // WATCH CUSTOMER'S CARGO
  Stream<List<Cargo>> watchCustomer(String uid) {
    return _cargo
        .where('customerID', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Cargo.fromJson(doc.data()))
              .toList(),
        );
  }

  // WATCH ALL CARGO - ADMIN
  Stream<List<Cargo>> watchAll() {
    return _cargo
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Cargo.fromJson(doc.data()))
              .toList(),
        );
  }

  // WATCH STATUS HISTORY
  Stream<List<CargoHistory>> watchHistory(String trckCode) {
    return _history(trckCode)
        .orderBy('changedAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CargoHistory.fromJson(doc.data()))
              .toList(),
        );
  }

  // ADVANCE STATUS
  Future<void> advanceStatus(String trckCode) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(cargoRef);

      final data = snapshot.data();

      if (data == null) {
        throw StateError('Ачаа олдсонгүй');
      }

      final cargo = Cargo.fromJson(data);

      final nextStatus = CargoStatusRules.next(cargo.status);

      if (nextStatus == null ||
          !CargoStatusRules.canTransition(cargo, nextStatus)) {
        throw StateError('Төлөв шилжүүлэх боломжгүй');
      }

      final history = CargoHistory(
        trckCode: trckCode,
        status: nextStatus,
        changedAt: DateTime.now().toUtc(),
      );

      transaction.update(
        cargoRef,
        {'status': nextStatus.name},
      );

      transaction.set(
        _history(trckCode).doc(nextStatus.name),
        history.toJson(),
      );
    });
  }

  Future<void> setWeight(
    String trckCode,
    double weight,
  ) async {
    final price = _pricing.calculate(weight);

    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final snapshot = await txn.get(cargoRef);

      final data = snapshot.data();

      if (data == null) {
        throw StateError('Ачаа олдсонгүй');
      }

      final cargo = Cargo.fromJson(data);

      if (!CargoStatusRules.canSetWeight(cargo)) {
        throw StateError('Энэ төлөвт жин бүртгэх боломжгүй');
      }

      txn.update(cargoRef, {
        'weight': weight,
        'price': price,
      });
    });
  }

  Future<void> updateDescription(
    String trckCode,
    String description,
  ) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final snapshot = await txn.get(cargoRef);

      final data = snapshot.data();

      if (data == null) {
        throw StateError('Ачаа олдсонгүй');
      }

      final cargo = Cargo.fromJson(data);

      if (!CargoStatusRules.canEdit(cargo)) {
        throw StateError('Ачааг засах боломжгүй');
      }

      txn.update(cargoRef, {
        'description': description.trim(),
      });
    });
  }

  Future<void> deleteCargo(String trckCode) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final snapshot = await txn.get(cargoRef);

      final data = snapshot.data();

      if (data == null) {
        throw StateError('Ачаа олдсонгүй');
      }

      final cargo = Cargo.fromJson(data);

      if (!CargoStatusRules.canDelete(cargo)) {
        throw StateError('Ачааг устгах боломжгүй');
      }

      final historyRef = _history(trckCode)
          .doc(CargoStatus.registered.name);

      txn.delete(historyRef);
      txn.delete(cargoRef);
    });
  }

  Future<List<Cargo>> fetchCargos({
    String? customerID,
  }) async {
    Query<Map<String, dynamic>> query = _cargo;

    if (customerID != null) {
      query = query.where(
        'customerID',
        isEqualTo: customerID,
      );
    }

    final snapshot = await query
        .orderBy('createdAt', descending: true)
        .get(const GetOptions(source: Source.server));

    return snapshot.docs
        .map((doc) => Cargo.fromJson(doc.data()))
        .toList();
  }

  Future<List<CargoHistory>> fetchHistory(
    String trckCode,
  ) async {
    final snapshot = await _history(trckCode)
        .orderBy('changedAt')
        .get(const GetOptions(source: Source.server));

    return snapshot.docs
        .map((doc) => CargoHistory.fromJson(doc.data()))
        .toList();
  }

  Future<User> fetchOwner(String uid) async {
    final doc = await _db
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (data == null || data['id'] != uid) {
      throw StateError('Ачааны эзэмшигч олдсонгүй');
    }

    return User.fromJson(data);
  }
}