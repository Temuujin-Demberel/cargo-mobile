import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/cargo_repository.dart';
import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../models/cargo_history.dart';
import '../models/user.dart';

enum CargoListState { loading, error, empty, data }

class CargoProvider extends ChangeNotifier {
  CargoProvider(this._repository);

  final CargoRepository _repository;

  StreamSubscription<CargoLoadResult>? _subscription;

  User? _user;

  List<Cargo> _cargos = [];
  Map<String, User> _owners = {};

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isOffline = false;
  bool _disposed = false;

  String? _error;
  String? _actionError;

  String _search = '';
  CargoStatus? _selectedStatus;

  int _generation = 0;

  // GETTERS
  User? get user => _user;
  String? get uid => _user?.id;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isOffline => _isOffline;

  String? get error => _error;
  String? get actionError => _actionError;

  String get search => _search;
  CargoStatus? get selectedStatus => _selectedStatus;

  bool get canWrite =>
      _user != null &&
      !_isLoading &&
      !_isSaving &&
      !_isOffline &&
      _error == null;

  List<Cargo> get allCargos => List.unmodifiable(_cargos);

  // BIND AUTHENTICATED USER
  void bind(User? user, {bool force = false}) {
    if (_disposed) return;

    if (!force && _user?.id == user?.id && _user?.role == user?.role) {
      return;
    }

    _subscription?.cancel();
    _subscription = null;

    final generation = ++_generation;

    _user = user;
    _cargos = [];
    _owners = {};

    _search = '';
    _selectedStatus = null;

    _error = null;
    _actionError = null;

    _isSaving = false;
    _isOffline = false;
    _isLoading = user != null;

    _notify();

    if (user == null) return;

    _subscription = _repository
        .watch(user)
        .listen(
          (result) {
            if (_disposed || generation != _generation) return;

            _cargos = result.cargos;
            _owners = result.owners;
            _isOffline = result.isOffline;
            _isLoading = false;
            _error = null;

            _notify();
          },
          onError: (Object e, StackTrace stack) {
            if (_disposed || generation != _generation) return;

            if (kDebugMode) {
              debugPrint('Cargo stream error: $e');
              debugPrintStack(stackTrace: stack);
            }

            _isLoading = false;
            _cargos = [];
            _owners = {};
            _error = kDebugMode
                ? e.toString()
                : 'Ачааны мэдээлэл татаж чадсангүй';

            _notify();
          },
        );
  }

  // RETRY
  void retry() => bind(_user, force: true);

  // SEARCH
  void setSearch(String value) {
    _search = value.trim().toLowerCase();
    _notify();
  }

  // FILTER
  void setStatusFilter(CargoStatus? status) {
    _selectedStatus = status;
    _notify();
  }

  void clearFilters() {
    _search = '';
    _selectedStatus = null;
    _notify();
  }

  // FILTERED LIST
  List<Cargo> get cargos {
    return _cargos.where((cargo) {
      final matchesStatus =
          _selectedStatus == null || cargo.status == _selectedStatus;

      final phone = _owners[cargo.customerID]?.phone ?? '';

      final matchesSearch =
          cargo.trckCode.toLowerCase().contains(_search) ||
          phone.contains(_search);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  // LIST STATE
  CargoListState get state {
    if (_isLoading) return CargoListState.loading;

    if (_error != null) return CargoListState.error;

    if (cargos.isEmpty) return CargoListState.empty;

    return CargoListState.data;
  }

  // TOTAL UNPAID PRICE
  int get totalUnpaidPrice => _cargos
      .where((cargo) => cargo.status != CargoStatus.delivered)
      .fold<int>(0, (total, cargo) => total + cargo.price);

  // STATUS COUNTS
  Map<CargoStatus, int> get statusCounts => {
    for (final status in CargoStatus.values)
      status: _cargos.where((c) => c.status == status).length,
  };

  // OWNER
  User? ownerOf(Cargo cargo) => _owners[cargo.customerID];

  // CREATE
  Future<bool> create(String trckCode, String description) =>
      _run((user) => _repository.create(user, trckCode, description));

  // EDIT
  Future<bool> updateDescription(Cargo cargo, String description) =>
      _run((user) => _repository.updateDescription(user, cargo, description));

  // DELETE
  Future<bool> delete(Cargo cargo) =>
      _run((user) => _repository.delete(user, cargo));

  // WEIGHT
  Future<bool> setWeight(Cargo cargo, double weight) =>
      _run((user) => _repository.setWeight(user, cargo, weight));

  // ADVANCE STATUS
  Future<bool> advanceStatus(Cargo cargo) =>
      _run((user) => _repository.advanceStatus(user, cargo));

  // HISTORY
  Future<List<CargoHistory>> getHistory(Cargo cargo) async {
    final user = _user;

    if (user == null) {
      throw StateError('Нэвтэрнэ үү');
    }

    return _repository.getHistory(user, cargo);
  }

  // OPERATION HANDLER
  Future<bool> _run(Future<void> Function(User user) action) async {
    final user = _user;

    if (user == null || !canWrite) {
      _actionError = 'Өөрчлөлт хийх боломжгүй';
      _notify();
      return false;
    }

    final generation = _generation;

    _isSaving = true;
    _actionError = null;

    _notify();

    try {
      await action(user);

      return !_disposed && generation == _generation;
    } catch (e, stack) {
      if (generation == _generation && !_disposed) {
        if (kDebugMode) {
          debugPrint('Cargo write error: $e');
          debugPrintStack(stackTrace: stack);
        }
        _actionError = switch (e) {
          FirebaseException(code: 'permission-denied') => 'Үйлдэл зөвшөөрөгдсөнгүй. Трак код давхардсан эсвэл эрх хүрэлцэхгүй байна.',
          FirebaseException(code: 'unavailable') =>
            'Интернэт холболтоо шалгана уу.',
          StateError(:final message) => message.toString(),
          ArgumentError(:final message) => message.toString(),
          _ => kDebugMode ? e.toString() : 'Өөрчлөлт хадгалж чадсангүй',
        };
      }

      return false;
    } finally {
      if (generation == _generation) {
        _isSaving = false;
        _notify();
      }
    }
  }

  void clearActionError() {
    _actionError = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();

    super.dispose();
  }
}
