import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cargo/app.dart';
import 'package:cargo/data/auth_repository.dart';
import 'package:cargo/data/cargo_repository.dart';
import 'package:cargo/data/firebase/cargo_cloud_repository.dart';
import 'package:cargo/data/local/app_database.dart';
import 'package:cargo/data/local/user_dao.dart';
import 'package:cargo/data/local/cargo_dao.dart';
import 'package:cargo/data/local/cargo_history_dao.dart';
import 'package:cargo/models/cargo_history.dart';
import 'package:cargo/screens/home_screen.dart';
import 'package:cargo/screens/admin_home_screen.dart';
import 'package:cargo/screens/cargo_form_screen.dart';
import 'package:cargo/screens/cargo_detail_screen.dart';

import 'package:cargo/core/pricing.dart';
import 'package:cargo/core/permissions.dart';
import 'package:cargo/core/cargo_form_validators.dart';

import 'package:cargo/models/user.dart';
import 'package:cargo/models/cargo.dart';
import 'package:cargo/models/cargo_status.dart';

import 'package:cargo/screens/weight_dialog.dart';

void main() {
  final pricing = Pricing(8);

  const customer = User(
    id: 'customer1',
    username: 'Customer',
    phone: '99000001',
    role: UserRole.customer,
  );

  const otherCustomer = User(
    id: 'customer2',
    username: 'Other',
    phone: '99000002',
    role: UserRole.customer,
  );

  const admin = User(
    id: 'admin1',
    username: 'Admin',
    phone: '99000003',
    role: UserRole.admin,
  );

  Cargo makeCargo({
    CargoStatus status = CargoStatus.registered,
    double? weight,
  }) {
    return Cargo(
      trckCode: 'ABC123456',
      customerID: customer.id,
      description: 'Test cargo',
      createdAt: DateTime.utc(2026, 12, 27),
      status: status,
      weight: weight,
    );
  }

  // ==================== PRICING ====================

  test('1. Үнэ болон тариф зөв бодогдох', () {
    expect(pricing.tariff, 3300);
    expect(pricing.calculate(2.5), 8250);

    expect(Pricing(0).calculate(1.234), 3085);
  });

  test('2. Хамгийн бага үнэ 3000 төгрөг', () {
    expect(pricing.calculate(0.5), 3000);
  });

  // ==================== STATUS ====================

  test('3. Төлөв зөвхөн нэг алхам урагшлах', () {
    final cargo = makeCargo();

    expect(
      CargoStatusRules.canTransition(cargo, CargoStatus.arrivedStorage),
      isTrue,
    );

    expect(
      CargoStatusRules.canTransition(cargo, CargoStatus.inTransit),
      isFalse,
    );
  });

  test('4. Жингүй ачааг тээвэрлэх боломжгүй', () {
    final cargo = makeCargo(status: CargoStatus.arrivedStorage);

    expect(
      CargoStatusRules.canTransition(cargo, CargoStatus.inTransit),
      isFalse,
    );

    final weighedCargo = makeCargo(
      status: CargoStatus.arrivedStorage,
      weight: 2.5,
    );

    expect(
      CargoStatusRules.canTransition(weighedCargo, CargoStatus.inTransit),
      isTrue,
    );
  });

  // ==================== VALIDATORS ====================

  test('5. Утас болон нууц үгийн validator', () {
    expect(CargoFormValidators.phone('99112233'), isNull);

    expect(CargoFormValidators.phone('12345678'), isNotNull);

    expect(CargoFormValidators.password('123456'), isNull);

    expect(CargoFormValidators.password('123'), isNotNull);
  });

  test('6. Трак код болон жингийн validator', () {
    expect(CargoFormValidators.tracking('ABC123456'), isNull);

    expect(CargoFormValidators.tracking('ABC-123'), isNotNull);

    expect(CargoFormValidators.weight('2.5'), isNull);

    expect(CargoFormValidators.weight('1001'), isNotNull);
  });

  // ==================== PERMISSIONS ====================

  test('7. Хэрэглэгч зөвхөн өөрийн ачааг харна', () {
    final cargo = makeCargo();

    expect(Permissions.canView(customer, cargo), isTrue);

    expect(Permissions.canView(otherCustomer, cargo), isFalse);

    expect(Permissions.canView(admin, cargo), isTrue);
  });

  test('8. Зөвхөн админ жин бүртгэнэ', () {
    final cargo = makeCargo(status: CargoStatus.arrivedStorage);

    expect(Permissions.canSetWeight(admin, cargo), isTrue);

    expect(Permissions.canSetWeight(customer, cargo), isFalse);

    expect(Permissions.canSetWeight(admin, makeCargo()), isFalse);
  });

  // ==================== WIDGET TEST ====================

  testWidgets('9. Жин оруулахад үнэ автоматаар бодогдоно', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WeightDialog(pricing: pricing)),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '2.5');

    await tester.pump();

    expect(find.text('8 250 ₮'), findsOneWidget);
  });

  // ==================== REGRESSION TESTS ====================

  group('Firebase + SQLite synchronization', () {
    late Database db;
    late FakeFirebaseFirestore firestore;
    late UserDao users;
    late CargoDao cargos;
    late CargoHistoryDao history;
    late CargoCloudRepository cloud;
    late CargoRepository repository;

    setUp(() async {
      sqfliteFfiInit();
      db = await openAppDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      firestore = FakeFirebaseFirestore();
      users = UserDao(db);
      cargos = CargoDao(db);
      history = CargoHistoryDao(db);
      cloud = CargoCloudRepository(firestore, pricing);
      repository = CargoRepository(cargos, cloud, history, users);
      for (final user in [customer, otherCustomer, admin]) {
        await firestore.collection('users').doc(user.id).set(user.toJson());
        await users.upsert(user);
      }
    });

    tearDown(() async => db.close());

    test(
      'Empty customer snapshot loads online and permits offline cache',
      () async {
        final result = await repository.load(customer);
        expect(result.cargos, isEmpty);
        expect(result.isOffline, isFalse);
        final offline = await repository.load(customer, offlineOnly: true);
        expect(offline.cargos, isEmpty);
        expect(offline.isOffline, isTrue);
      },
    );

    test('Customers see only own cargo and results are newest first', () async {
      final old = makeCargo();
      final recent = Cargo(
        trckCode: 'ABC123457',
        customerID: customer.id,
        createdAt: old.createdAt.add(const Duration(days: 1)),
      );
      final other = Cargo(
        trckCode: 'OTHER0001',
        customerID: otherCustomer.id,
        createdAt: recent.createdAt.add(const Duration(days: 1)),
      );
      await cloud.create(old);
      await cloud.create(recent);
      await cloud.create(other);

      final result = await repository.load(customer);
      expect(result.cargos.map((c) => c.trckCode), [
        recent.trckCode,
        old.trckCode,
      ]);
      final saved = await cargos.getByCustomerID(customer.id);
      expect(saved.map((c) => c.trckCode), [recent.trckCode, old.trckCode]);
      final adminResult = await repository.load(admin);
      expect(adminResult.cargos.length, 3);
      expect(adminResult.owners[otherCustomer.id]?.phone, otherCustomer.phone);
    });

    test(
      'Full lifecycle: register, edit, weigh, advance and cache history',
      () async {
        await repository.create(customer, 'cargo0001', 'Package');
        var item = (await repository.load(customer)).cargos.single;
        expect(item.trckCode, 'CARGO0001');
        expect(item.status, CargoStatus.registered);
        await repository.updateDescription(customer, item, 'Updated');
        item = (await repository.load(admin)).cargos.single;
        expect(item.description, 'Updated');

        await expectLater(
          repository.setWeight(admin, item, 2.5),
          throwsStateError,
        );
        await repository.advanceStatus(admin, item);
        item = (await repository.load(admin)).cargos.single;
        expect(item.status, CargoStatus.arrivedStorage);
        await expectLater(
          repository.advanceStatus(admin, item),
          throwsStateError,
        );
        await expectLater(
          repository.updateDescription(customer, item, 'No'),
          throwsStateError,
        );

        await repository.setWeight(admin, item, 2.5);
        item = (await repository.load(admin)).cargos.single;
        expect(item.price, 8250);
        for (final status in [
          CargoStatus.inTransit,
          CargoStatus.arrivedUB,
          CargoStatus.delivered,
        ]) {
          await repository.advanceStatus(admin, item);
          item = (await repository.load(admin)).cargos.single;
          expect(item.status, status);
        }
        await expectLater(
          repository.advanceStatus(admin, item),
          throwsStateError,
        );

        final customerResult = await repository.load(customer);
        final delivered = customerResult.cargos.single;
        expect(delivered.status, CargoStatus.delivered);
        final entries = await repository.getHistory(customer, delivered);
        expect(
          entries.map((h) => h.status).toSet(),
          CargoStatus.values.toSet(),
        );
        expect(entries.length, 5);
        final cached = await repository.load(customer, offlineOnly: true);
        expect(cached.cargos.single.price, 8250);
      },
    );

    test(
      'Only registered cargo can be deleted; initial history is deleted',
      () async {
        await repository.create(customer, 'delete001', 'Test cargo');
        final item = (await repository.load(customer)).cargos.single;
        await expectLater(
          repository.delete(otherCustomer, item),
          throwsStateError,
        );
        await repository.delete(customer, item);
        expect((await repository.load(customer)).cargos, isEmpty);
        expect(await history.getByTrckCode(item.trckCode), isEmpty);
        expect(await cloud.fetchHistory(item.trckCode), isEmpty);
      },
    );

    test('Reused tracking code replaces the stale cached owner', () async {
      final stale = makeCargo();
      await cargos.insert(stale);
      final current = Cargo(
        trckCode: stale.trckCode,
        customerID: otherCustomer.id,
        createdAt: stale.createdAt.add(const Duration(days: 1)),
      );
      await cargos.replaceSnapshot(
        cargos: [current],
        histories: {
          current.trckCode: [
            CargoHistory(
              trckCode: current.trckCode,
              status: current.status,
              changedAt: current.createdAt,
            ),
          ],
        },
        customerID: otherCustomer.id,
      );
      expect(
        (await cargos.getByTrckCode(current.trckCode))?.customerID,
        otherCustomer.id,
      );
      expect(await cargos.getByCustomerID(customer.id), isEmpty);
      expect(
        (await history.getByTrckCode(current.trckCode)).single.changedAt,
        current.createdAt,
      );
    });

    test(
      'Recreated login profile replaces stale local phone and cargo safely',
      () async {
        await cargos.insert(makeCargo());
        final replacement = User(
          id: 'new-uid',
          username: 'New customer',
          phone: customer.phone,
        );
        await users.upsert(replacement, replaceStalePhone: true);
        expect(await users.getById(customer.id), isNull);
        expect(await cargos.getByCustomerID(customer.id), isEmpty);
        expect(await history.getByTrckCode(makeCargo().trckCode), isEmpty);
        expect((await users.getById(replacement.id))?.phone, customer.phone);
      },
    );

    test('Admin startup verifies the server when the first snapshot is cached',
        () async {
      final mockCloud = _MockCloudRepository();
      when(() => mockCloud.watch(customerID: null)).thenAnswer(
          (_) => Stream.value((cargos: <Cargo>[], isFromCache: true)));
      when(() => mockCloud.fetchCargos(customerID: null))
          .thenAnswer((_) async => <Cargo>[]);
      final repo = CargoRepository(cargos, mockCloud, history, users);
      final result = await repo.watch(admin).first;
      expect(result.isOffline, isFalse);
      expect(result.cargos, isEmpty);
      verify(() => mockCloud.fetchCargos(customerID: null)).called(1);
    });

    test(
        'Incomplete registration can recover without replacing an existing profile',
        () async {
      final auth = MockFirebaseAuth(
          mockUser: MockUser(uid: 'orphan', email: '99001002@cargo.example'));
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));
      final repo =
          AuthRepository(users, firebaseAuth: auth, firestore: firestore);
      final recovered = await repo.register(
          username: 'Recovered', phone: '99001002', password: 'test1234');
      expect(recovered.id, 'orphan');
      expect(recovered.role, UserRole.customer);
      await repo.logout();
      await expectLater(
          repo.register(
              username: 'Different', phone: '99001002', password: 'test1234'),
          throwsA(isA<AuthException>()
              .having((e) => e.code, 'code', 'email-already-in-use')));
      expect(
          (await firestore.collection('users').doc('orphan').get())
              .data()?['username'],
          'Recovered');
      expect(repo.currentUid, isNull);
    });

    test('Recovery rejects an incorrect original password', () async {
      final auth = MockFirebaseAuth(
          mockUser: MockUser(uid: 'orphan', email: '99001002@cargo.example'));
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      final repo =
          AuthRepository(users, firebaseAuth: auth, firestore: firestore);
      await expectLater(
          repo.register(
              username: 'Wrong', phone: '99001002', password: 'wrong1234'),
          throwsA(isA<AuthException>()
              .having((e) => e.code, 'code', 'email-already-in-use')));
      expect((await firestore.collection('users').doc('orphan').get()).exists,
          isFalse);
    });

    test(
      'Firebase login and registration persist a verified profile',
      () async {
        final auth = MockFirebaseAuth();
        final authRepo = AuthRepository(
          users,
          firebaseAuth: auth,
          firestore: firestore,
        );
        final registered = await authRepo.register(
          username: 'New user',
          phone: '99001001',
          password: 'test1234',
        );
        expect(registered.role, UserRole.customer);
        expect((await users.getById(registered.id))?.username, 'New user');
        await authRepo.logout();
        final logged = await authRepo.login('99001001', 'test1234');
        expect(logged.id, registered.id);
      },
    );
  });

  group('Router regressions', () {
    testWidgets('Customer root, add, detail, edit and blocked admin route', (
      tester,
    ) async {
      final authRepo = _MockAuthRepository();
      final cargoRepo = _MockCargoRepository();
      final item = makeCargo();
      when(authRepo.userChanges).thenAnswer((_) => Stream.value(customer.id));
      when(() => authRepo.currentUid).thenReturn(customer.id);
      when(() => authRepo.restoreProfile(customer.id))
          .thenAnswer((_) async => (user: customer, isOffline: false));
      when(() => cargoRepo.watch(customer)).thenAnswer(
        (_) => Stream.value(
          CargoLoadResult(
            cargos: [item],
            isOffline: false,
            owners: {customer.id: customer},
          ),
        ),
      );
      when(() => cargoRepo.getHistory(customer, item)).thenAnswer(
        (_) async => [
          CargoHistory(
            trckCode: item.trckCode,
            status: item.status,
            changedAt: item.createdAt,
          ),
        ],
      );

      await tester.pumpWidget(
        CargoApp(
          authRepository: authRepo,
          cargoRepository: cargoRepo,
          pricing: pricing,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      router.go('/');
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.tap(find.text('Ачаа нэмэх'));
      await tester.pumpAndSettle();
      expect(find.byType(CargoFormScreen), findsOneWidget);
      router.go('/customer/cargo/${item.trckCode}');
      await tester.pumpAndSettle();
      expect(find.byType(CargoDetailScreen), findsOneWidget);
      router.go('/customer/cargo/${item.trckCode}/edit');
      await tester.pumpAndSettle();
      expect(find.byType(CargoFormScreen), findsOneWidget);
      router.go('/admin');
      await tester.pumpAndSettle();
      expect(find.byType(AdminHomeScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Admin cannot open customer creation route', (tester) async {
      final authRepo = _MockAuthRepository();
      final cargoRepo = _MockCargoRepository();
      when(authRepo.userChanges).thenAnswer((_) => Stream.value(admin.id));
      when(() => authRepo.currentUid).thenReturn(admin.id);
      when(() => authRepo.restoreProfile(admin.id))
          .thenAnswer((_) async => (user: admin, isOffline: false));
      when(() => cargoRepo.watch(admin)).thenAnswer(
        (_) =>
            Stream.value(const CargoLoadResult(cargos: [], isOffline: false)),
      );
      await tester.pumpWidget(
        CargoApp(
          authRepository: authRepo,
          cargoRepository: cargoRepo,
          pricing: pricing,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AdminHomeScreen), findsOneWidget);
      final router = GoRouter.of(tester.element(find.byType(AdminHomeScreen)));
      router.go('/customer/new');
      await tester.pumpAndSettle();
      expect(find.byType(CargoFormScreen), findsNothing);
      expect(find.byType(AdminHomeScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockCargoRepository extends Mock implements CargoRepository {}

class _MockCloudRepository extends Mock implements CargoCloudRepository {}
