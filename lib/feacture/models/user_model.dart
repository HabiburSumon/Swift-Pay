class User {
  final String id;

  final String fullName;

  final String email;

  final String phoneNumber;

  final String? profilePicture;

  final DateTime createdAt;

  final bool isVerified;

  final String accountNumber;

  final String? address;

  final String? dateOfBirth;

  final bool biometricEnabled;

  final String? pin;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.profilePicture,
    required this.createdAt,
    this.isVerified = false,
    required this.accountNumber,
    this.address,
    this.dateOfBirth,
    this.biometricEnabled = false,
    this.pin,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      fullName: json['fullName'],
      email: json['email'],
      phoneNumber: json['phoneNumber'],
      profilePicture: json['profilePicture'],
      createdAt: DateTime.parse(json['createdAt']),
      isVerified: (json['isVerified'] is int) ? json['isVerified'] == 1 : (json['isVerified'] ?? false),
      accountNumber: json['accountNumber'],
      address: json['address'],
      dateOfBirth: json['dateOfBirth'],
      biometricEnabled: (json['biometricEnabled'] is int) ? json['biometricEnabled'] == 1 : (json['biometricEnabled'] ?? false),
      pin: json['pin'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'profilePicture': profilePicture,
      'createdAt': createdAt.toIso8601String(),
      'isVerified': isVerified ? 1 : 0,
      'accountNumber': accountNumber,
      'address': address,
      'dateOfBirth': dateOfBirth,
      'biometricEnabled': biometricEnabled ? 1 : 0,
      'pin': pin,
    };
  }

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? profilePicture,
    DateTime? createdAt,
    bool? isVerified,
    String? accountNumber,
    String? address,
    String? dateOfBirth,
    bool? biometricEnabled,
    String? pin,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
      createdAt: createdAt ?? this.createdAt,
      isVerified: isVerified ?? this.isVerified,
      accountNumber: accountNumber ?? this.accountNumber,
      address: address ?? this.address,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pin: pin ?? this.pin,
    );
  }
}