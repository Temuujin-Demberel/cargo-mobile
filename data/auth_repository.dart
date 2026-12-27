import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_core/firebase_core.dart';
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
  'invalid-email' => 'Утасны дугаар буруу байна',

  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' =>
    'Утасны дугаар эсвэл нууц үг буруу',

  'email-already-in-use' =>
    'Утасны дугаар бүртгэлтэй байна',

  'weak-password' =>
    'Нууц үг хэт сул байна (6-аас дээш тэмдэгт)',

  'too-many-requests' =>
    'Хэт олон оролдлого. Түр хүлээнэ үү',

  'network-request-failed' ||
  'unavailable' =>
    'Интернэт холболтоо шалгана уу',

  'permission-denied' =>
    'Хандах эрхгүй байна',

  'user-disabled' =>
    'Хэрэглэгчийн бүртгэл идэвхгүй байна',

  _ => 'Алдаа гарлаа ($code)',
};

class AuthRepository {
  AuthRepository(
    this._userDao, {
    auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  }) : _auth = firebaseAuth ?? auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final UserDao _userDao;

  bool _isOffline = false;

  bool get isOffline => _isOffline;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  String _phoneToEmail(String phone) =>
      '${phone.trim()}@cargo.example';

  // REGISTER
  Future<User> register({
    required String username,
    required String phone,
    required String password,
  }) => _guard(() async {
    final normalizedPhone = phone.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: _phoneToEmail(normalizedPhone),
      password: password,
    );

    final user = User(
      id: credential.user!.uid,
      username: username.trim(),
      phone: normalizedPhone,
      role: UserRole.customer,
    );

    await _users.doc(user.id).set(user.toJson());
    await _userDao.upsert(user);

    _isOffline = false;

    return user;
  });

 
  Future<User> login(String phone, String password) =>
      _guard(() async {
        final credential =
            await _auth.signInWithEmailAndPassword(
          email: _phoneToEmail(phone),
          password: password,
        );

        return _getProfile(credential.user!.uid);
      });

  Future<User?> restore() => _guard(() async {
    final firebaseUser = await _auth.authStateChanges().first;

    if (firebaseUser == null) {
      _isOffline = false;
      return null;
    }

    try {
      return await _getProfile(firebaseUser.uid);
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable') rethrow;

      final cached = await _userDao.getById(firebaseUser.uid);

      if (cached != null &&
          cached.role == UserRole.customer) {
        _isOffline = true;
        return cached;
      }

      rethrow;
    }
  });


  Future<User> _getProfile(String uid) async {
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

    await _userDao.upsert(user);

    _isOffline = false;

    return user;
  }

  Future<void> logout() => _guard(() async {
    await _auth.signOut();
    _isOffline = false;
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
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