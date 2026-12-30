import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/business_info.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  final AppStore store;

  const SettingsScreen({super.key, required this.store});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _companyCtrl;
  late TextEditingController _ownerCtrl;
  late TextEditingController _streetCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _stateCtrl;
  late TextEditingController _zipCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _termsCtrl;
  late TextEditingController _nextNumCtrl;

  @override
  void initState() {
    super.initState();
    final b = widget.store.businessInfo;
    _companyCtrl = TextEditingController(text: b.companyName);
    _ownerCtrl = TextEditingController(text: b.ownerName);
    _streetCtrl = TextEditingController(text: b.streetAddress);
    _cityCtrl = TextEditingController(text: b.city);
    _stateCtrl = TextEditingController(text: b.state);
    _zipCtrl = TextEditingController(text: b.zipCode);
    _phoneCtrl = TextEditingController(text: b.phone);
    _termsCtrl = TextEditingController(text: b.defaultTerms);
    _nextNumCtrl = TextEditingController(
      text: widget.store.nextInvoiceNumber.toString(),
    );
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _ownerCtrl.dispose();
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _zipCtrl.dispose();
    _phoneCtrl.dispose();
    _termsCtrl.dispose();
    _nextNumCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final updated = BusinessInfo(
      companyName: _companyCtrl.text.trim(),
      ownerName: _ownerCtrl.text.trim(),
      streetAddress: _streetCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      zipCode: _zipCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      defaultTerms: _termsCtrl.text.trim(),
    );
    await widget.store.updateBusinessInfo(updated);

    final nextNum = int.tryParse(_nextNumCtrl.text.trim());
    if (nextNum != null && nextNum > 0) {
      await widget.store.setNextInvoiceNumber(nextNum);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajustes guardados correctamente'),
          backgroundColor: AppTheme.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/logo_silday.png',
                          height: 54,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.cleaning_services,
                            size: 40,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Datos del Negocio (Bill From)',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Aparecen automáticamente en todos tus invoices',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ownerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Owner Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _streetCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Street Address',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _cityCtrl,
                            decoration: const InputDecoration(labelText: 'City'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: _stateCtrl,
                            decoration: const InputDecoration(labelText: 'State'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _zipCtrl,
                            decoration: const InputDecoration(labelText: 'Zip Code'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Numeración y Términos',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _nextNumCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Próximo número de Invoice (ej. 70 -> 070)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _termsCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Terms and Conditions por defecto',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar Ajustes'),
            ),
          ],
        ),
      ),
    );
  }
}
