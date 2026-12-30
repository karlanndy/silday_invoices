import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/business_info.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/service_item.dart';

class AppStore extends ChangeNotifier {
  static const _keyBusiness = 'silday_business_info';
  static const _keyClients = 'silday_clients';
  static const _keyCatalog = 'silday_catalog';
  static const _keyInvoices = 'silday_invoices';
  static const _keyTemplates = 'silday_templates';
  static const _keyNextNumber = 'silday_next_invoice_number';

  final _uuid = const Uuid();
  late SharedPreferences _prefs;

  BusinessInfo _businessInfo = BusinessInfo.defaults();
  List<Client> _clients = [];
  List<ServiceItem> _catalog = [];
  List<Invoice> _invoices = [];
  List<Invoice> _templates = [];
  int _nextInvoiceNumber = 70;
  bool _initialized = false;

  bool get initialized => _initialized;
  BusinessInfo get businessInfo => _businessInfo;
  List<Client> get clients => List.unmodifiable(_clients);
  List<ServiceItem> get catalog => List.unmodifiable(_catalog);
  List<Invoice> get invoices => List.unmodifiable(_invoices);
  List<Invoice> get templates => List.unmodifiable(_templates);
  int get nextInvoiceNumber => _nextInvoiceNumber;

  String get formattedNextInvoiceNumber =>
      _nextInvoiceNumber.toString().padLeft(3, '0');

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    final businessJson = _prefs.getString(_keyBusiness);
    if (businessJson != null) {
      _businessInfo = BusinessInfo.fromJson(
        jsonDecode(businessJson) as Map<String, dynamic>,
      );
    }

