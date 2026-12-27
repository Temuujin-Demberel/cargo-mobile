import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _subscription = _repository.userChanges().listen(_restore);
  }

  final AuthRepository _repository;

  late final StreamSubscription<String?> _subscription;

  User? _user;
  bool _isLoading = false;
  bool _isRestoring = true;
  bool _isOffline = false;
  bool _disposed = false;

  String? _error;
  int _request = 0;

  User? get user => _user;
  String? get uid => _user?.id;

  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isCustomer => _user?.isCustomer ?? false;

  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  bool get isOffline => _isOffline;

  String? get error => _error;

  // RESTORE USER FROM AUTH STREAM
  Future<void> _restore(String? uid) async {
    if (_isLoading || _disposed) return;

    final request = ++_request;

    _user = null;
    _isRestoring = uid != null;
    _isOffline = false;
    _error = null;

    _notify();

    if (uid == null) return;

    try {
      final result = await _repository.restoreProfile(uid);

      if (_disposed || request != _request) return;

      _user = result.user;
      _isOffline = result.isOffline;
    } on AuthException catch (e) {
      if (request == _request) {
        _error = e.message;
      }
    } catch (_) {
      if (request == _request) {
        _error = 'Хэрэглэгчийн мэдээлэл татаж чадсангүй';
      }
    } finally {
      if (request == _request) {
        _isRestoring = false;
        _notify();
      }
    }
  }

  // LOGIN
  Future<bool> login(String phone, String password) =>
      _run(() => _repository.login(phone, password));

  // REGISTER
  Future<bool> register(
    String username,
    String phone,
    String password,
  ) =>
      _run(() => _repository.register(
            username: username,
            phone: phone,
            password: password,
          ));

  // LOGOUT
  Future<bool> logout() => _run(() async {
        await _repository.logout();
        return null;
      });

  // LOADING AND ERROR HANDLER
  Future<bool> _run(Future<User?> Function() action) async {
    if (_isLoading || _isRestoring || _disposed) return false;

    _isLoading = true;
    _error = null;
    _notify();

    try {
      final user = await action();

      if (_disposed) return false;

      if (user?.id != _repository.currentUid) {
        throw const AuthException(
          'session-changed',
          'Нэвтрэлтийн төлөв өөрчлөгдсөн байна',
        );
      }

      _user = user;
      _isOffline = false;
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Алдаа гарлаа';
      return false;
    } finally {
      _isLoading = false;

      if (!_disposed && _repository.currentUid != _user?.id) {
        unawaited(_restore(_repository.currentUid));
      } else {
        _notify();
      }
    }
  }

  Future<void> retryRestore() => _restore(_repository.currentUid);

  void clearError() {
    _error = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();

    super.dispose();
  }
}
