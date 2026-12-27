import './cargo_status.dart';

class Cargo {
  final String trckCode;
  final String customerID;
  final String description;
  final double? weight;
  final int price;
  final CargoStatus status;
  final DateTime createdAt;

  const Cargo({
    required this.trckCode,
    required this.customerID,
    required this.createdAt,
    this.description = '',
    this.weight,
    this.price = 0,
    this.status = CargoStatus.registered,
  });

  factory Cargo.fromJson(Map<String, dynamic> json) {
    return Cargo(
      trckCode: json['trckCode'] as String,
      customerID: json['customerID'] as String,
      description: json['description'] as String? ?? '',
      weight: (json['weight'] as num?)?.toDouble(),
      price: json['price'] as int? ?? 0,
      status: CargoStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trckCode': trckCode,
      'customerID': customerID,
      'description': description,
      'weight': weight,
      'price': price,
      'status': status.name,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }
}
