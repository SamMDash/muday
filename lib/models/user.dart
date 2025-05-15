class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;
  final String? photoUrl;  // Adding optional photo URL field

  User({
    required this.id, 
    required this.name, 
    required this.email, 
    required this.displayName, 
    required this.role,
    this.photoUrl,  // Optional parameter for profile photo
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      displayName: json['displayName'] ?? json['name'],
      role: json['role'] ?? 'buyer',
      photoUrl: json['photoUrl'],  // Added photoUrl field
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'displayName': displayName,
      'role': role,
      'photoUrl': photoUrl,  // Added photoUrl field
    };
  }
  
  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}