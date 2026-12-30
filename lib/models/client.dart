class Client {
  final String id;
  final String companyName;
  final String contactName;
  final String streetAddress;
  final String city;
  final String state;
  final String zipCode;
  final String phone;
  final String email;

  const Client({
    required this.id,
    required this.companyName,
    this.contactName = '',
    this.streetAddress = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.phone = '',
    this.email = '',
  });

  String get cityStateZip {
    final parts = <String>[];
    if (city.trim().isNotEmpty) parts.add(city.trim());
    final stZip = [state.trim(), zipCode.trim()]
        .where((s) => s.isNotEmpty)
        .join(' ');
    if (stZip.isNotEmpty) parts.add(stZip);
    return parts.join(', ');
  }

  Client copyWith({
    String? id,
    String? companyName,
    String? contactName,
    String? streetAddress,
    String? city,
    String? state,
    String? zipCode,
    String? phone,
    String? email,
  }) {
    return Client(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      contactName: contactName ?? this.contactName,
      streetAddress: streetAddress ?? this.streetAddress,
      city: city ?? this.city,
      state: state ?? this.state,
      zipCode: zipCode ?? this.zipCode,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'companyName': companyName,
        'contactName': contactName,
        'streetAddress': streetAddress,
        'city': city,
        'state': state,
        'zipCode': zipCode,
        'phone': phone,
        'email': email,
      };

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id: json['id'] as String,
        companyName: json['companyName'] as String? ?? '',
        contactName: json['contactName'] as String? ?? '',
        streetAddress: json['streetAddress'] as String? ?? '',
        city: json['city'] as String? ?? '',
        state: json['state'] as String? ?? '',
        zipCode: json['zipCode'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
}
