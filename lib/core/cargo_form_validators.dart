import '../models/cargo_status.dart';

/// Form adapters. The repository and Security Rules must also validate writes.
class CargoFormValidators {
  static String? name(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Нэрээ оруулна уу';
    return null;
  }

  static String? phone(String? value) {
    if (!RegExp(r'^[6-9][0-9]{7}$').hasMatch((value ?? '').trim())) {
      return '6–9-өөр эхэлсэн 8 оронтой дугаар оруулна уу';
    }
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').length < 6) {
      return 'Нууц үг 6-аас доошгүй тэмдэгттэй байна';
    }
    return null;
  }

  static String? tracking(String? value) {
    if (!RegExp(r'^[A-Za-z0-9]{8,20}$').hasMatch((value ?? '').trim())) {
      return '8–20 латин үсэг, тоо оруулна уу';
    }
    return null;
  }

  static String? description(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Барааны тайлбар оруулна уу';
    return null;
  }

  static double? parseWeight(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  static String? weight(String? value) {
    final number = parseWeight(value ?? '');
    if (number == null || !CargoStatusRules.isValidWeight(number)) {
      return 'Жин 0-ээс их, 1000 кг хүртэл байна';
    }
    return null;
  }
}
