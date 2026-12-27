import '../models/user.dart';
import '../models/cargo.dart';
import '../models/cargo_status.dart';

class Permissions {
  static bool isOwner(User user, Cargo cargo) {
    return user.isCustomer &&
        user.id == cargo.customerID;
  }

  static bool canView(User user, Cargo cargo) {
    return user.isAdmin || isOwner(user, cargo);
  }

  static bool canCreate(User user, Cargo cargo) {
    return isOwner(user, cargo) &&
        cargo.status == CargoStatus.registered;
  }

  static bool canEdit(User user, Cargo cargo) {
    return isOwner(user, cargo) &&
        CargoStatusRules.canEdit(cargo);
  }

  static bool canDelete(User user, Cargo cargo) {
    return isOwner(user, cargo) &&
        CargoStatusRules.canDelete(cargo);
  }

  static bool canSetWeight(User user, Cargo cargo) {
    return user.isAdmin &&
        CargoStatusRules.canSetWeight(cargo);
  }

  static bool canAdvanceStatus(User user, Cargo cargo) {
    if (!user.isAdmin) return false;

    final next = CargoStatusRules.next(cargo.status);

    return next != null &&
        CargoStatusRules.canTransition(cargo, next);
  }
}