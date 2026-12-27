import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart';

import '../data/auth_repository.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  User? _user;
  bool _isLoading = false;
  bool _isRestoring = false;
  String? _error;

  User? get user => _user;
  String? get uid => _user?.id;

  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.role == UserRole.admin;
  bool get isCustomer => _user?.role == UserRole.customer;

  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  String? get error => _error;

  // LOGIN
  Future<bool> login(String phone, String password) {
    return _run(() async {
      _user = await _repository.login(phone, password);
    });
  }

  // REGISTER
  Future<bool> register(
    String username,
    String phone,
    String password,
  ) {
    return _run(() async {
      _user = await _repository.register(
        username: username,
        phone: phone,
        password: password,
      );
    });
  }

  // RESTORE SESSION
  Future<void> restore() async {
    if (_isRestoring || _isLoading) return;

    _isRestoring = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _repository.restore();
    } on FirebaseException catch (e) {
      _error = _errorMessage(e.code);
    } catch (_) {
      _error = 'Нэвтрэлтийг сэргээж чадсангүй';
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  // LOGOUT
  Future<bool> logout() {
    return _run(() async {
      await _repository.logout();
      _user = null;
    });
  }

  void clearError() {
    if (_error == null) return;

    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_isLoading || _isRestoring) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _errorMessage(e.code);
      return false;
    } on FirebaseException catch (e) {
      _error = _errorMessage(e.code);
      return false;
    } catch (_) {
      _error = 'Алдаа гарлаа. Дахин оролдоно уу.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _errorMessage(String code) {
    return switch (code) {
      'email-already-in-use' =>
        'Утасны дугаар бүртгэлтэй байна',

      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Утасны дугаар эсвэл нууц үг буруу',

      'weak-password' =>
        'Нууц үг хамгийн багадаа 6 тэмдэгт байна',

      'network-request-failed' ||
      'unavailable' =>
        'Интернэт холболтоо шалгана уу',

      'too-many-requests' =>
        'Хэт олон оролдлого хийсэн байна',

      'user-disabled' =>
        'Хэрэглэгчийн бүртгэл идэвхгүй байна',

      'permission-denied' =>
        'Хандах эрхгүй байна',

      _ => 'Алдаа гарлаа. Дахин оролдоно уу.',
    };
  }
}