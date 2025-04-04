class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;

  User({
    required this.id, 
    required this.name, 
    required this.email, 
    required this.displayName, 
    required this.role
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      displayName: json['displayName'] ?? json['name'],
      role: json['role'] ?? 'buyer',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'displayName': displayName,
      'role': role,
    };
  }
  
  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}