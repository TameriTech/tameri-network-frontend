class LoginResponse {
  final String userId;
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final String profileType;

  LoginResponse({
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.profileType,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      userId: json['user_id']?.toString() ?? '',
      accessToken: json['access_token'] ?? '',
      refreshToken: json['refresh_token'] ?? '',
      tokenType: json['token_type'] ?? 'bearer',
      profileType: json['profile_type'] ?? 'visitor',
    );
  }
}

class UserRegister {
  final String firstName;
  final String lastName;
  final String middleName;
  final String email;
  final String password;
  final String profileType; // 'visitor' or 'orphanage'
  final String phoneNumber;
  final String? orphanageName;
  final String registrationNumber;

  UserRegister({
    required this.firstName,
    required this.lastName,
    this.middleName = '',
    required this.email,
    required this.password,
    required this.profileType,
    required this.phoneNumber,
    this.orphanageName,
    this.registrationNumber = '',
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'first_name': firstName,
      'last_name': lastName.isEmpty ? 'NA' : lastName, // Backend requires min 1 char
      'password': password,
      'profile_type': profileType,
    };
    
    if (middleName.isNotEmpty) data['middle_name'] = middleName;
    if (email.isNotEmpty) data['email'] = email;
    if (phoneNumber.isNotEmpty) data['phone_number'] = phoneNumber;
    if (registrationNumber.isNotEmpty) data['registration_number'] = registrationNumber;
    
    if (orphanageName != null && orphanageName!.isNotEmpty) {
      data['orphanage_name'] = orphanageName;
    }
    return data;
  }
}
