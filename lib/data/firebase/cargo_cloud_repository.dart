import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/cargo.dart';
import '../../models/cargo_status.dart';
import '../../models/cargo_history.dart';
import '../../models/user.dart';
import '../../core/pricing.dart';

typedef CargoSnapshot = ({
  List<Cargo> cargos,
  bool isFromCache,
});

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

  // SHARED QUERY
  Query<Map<String, dynamic>> _cargoQuery({
    String? customerID,
  }) {
    Query<Map<String, dynamic>> query = _cargo;

    if (customerID != null) {
      query = query.where(
        'customerID',
        isEqualTo: customerID,
      );
    }

    return query.orderBy('createdAt', descending: true);
  }

  // WATCH CARGO
  Stream<CargoSnapshot> watch({
    String? customerID,
  }) {
    return _cargoQuery(customerID: customerID)
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) => (
              cargos: snapshot.docs
                  .map((doc) => Cargo.fromJson(doc.data()))
                  .toList(),
              isFromCache: snapshot.metadata.isFromCache,
            ));
  }

  // FETCH CARGO
  Future<List<Cargo>> fetchCargos({
    String? customerID,
  }) async {
    final snapshot = await _cargoQuery(
      customerID: customerID,
    ).get(
      const GetOptions(source: Source.server),
    );

    return snapshot.docs.map((doc) => Cargo.fromJson(doc.data())).toList();
  }

  // GET SINGLE CARGO
  Future<Cargo?> getByTrckCode(String trckCode) async {
    final doc = await _cargo.doc(trckCode).get();

    final data = doc.data();

    return data == null ? null : Cargo.fromJson(data);
  }

  // CREATE CARGO AND INITIAL HISTORY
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

  // UPDATE DESCRIPTION
  Future<void> updateDescription(
    String trckCode,
    String description,
  ) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final cargo = await _readCargo(txn, cargoRef);

      if (!CargoStatusRules.canEdit(cargo)) {
        throw StateError('Ачааг засах боломжгүй');
      }

      txn.update(cargoRef, {
        'description': description.trim(),
      });
    });
  }

  // DELETE CARGO
  Future<void> deleteCargo(String trckCode) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final cargo = await _readCargo(txn, cargoRef);

      if (!CargoStatusRules.canDelete(cargo)) {
        throw StateError('Ачааг устгах боломжгүй');
      }

      final historyRef = _history(trckCode).doc(CargoStatus.registered.name);

      txn.delete(historyRef);
      txn.delete(cargoRef);
    });
  }

  // REGISTER WEIGHT AND CALCULATE PRICE
  Future<void> setWeight(
    String trckCode,
    double weight,
  ) async {
    final price = _pricing.calculate(weight);

    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final cargo = await _readCargo(txn, cargoRef);

      if (!CargoStatusRules.canSetWeight(cargo)) {
        throw StateError(
          'Энэ төлөвт жин бүртгэх боломжгүй',
        );
      }

      txn.update(cargoRef, {
        'weight': weight,
        'price': price,
      });
    });
  }

  // ADVANCE STATUS AND RECORD HISTORY
  Future<void> advanceStatus(
    String trckCode, {
    required CargoStatus expectedStatus,
  }) async {
    final cargoRef = _cargo.doc(trckCode);

    await _db.runTransaction((txn) async {
      final cargo = await _readCargo(txn, cargoRef);

      if (cargo.status != expectedStatus) {
        throw StateError(
          'Ачааны төлөв өөрчлөгдсөн байна. Дахин шалгана уу.',
        );
      }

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

      txn.update(cargoRef, {
        'status': nextStatus.name,
      });

      txn.set(
        _history(trckCode).doc(nextStatus.name),
        history.toJson(),
      );
    });
  }

  // FETCH HISTORY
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

  // WATCH HISTORY
  Stream<List<CargoHistory>> watchHistory(
    String trckCode,
  ) {
    return _history(trckCode).orderBy('changedAt').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => CargoHistory.fromJson(doc.data())).toList());
  }

  // FETCH CUSTOMER PROFILE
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

  // SHARED TRANSACTION READ
  Future<Cargo> _readCargo(
    Transaction txn,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final snapshot = await txn.get(ref);

    final data = snapshot.data();

    if (data == null) {
      throw StateError('Ачаа олдсонгүй');
    }

    return Cargo.fromJson(data);
  }
}
