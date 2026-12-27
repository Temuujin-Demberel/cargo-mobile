import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user.dart';
import 'local/user_dao.dart';

class AuthException implements Exception {
  const AuthException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AuthException($code): $message';
}

String authErrorMessage(String code) => switch (code) {
      'invalid-email' || 'invalid-phone' => 'Утасны дугаар буруу байна',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Утасны дугаар эсвэл нууц үг буруу',
      'email-already-in-use' => 'Утасны дугаар бүртгэлтэй байна',
      'weak-password' => 'Нууц үг хамгийн багадаа 6 тэмдэгт байна',
      'too-many-requests' => 'Хэт олон оролдлого. Түр хүлээнэ үү',
      'network-request-failed' ||
      'unavailable' =>
        'Интернэт холболтоо шалгана уу',
      'permission-denied' => 'Хандах эрхгүй байна',
      'user-disabled' => 'Хэрэглэгчийн бүртгэл идэвхгүй байна',
      _ => 'Алдаа гарлаа ($code)',
    };

class AuthRepository {
  AuthRepository(
    this._userDao, {
    auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final UserDao _userDao;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  // CURRENT AUTHENTICATED UID
  String? get currentUid => _auth.currentUser?.uid;

  // AUTHENTICATION STREAM
  Stream<String?> userChanges() {
    return _auth.authStateChanges().map((user) => user?.uid).distinct();
  }

  // PHONE TO INTERNAL EMAIL
  String _phoneToEmail(String phone) {
    final normalized = phone.trim();

    if (!RegExp(r'^[6-9][0-9]{7}$').hasMatch(normalized)) {
      throw const AuthException(
        'invalid-phone',
        'Утасны дугаар буруу байна',
      );
    }

    return '$normalized@cargo.example';
  }

  // REGISTER
  Future<User> register({
    required String username,
    required String phone,
    required String password,
  }) =>
      _guard(() async {
        final normalizedPhone = phone.trim();
        final normalizedName = username.trim();

        if (normalizedName.isEmpty) {
          throw const AuthException(
            'invalid-name',
            'Нэрээ оруулна уу',
          );
        }

        if (password.length < 6) {
          throw const AuthException(
            'weak-password',
            'Нууц үг хамгийн багадаа 6 тэмдэгт байна',
          );
        }

        final credential = await _auth.createUserWithEmailAndPassword(
          email: _phoneToEmail(normalizedPhone),
          password: password,
        );

        final user = User(
          id: credential.user!.uid,
          username: normalizedName,
          phone: normalizedPhone,
          role: UserRole.customer,
        );

        await _users.doc(user.id).set(user.toJson());

        await _userDao.upsert(user);

        return user;
      });

  // LOGIN
  Future<User> login(String phone, String password) => _guard(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: _phoneToEmail(phone),
          password: password,
        );

        return _getProfile(credential.user!.uid);
      });

  // RESTORE PROFILE
  Future<({User user, bool isOffline})> restoreProfile(
    String uid,
  ) =>
      _guard(() async {
        _requireSession(uid);

        try {
          final user = await _getProfile(uid);

          return (user: user, isOffline: false);
        } on FirebaseException catch (e) {
          if (e.code != 'unavailable') rethrow;

          final cached = await _userDao.getById(uid);

          _requireSession(uid);

          if (cached != null && cached.isCustomer) {
            return (user: cached, isOffline: true);
          }

          rethrow;
        }
      });

  // RETRIEVE PROFILE FROM FIRESTORE
  Future<User> _getProfile(String uid) async {
    _requireSession(uid);

    final doc = await _users.doc(uid).get(
          const GetOptions(source: Source.server),
        );

    final data = doc.data();

    if (data == null || data['id'] != uid) {
      throw const AuthException(
        'profile-not-found',
        'Хэрэглэгчийн мэдээлэл олдсонгүй',
      );
    }

    final user = User.fromJson(data);

    _requireSession(uid);

    await _userDao.upsert(user);

    return user;
  }

  // CHECK CURRENT SESSION
  void _requireSession(String uid) {
    if (currentUid != uid) {
      throw const AuthException(
        'session-changed',
        'Нэвтрэлтийн төлөв өөрчлөгдсөн байна',
      );
    }
  }

  // LOGOUT
  Future<void> logout() => _guard(() => _auth.signOut());

  // EXCEPTION HANDLING
  Future<T> _guard<T>(
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw AuthException(
        e.code,
        authErrorMessage(e.code),
      );
    }
  }
}
