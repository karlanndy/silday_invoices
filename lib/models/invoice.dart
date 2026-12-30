import 'client.dart';

enum InvoiceStatus { pending, paid }

class InvoiceLineItem {
  final String id;
  final String description;
  final DateTime? serviceDate;
  final double? quantity;
  final double? unitPrice;
  final bool isNote;

  const InvoiceLineItem({
    required this.id,
    required this.description,
    this.serviceDate,
    this.quantity,
    this.unitPrice,
    this.isNote = false,
  });

  double get lineTotal {
    if (isNote) return 0.0;
    final price = unitPrice ?? 0.0;
    if (quantity != null && quantity! > 0) {
      return quantity! * price;
    }
    return price;
  }

  InvoiceLineItem copyWith({
    String? id,
    String? description,
    DateTime? serviceDate,
    bool clearServiceDate = false,
    double? quantity,
    bool clearQuantity = false,
    double? unitPrice,
    bool clearUnitPrice = false,
    bool? isNote,
  }) {
    return InvoiceLineItem(
      id: id ?? this.id,
      description: description ?? this.description,
      serviceDate: clearServiceDate ? null : (serviceDate ?? this.serviceDate),
      quantity: clearQuantity ? null : (quantity ?? this.quantity),
      unitPrice: clearUnitPrice ? null : (unitPrice ?? this.unitPrice),
      isNote: isNote ?? this.isNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'serviceDate': serviceDate?.toIso8601String(),
        'quantity': quantity,
        'unitPrice': unitPrice,
        'isNote': isNote,
      };

  factory InvoiceLineItem.fromJson(Map<String, dynamic> json) =>
      InvoiceLineItem(
        id: json['id'] as String,
        description: json['description'] as String? ?? '',
        serviceDate: json['serviceDate'] != null
            ? DateTime.parse(json['serviceDate'] as String)
            : null,
        quantity: (json['quantity'] as num?)?.toDouble(),
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
        isNote: json['isNote'] as bool? ?? false,
      );
}

class Invoice {
  final String id;
  final String invoiceNumber;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final Client client;
  final List<InvoiceLineItem> items;
  final double salesTax;
  final double otherCharge;
  final String terms;
  final InvoiceStatus status;
  final DateTime createdAt;
  final bool isTemplate;
  final String? templateName;

  const Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    this.dueDate,
    required this.client,
    required this.items,
    this.salesTax = 0.0,
    this.otherCharge = 0.0,
    required this.terms,
    this.status = InvoiceStatus.pending,
    required this.createdAt,
    this.isTemplate = false,
    this.templateName,
  });

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get total => subtotal + salesTax + otherCharge;

  Invoice copyWith({
    String? id,
    String? invoiceNumber,
    DateTime? invoiceDate,
    DateTime? dueDate,
    bool clearDueDate = false,
    Client? client,
    List<InvoiceLineItem>? items,
    double? salesTax,
    double? otherCharge,
    String? terms,
    InvoiceStatus? status,
    DateTime? createdAt,
    bool? isTemplate,
    String? templateName,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      client: client ?? this.client,
      items: items ?? this.items,
      salesTax: salesTax ?? this.salesTax,
      otherCharge: otherCharge ?? this.otherCharge,
      terms: terms ?? this.terms,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      isTemplate: isTemplate ?? this.isTemplate,
      templateName: templateName ?? this.templateName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceNumber': invoiceNumber,
        'invoiceDate': invoiceDate.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'client': client.toJson(),
        'items': items.map((e) => e.toJson()).toList(),
        'salesTax': salesTax,
        'otherCharge': otherCharge,
        'terms': terms,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'isTemplate': isTemplate,
        'templateName': templateName,
      };

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: json['id'] as String,
        invoiceNumber: json['invoiceNumber'] as String? ?? '070',
        invoiceDate: DateTime.parse(json['invoiceDate'] as String),
        dueDate: json['dueDate'] != null
            ? DateTime.parse(json['dueDate'] as String)
            : null,
        client: Client.fromJson(json['client'] as Map<String, dynamic>),
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => InvoiceLineItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        salesTax: (json['salesTax'] as num?)?.toDouble() ?? 0.0,
        otherCharge: (json['otherCharge'] as num?)?.toDouble() ?? 0.0,
        terms: json['terms'] as String? ?? '',
        status: json['status'] == 'paid'
            ? InvoiceStatus.paid
            : InvoiceStatus.pending,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        isTemplate: json['isTemplate'] as bool? ?? false,
        templateName: json['templateName'] as String?,
      );
}