    final clientsJson = _prefs.getString(_keyClients);
    if (clientsJson != null) {
      _clients = (jsonDecode(clientsJson) as List<dynamic>)
          .map((e) => Client.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _clients = _defaultClients();
      await _saveClients();
    }

    final catalogJson = _prefs.getString(_keyCatalog);
    if (catalogJson != null) {
      _catalog = (jsonDecode(catalogJson) as List<dynamic>)
          .map((e) => ServiceItem.fromJson(e as Map<String, dynamic>))
          .toList();
      // Merge any newly added default catalog items not yet present
      var merged = false;
      for (final def in _defaultCatalog()) {
        if (!_catalog.any((c) => c.id == def.id)) {
          _catalog.add(def);
          merged = true;
        }
      }
      if (merged) await _saveCatalog();
    } else {
      _catalog = _defaultCatalog();
      await _saveCatalog();
    }

    final invoicesJson = _prefs.getString(_keyInvoices);
    if (invoicesJson != null) {
      _invoices = (jsonDecode(invoicesJson) as List<dynamic>)
          .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final templatesJson = _prefs.getString(_keyTemplates);
    if (templatesJson != null) {
      _templates = (jsonDecode(templatesJson) as List<dynamic>)
          .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _templates = _defaultTemplates();
      await _saveTemplates();
    }

    _nextInvoiceNumber = _prefs.getInt(_keyNextNumber) ?? 70;
    _initialized = true;
    notifyListeners();
  }

  List<Client> _defaultClients() => const [
        Client(
          id: 'client_ward_county',
          companyName: 'Ward County Appraisal District',
          streetAddress: 'PO Box 905',
          city: 'Monahans',
          state: 'TX',
          zipCode: '79756',
        ),
        Client(
          id: 'client_mission_village',
          companyName: 'Mission Village of Monahans',
          streetAddress: '1210 E Sealy Ave',
          city: 'Monahans',
          state: 'TX',
          zipCode: '79756',
          phone: '(432) 631-4056',
        ),
        Client(
          id: 'client_iron_horse',
          companyName: 'Iron Horse Tools',
          streetAddress: '161 Anthony Ranch Rd',
          city: 'Monahans',
          state: 'TX',
          zipCode: '79756',
        ),
        Client(
          id: 'client_kermit_blending',
          companyName: 'Kermit Blending Facility',
          streetAddress: '951 Standard Ave',
          city: 'Kermit',
          state: 'TX',
          zipCode: '79745',
        ),
        Client(
          id: 'client_kermit_wh',
          companyName: 'Kermit WH',
          streetAddress: '951 Standard Ave',
          city: 'Kermit',
          state: 'TX',
          zipCode: '79745',
        ),
      ];

  List<ServiceItem> _defaultCatalog() => const [
        ServiceItem(
          id: 'srv_office_clean',
          name: 'Completed Office Cleaning',
          defaultPrice: 275.00,
        ),
        ServiceItem(
          id: 'srv_apt_wipe',
          name: 'Full Wipe Apartment',
          defaultPrice: 250.00,
          promptUnit: true,
        ),
        ServiceItem(
          id: 'srv_office_wipe',
          name: 'Full Wipe Office',
          defaultPrice: 225.00,
        ),
        ServiceItem(
          id: 'srv_dispatch_office',
          name: 'Dispatch Office',
          defaultPrice: 345.00,
        ),
        ServiceItem(
          id: 'srv_ticketing_trailer',
          name: 'Ticketing Trailer',
          defaultPrice: 325.00,
        ),
        ServiceItem(
          id: 'srv_kermit_lab',
          name: 'Kermit Lab',
          defaultPrice: 325.00,
        ),
        ServiceItem(
          id: 'srv_cleaning_service',
          name: 'Cleaning Service',
          defaultPrice: 275.00,
        ),
        ServiceItem(
          id: 'srv_room',
          name: 'Room',
          defaultPrice: 0.00,
          promptUnit: true,
        ),
        ServiceItem(
          id: 'srv_deep_clean_room',
          name: 'Deep Clean Room',
          defaultPrice: 0.00,
          promptUnit: true,
        ),
        ServiceItem(
          id: 'srv_apt_num',
          name: 'Apt #',
          defaultPrice: 0.00,
          promptUnit: true,
        ),
        ServiceItem(
          id: 'srv_office_3x',
          name: 'Cleaning the Office Three Times a Month',
          defaultPrice: 0.00,
        ),
        ServiceItem(
          id: 'srv_barn_house_3x',
          name: 'Cleaning Barn House at Men\'s Three Times a Month',
          defaultPrice: 0.00,
        ),
      ];

  List<Invoice> _defaultTemplates() {
    final now = DateTime.now();
    final ward = _clients.firstWhere(
      (c) => c.id == 'client_ward_county',
      orElse: () => _defaultClients().first,
    );
    final mission = _clients.firstWhere(
      (c) => c.id == 'client_mission_village',
      orElse: () => _defaultClients()[1],
    );
    return [
      Invoice(
        id: 'tpl_ward_monthly',
        invoiceNumber: '070',
        invoiceDate: now,
        client: ward,
        items: const [
          InvoiceLineItem(
            id: 'tpl_item_1',
            description: 'COMPLETED OFFICE CLEANING',
            unitPrice: 275.00,
          ),
          InvoiceLineItem(
            id: 'tpl_item_2',
            description: 'MONTHLY CLEANING',
            isNote: true,
          ),
        ],
        terms: _businessInfo.defaultTerms,
        createdAt: now,
        isTemplate: true,
        templateName: 'Ward County - Monthly Office Cleaning',
      ),
      Invoice(
        id: 'tpl_mission_village',
        invoiceNumber: '070',
        invoiceDate: now,
        client: mission,
        items: const [
          InvoiceLineItem(
            id: 'tpl_item_3',
            description: 'FULL WIPE APARTMENT',
            unitPrice: 250.00,
          ),
          InvoiceLineItem(
            id: 'tpl_item_4',
            description: 'FULL WIPE OFFICE',
            unitPrice: 225.00,
          ),
        ],
        terms: _businessInfo.defaultTerms,
        createdAt: now,
        isTemplate: true,
        templateName: 'Mission Village - Apartment & Office',
      ),
    ];
  }

  Future<void> updateBusinessInfo(BusinessInfo info) async {
    _businessInfo = info;
    await _prefs.setString(_keyBusiness, jsonEncode(info.toJson()));
    notifyListeners();
  }

  Future<void> setNextInvoiceNumber(int number) async {
    _nextInvoiceNumber = number;
    await _prefs.setInt(_keyNextNumber, number);
    notifyListeners();
  }

  // Clients CRUD
  Future<void> saveClient(Client client) async {
    final idx = _clients.indexWhere((c) => c.id == client.id);
    if (idx >= 0) {
      _clients[idx] = client;
    } else {
      _clients.add(client);
    }
    await _saveClients();
    notifyListeners();
  }

  Future<void> deleteClient(String id) async {
    _clients.removeWhere((c) => c.id == id);
    await _saveClients();
    notifyListeners();
  }

  Future<void> _saveClients() async {
    await _prefs.setString(
      _keyClients,
      jsonEncode(_clients.map((e) => e.toJson()).toList()),
    );
  }

  // Catalog CRUD
  Future<void> saveServiceItem(ServiceItem item) async {
    final idx = _catalog.indexWhere((s) => s.id == item.id);
    if (idx >= 0) {
      _catalog[idx] = item;
    } else {
      _catalog.add(item);
    }
    await _saveCatalog();
    notifyListeners();
  }

  Future<void> deleteServiceItem(String id) async {
    _catalog.removeWhere((s) => s.id == id);
    await _saveCatalog();
    notifyListeners();
  }

  Future<void> _saveCatalog() async {
    await _prefs.setString(
      _keyCatalog,
      jsonEncode(_catalog.map((e) => e.toJson()).toList()),
    );
  }

  // Invoices CRUD
  Future<void> saveInvoice(Invoice invoice) async {
    final idx = _invoices.indexWhere((i) => i.id == invoice.id);
    if (idx >= 0) {
      _invoices[idx] = invoice;
    } else {
      _invoices.insert(0, invoice);
      final parsedNum = int.tryParse(invoice.invoiceNumber);
      if (parsedNum != null && parsedNum >= _nextInvoiceNumber) {
        _nextInvoiceNumber = parsedNum + 1;
        await _prefs.setInt(_keyNextNumber, _nextInvoiceNumber);
      }
    }
    await _saveInvoices();
    notifyListeners();
  }

  Future<void> toggleInvoiceStatus(String id) async {
    final idx = _invoices.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      final current = _invoices[idx];
      _invoices[idx] = current.copyWith(
        status: current.status == InvoiceStatus.paid
            ? InvoiceStatus.pending
            : InvoiceStatus.paid,
      );
      await _saveInvoices();
      notifyListeners();
    }
  }

  Future<void> deleteInvoice(String id) async {
    _invoices.removeWhere((i) => i.id == id);
    await _saveInvoices();
    notifyListeners();
  }

  Future<void> _saveInvoices() async {
    await _prefs.setString(
      _keyInvoices,
      jsonEncode(_invoices.map((e) => e.toJson()).toList()),
    );
  }

  // Templates CRUD
  Future<void> saveTemplate(Invoice invoice, String templateName) async {
    final template = invoice.copyWith(
      id: _uuid.v4(),
      isTemplate: true,
      templateName: templateName,
      createdAt: DateTime.now(),
    );
    _templates.insert(0, template);
    await _saveTemplates();
    notifyListeners();
  }

  Future<void> deleteTemplate(String id) async {
    _templates.removeWhere((t) => t.id == id);
    await _saveTemplates();
    notifyListeners();
  }

  Future<void> _saveTemplates() async {
    await _prefs.setString(
      _keyTemplates,
      jsonEncode(_templates.map((e) => e.toJson()).toList()),
    );
  }

  String newId() => _uuid.v4();
}
