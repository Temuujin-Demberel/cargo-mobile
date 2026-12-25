class User{
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String image;

  const User({
    required this.id,
    required this.username,
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.image = '',
  });

}
