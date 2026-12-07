enum AccountRole {
  farmer('farmer'),
  provider('service_provider');

  const AccountRole(this.value);
  final String value;

  static AccountRole fromApi(String value) {
    return values.firstWhere((role) => role.value == value);
  }
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.role,
    required this.area,
    required this.language,
    required this.visibility,
    required this.categories,
    required this.mustChangePassword,
  });

  final int id;
  final String name;
  final String phone;
  final String? email;
  final AccountRole role;
  final String area;
  final String language;
  final String visibility;
  final List<String> categories;
  final bool mustChangePassword;

  factory Account.fromJson(Map<String, Object?> json) => Account(
    id: json['id'] as int,
    name: json['name'] as String,
    phone: json['phone'] as String,
    email: json['email'] as String?,
    role: AccountRole.fromApi(json['role'] as String),
    area: json['district_or_service_area'] as String,
    language: json['preferred_language'] as String,
    visibility: json['contact_visibility'] as String,
    categories: List<String>.unmodifiable(json['service_categories'] as List),
    mustChangePassword: json['must_change_password'] as bool,
  );
}

class AccountInput {
  const AccountInput({
    required this.name,
    required this.phone,
    required this.email,
    required this.area,
    required this.role,
    required this.language,
    required this.categories,
  });

  final String name;
  final String phone;
  final String email;
  final String area;
  final AccountRole role;
  final String language;
  final List<String> categories;

  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'phone': phone.trim(),
    'email': email.trim().isEmpty ? null : email.trim(),
    'district_or_service_area': area.trim(),
    'preferred_language': language,
    if (role == AccountRole.provider) 'service_categories': categories,
  };
}
