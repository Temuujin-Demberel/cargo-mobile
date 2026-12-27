enum UserRole {
  customer,
  admin,
}

class User {
  final String id;
  final String username;
  final String phone;
  final String firstName;
  final String lastName;
  final String image;
  final UserRole role;

  const User({
    required this.id,
    required this.username,
    required this.phone,
    this.firstName = '',
    this.lastName = '',
    this.image = '',
    this.role = UserRole.customer,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      username: json['username'] as String,
      phone: json['phone'] as String,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      image: json['image'] as String? ?? '',
      role: UserRole.values.byName(json['role'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'phone': phone,
      'firstName': firstName,
      'lastName': lastName,
      'image': image,
      'role': role.name,
    };
  }

  bool get isAdmin => role == UserRole.admin;
  bool get isCustomer => role == UserRole.customer;
}
