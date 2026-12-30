class ServiceItem {
  final String id;
  final String name;
  final double defaultPrice;
  final bool promptUnit;

  const ServiceItem({
    required this.id,
    required this.name,
    required this.defaultPrice,
    this.promptUnit = false,
  });

  ServiceItem copyWith({
    String? id,
    String? name,
    double? defaultPrice,
    bool? promptUnit,
  }) {
    return ServiceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      defaultPrice: defaultPrice ?? this.defaultPrice,
      promptUnit: promptUnit ?? this.promptUnit,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'defaultPrice': defaultPrice,
        'promptUnit': promptUnit,
      };

  factory ServiceItem.fromJson(Map<String, dynamic> json) => ServiceItem(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        defaultPrice: (json['defaultPrice'] as num?)?.toDouble() ?? 0.0,
        promptUnit: json['promptUnit'] as bool? ?? false,
      );
}
