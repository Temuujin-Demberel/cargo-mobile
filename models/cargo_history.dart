import 'cargo.dart';
import './cargo_status.dart';

class CargoHistory {
  final String trckCode;
  final CargoStatus status;
  final DateTime changedAt;

  const CargoHistory({
    required this.trckCode,
    required this.status,
    required this.changedAt,
  });

  factory CargoHistory.fromJson(Map<String, dynamic> json) {
    return CargoHistory(
      trckCode: json['trckCode'] as String,
      status: CargoStatus.values.byName(json['status'] as String),
      changedAt: DateTime.parse(json['changedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trckCode': trckCode,
      'status': status.name,
      'changedAt': changedAt.toUtc().toIso8601String(),
    };
  }
}