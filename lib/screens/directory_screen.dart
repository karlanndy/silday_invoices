import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_store.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/service_item.dart';
import '../theme/app_theme.dart';

class DirectoryScreen extends StatefulWidget {
  final AppStore store;
  final void Function(Invoice template) onUseTemplate;

  const DirectoryScreen({
    super.key,
    required this.store,
    required this.onUseTemplate,
  });

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  int _segment = 0; // 0: Clientes, 1: Catálogo, 2: Plantillas
  final _currency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(
                              value: 0,
                              label: Text('Clientes'),
                              icon: Icon(Icons.business_outlined, size: 18),
                            ),
                            ButtonSegment(
                              value: 1,
                              label: Text('Catálogo'),
                              icon: Icon(Icons.cleaning_services_outlined, size: 18),
                            ),
                            ButtonSegment(
                              value: 2,
                              label: Text('Plantillas'),
                              icon: Icon(Icons.bookmark_outline, size: 18),
                            ),
                          ],
                          selected: {_segment},
                          onSelectionChanged: (s) => setState(() => _segment = s.first),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch (_segment) {
                    0 => _buildClientsList(),
                    1 => _buildCatalogList(),
                    _ => _buildTemplatesList(),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildClientsList() {
    final clients = widget.store.clients;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => _showClientDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Cliente'),
          ),
        ),
        const SizedBox(height: 12),
        if (clients.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No hay clientes registrados.')),
          ),
        ...clients.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primarySoft,
                  foregroundColor: AppTheme.primary,
                  child: Text(
                    c.companyName.isNotEmpty ? c.companyName[0].toUpperCase() : '?',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(
                  c.companyName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (c.contactName.isNotEmpty) Text(c.contactName),
                    if (c.streetAddress.isNotEmpty || c.cityStateZip.isNotEmpty)
                      Text(
                        [c.streetAddress, c.cityStateZip]
                            .where((s) => s.isNotEmpty)
                            .join(' • '),
                      ),
                    if (c.phone.isNotEmpty || c.email.isNotEmpty)
                      Text(
                        [c.phone, c.email].where((s) => s.isNotEmpty).join(' • '),
                        style: const TextStyle(color: AppTheme.primary),
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _showClientDialog(client: c),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () => _confirmDelete(
                        'Eliminar cliente',
                        '¿Eliminar a "${c.companyName}"?',
                        () => widget.store.deleteClient(c.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogList() {
    final catalog = widget.store.catalog;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => _showServiceDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Servicio'),
          ),
        ),
        const SizedBox(height: 12),
        if (catalog.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No hay servicios en el catálogo.')),
          ),
        ...catalog.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.cleaning_services,
                    color: AppTheme.primary,
                  ),
                ),
                title: Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  item.promptUnit
                      ? '${_currency.format(item.defaultPrice)} • Pregunta número de apto/unidad'
                      : _currency.format(item.defaultPrice),
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _showServiceDialog(item: item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () => _confirmDelete(
                        'Eliminar servicio',
                        '¿Eliminar "${item.name}" del catálogo?',
                        () => widget.store.deleteServiceItem(item.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTemplatesList() {
    final templates = widget.store.templates;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (templates.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No hay plantillas guardadas.\nPuedes guardar cualquier invoice como plantilla desde el editor.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ...templates.map(
          (tpl) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bookmark, color: AppTheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tpl.templateName ?? tpl.client.companyName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          _currency.format(tpl.total),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cliente: ${tpl.client.companyName} • ${tpl.items.length} fila(s)',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _confirmDelete(
                            'Eliminar plantilla',
                            '¿Eliminar esta plantilla?',
                            () => widget.store.deleteTemplate(tpl.id),
                          ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Eliminar'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: () => widget.onUseTemplate(tpl),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Usar plantilla'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showClientDialog({Client? client}) async {
    final companyCtrl = TextEditingController(text: client?.companyName ?? '');
    final contactCtrl = TextEditingController(text: client?.contactName ?? '');
    final streetCtrl = TextEditingController(text: client?.streetAddress ?? '');
    final cityCtrl = TextEditingController(text: client?.city ?? 'Monahans');
    final stateCtrl = TextEditingController(text: client?.state ?? 'TX');
    final zipCtrl = TextEditingController(text: client?.zipCode ?? '79756');
    final phoneCtrl = TextEditingController(text: client?.phone ?? '');
    final emailCtrl = TextEditingController(text: client?.email ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(client == null ? 'Nuevo Cliente' : 'Editar Cliente'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: companyCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre de empresa *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(labelText: 'Contacto (opcional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: streetCtrl,
                  decoration: const InputDecoration(labelText: 'Dirección'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: cityCtrl,
                        decoration: const InputDecoration(labelText: 'Ciudad'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: stateCtrl,
                        decoration: const InputDecoration(labelText: 'St'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: zipCtrl,
                        decoration: const InputDecoration(labelText: 'Zip'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo electrónico'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (companyCtrl.text.trim().isEmpty) return;
              final newClient = Client(
                id: client?.id ?? widget.store.newId(),
                companyName: companyCtrl.text.trim(),
                contactName: contactCtrl.text.trim(),
                streetAddress: streetCtrl.text.trim(),
                city: cityCtrl.text.trim(),
                state: stateCtrl.text.trim(),
                zipCode: zipCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                email: emailCtrl.text.trim(),
              );
              await widget.store.saveClient(newClient);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showServiceDialog({ServiceItem? item}) async {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final priceCtrl = TextEditingController(
      text: item != null ? item.defaultPrice.toStringAsFixed(2) : '',
    );
    var promptUnit = item?.promptUnit ?? false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Nuevo Servicio' : 'Editar Servicio'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre del concepto *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Precio base (USD) *',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Preguntar número de apto/unidad'),
                  subtitle: const Text('Ej. Full Wipe Apartment 306'),
                  value: promptUnit,
                  onChanged: (v) => setDialogState(() => promptUnit = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                if (name.isEmpty) return;
                final updated = ServiceItem(
                  id: item?.id ?? widget.store.newId(),
                  name: name,
                  defaultPrice: price,
                  promptUnit: promptUnit,
                );
                await widget.store.saveServiceItem(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    String title,
    String message,
    Future<void> Function() onConfirm,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onConfirm();
    }
  }
}
