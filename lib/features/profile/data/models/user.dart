class User {
  final String id;
  final String name;
  final String email;
  final String displayName;
  final String role;
  final String? photoUrl;  // Adding optional photo URL field
  final bool isVerified;   // Adding email verification status

  User({
    required this.id, 
    required this.name, 
    required this.email, 
    required this.displayName, 
    required this.role,
    this.photoUrl,  // Optional parameter for profile photo
    this.isVerified = false,  // Default to false for new users
  });  factory User.fromJson(Map<String, dynamic> json) {
    print('User.fromJson - Raw JSON: $json');
    final id = json['id']?.toString() ?? json['_id']?.toString() ?? '';
    print('User.fromJson - Extracted ID: $id');
    return User(
      id: id,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'buyer',
      photoUrl: json['photoUrl']?.toString(),
      isVerified: json['isVerified'] == true || json['emailVerified'] == true,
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
      'isVerified': isVerified,  // Added isVerified field
    };
  }
  
  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
}