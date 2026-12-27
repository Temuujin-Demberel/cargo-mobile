import '../models/cargo_status.dart';

class Pricing {
  Pricing(this.studentDigit) {
    if (studentDigit < 0 || studentDigit > 9) {
      throw ArgumentError('Invalid student digit');
    }
  }

  final int studentDigit;

  static const int minimumPrice = 3000;

  int get tariff => 2500 + 100 * studentDigit;

  int calculate(double weight) {
    if (!CargoStatusRules.isValidWeight(weight)) {
      throw ArgumentError('Жин буруу байна');
    }

    final price = (weight * tariff).round();

    return price < minimumPrice ? minimumPrice : price;
  }
}
