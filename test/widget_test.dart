import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
      CargoStatusRules.canTransition(
        cargo,
        CargoStatus.arrivedStorage,
      ),
      isTrue,
    );

    expect(
      CargoStatusRules.canTransition(
        cargo,
        CargoStatus.inTransit,
      ),
      isFalse,
    );
  });

  test('4. Жингүй ачааг тээвэрлэх боломжгүй', () {
    final cargo = makeCargo(
      status: CargoStatus.arrivedStorage,
    );

    expect(
      CargoStatusRules.canTransition(
        cargo,
        CargoStatus.inTransit,
      ),
      isFalse,
    );

    final weighedCargo = makeCargo(
      status: CargoStatus.arrivedStorage,
      weight: 2.5,
    );

    expect(
      CargoStatusRules.canTransition(
        weighedCargo,
        CargoStatus.inTransit,
      ),
      isTrue,
    );
  });

  // ==================== VALIDATORS ====================

  test('5. Утас болон нууц үгийн validator', () {
    expect(
      CargoFormValidators.phone('99112233'),
      isNull,
    );

    expect(
      CargoFormValidators.phone('12345678'),
      isNotNull,
    );

    expect(
      CargoFormValidators.password('123456'),
      isNull,
    );

    expect(
      CargoFormValidators.password('123'),
      isNotNull,
    );
  });

  test('6. Трак код болон жингийн validator', () {
    expect(
      CargoFormValidators.tracking('ABC123456'),
      isNull,
    );

    expect(
      CargoFormValidators.tracking('ABC-123'),
      isNotNull,
    );

    expect(
      CargoFormValidators.weight('2.5'),
      isNull,
    );

    expect(
      CargoFormValidators.weight('1001'),
      isNotNull,
    );
  });

  // ==================== PERMISSIONS ====================

  test('7. Хэрэглэгч зөвхөн өөрийн ачааг харна', () {
    final cargo = makeCargo();

    expect(
      Permissions.canView(customer, cargo),
      isTrue,
    );

    expect(
      Permissions.canView(otherCustomer, cargo),
      isFalse,
    );

    expect(
      Permissions.canView(admin, cargo),
      isTrue,
    );
  });

  test('8. Зөвхөн админ жин бүртгэнэ', () {
    final cargo = makeCargo(
      status: CargoStatus.arrivedStorage,
    );

    expect(
      Permissions.canSetWeight(admin, cargo),
      isTrue,
    );

    expect(
      Permissions.canSetWeight(customer, cargo),
      isFalse,
    );

    expect(
      Permissions.canSetWeight(admin, makeCargo()),
      isFalse,
    );
  });

  // ==================== WIDGET TEST ====================

  testWidgets(
    '9. Жин оруулахад үнэ автоматаар бодогдоно',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeightDialog(
              pricing: pricing,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField),
        '2.5',
      );

      await tester.pump();

      expect(
        find.text('8 250 ₮'),
        findsOneWidget,
      );
    },
  );
}