class BusinessInfo {
  final String companyName;
  final String ownerName;
  final String streetAddress;
  final String city;
  final String state;
  final String zipCode;
  final String phone;
  final String defaultTerms;

  const BusinessInfo({
    required this.companyName,
    required this.ownerName,
    required this.streetAddress,
    required this.city,
    required this.state,
    required this.zipCode,
    required this.phone,
    required this.defaultTerms,
  });

  factory BusinessInfo.defaults() {
    return const BusinessInfo(
      companyName: 'Silday Cleaning Services',
      ownerName: 'Silvia Deyanira Celestino',
      streetAddress: '1210 E Sealy Ave Apt 301',
      city: 'Monahans',
      state: 'TX',
      zipCode: '79756',
      phone: '(432) 251-8751',
      defaultTerms:
          'Thank you for your business. Please send payment within ___ days of receiving this invoice.\nThere will be a ___% per ___ on late invoice.',
    );
  }

  BusinessInfo copyWith({
    String? companyName,
    String? ownerName,
    String? streetAddress,
    String? city,
    String? state,
    String? zipCode,
    String? phone,
    String? defaultTerms,
  }) {
    return BusinessInfo(
      companyName: companyName ?? this.companyName,
      ownerName: ownerName ?? this.ownerName,
      streetAddress: streetAddress ?? this.streetAddress,
      city: city ?? this.city,
      state: state ?? this.state,
      zipCode: zipCode ?? this.zipCode,
      phone: phone ?? this.phone,
      defaultTerms: defaultTerms ?? this.defaultTerms,
    );
  }

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'ownerName': ownerName,
        'streetAddress': streetAddress,
        'city': city,
        'state': state,
        'zipCode': zipCode,
        'phone': phone,
        'defaultTerms': defaultTerms,
      };

  factory BusinessInfo.fromJson(Map<String, dynamic> json) {
    final defaults = BusinessInfo.defaults();
    return BusinessInfo(
      companyName: json['companyName'] as String? ?? defaults.companyName,
      ownerName: json['ownerName'] as String? ?? defaults.ownerName,
      streetAddress: json['streetAddress'] as String? ?? defaults.streetAddress,
      city: json['city'] as String? ?? defaults.city,
      state: json['state'] as String? ?? defaults.state,
      zipCode: json['zipCode'] as String? ?? defaults.zipCode,
      phone: json['phone'] as String? ?? defaults.phone,
      defaultTerms: json['defaultTerms'] as String? ?? defaults.defaultTerms,
    );
  }
}
