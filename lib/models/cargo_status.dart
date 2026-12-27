import 'cargo.dart';

enum CargoStatus {
  registered,
  arrivedStorage,
  inTransit,
  arrivedUB,
  delivered,
}

class CargoStatusRules {
  static CargoStatus? next(CargoStatus current) {
    return switch (current) {
      CargoStatus.registered => CargoStatus.arrivedStorage,
      CargoStatus.arrivedStorage => CargoStatus.inTransit,
      CargoStatus.inTransit => CargoStatus.arrivedUB,
      CargoStatus.arrivedUB => CargoStatus.delivered,
      CargoStatus.delivered => null,
    };
  }

  static bool canTransition(
    Cargo cargo,
    CargoStatus target,
  ) {
    if (next(cargo.status) != target) {
      return false;
    }

    if (target == CargoStatus.inTransit) {
      final weight = cargo.weight;

      if (weight == null || !isValidWeight(weight)) {
        return false;
      }
    }

    return true;
  }

  static bool canEdit(Cargo cargo) {
    return cargo.status == CargoStatus.registered;
  }

  static bool canDelete(Cargo cargo) {
    return cargo.status == CargoStatus.registered;
  }

  static bool canSetWeight(Cargo cargo) {
    return cargo.status == CargoStatus.arrivedStorage;
  }

  static bool isValidWeight(double weight) {
    return weight.isFinite && weight > 0 && weight <= 1000;
  }
}
