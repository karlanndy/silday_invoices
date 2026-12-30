import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../data/app_store.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/service_item.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import 'pdf_preview_screen.dart';

class InvoiceEditorScreen extends StatefulWidget {
  final AppStore store;
  final Invoice? initialInvoice;
  final bool isDuplicate;
  final VoidCallback? onSaved;

  const InvoiceEditorScreen({
    super.key,
    required this.store,
    this.initialInvoice,
    this.isDuplicate = false,
    this.onSaved,
  });

  @override
  State<InvoiceEditorScreen> createState() => _InvoiceEditorScreenState();
}

class _InvoiceEditorScreenState extends State<InvoiceEditorScreen> {
  final _currency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
  final _dateFormat = DateFormat('MMM dd, yyyy');

  late String _invoiceId;
  late TextEditingController _numberCtrl;
  late TextEditingController _salesTaxCtrl;
  late TextEditingController _otherCtrl;
  late TextEditingController _termsCtrl;

  DateTime _invoiceDate = DateTime.now();
  DateTime? _dueDate;
  Client? _selectedClient;
  List<InvoiceLineItem> _items = [];
  InvoiceStatus _status = InvoiceStatus.pending;
  int _previewVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadInitial(widget.initialInvoice, isDuplicate: widget.isDuplicate);
  }

  @override
  void didUpdateWidget(covariant InvoiceEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialInvoice != oldWidget.initialInvoice ||
        widget.isDuplicate != oldWidget.isDuplicate) {
      _loadInitial(widget.initialInvoice, isDuplicate: widget.isDuplicate);
    }
  }

  void _loadInitial(Invoice? inv, {bool isDuplicate = false}) {
    if (inv != null) {
      _invoiceId = isDuplicate ? widget.store.newId() : inv.id;
      _numberCtrl = TextEditingController(
        text: isDuplicate
            ? widget.store.formattedNextInvoiceNumber
            : inv.invoiceNumber,
      );
      _invoiceDate = isDuplicate ? DateTime.now() : inv.invoiceDate;
      _dueDate = isDuplicate ? null : inv.dueDate;
      _selectedClient = inv.client;
      _items = inv.items
          .map((e) => e.copyWith(id: isDuplicate ? widget.store.newId() : e.id))
          .toList();
      _salesTaxCtrl = TextEditingController(
        text: inv.salesTax > 0 ? inv.salesTax.toStringAsFixed(2) : '',
      );
      _otherCtrl = TextEditingController(
        text: inv.otherCharge > 0 ? inv.otherCharge.toStringAsFixed(2) : '',
      );
      _termsCtrl = TextEditingController(text: inv.terms);
      _status = isDuplicate ? InvoiceStatus.pending : inv.status;
    } else {
      _invoiceId = widget.store.newId();
      _numberCtrl = TextEditingController(
        text: widget.store.formattedNextInvoiceNumber,
      );
      _invoiceDate = DateTime.now();
      _dueDate = null;
      _selectedClient = widget.store.clients.isNotEmpty
          ? widget.store.clients.first
          : null;
      _items = [];
      _salesTaxCtrl = TextEditingController();
      _otherCtrl = TextEditingController();
      _termsCtrl = TextEditingController(
        text: widget.store.businessInfo.defaultTerms,
      );
      _status = InvoiceStatus.pending;
    }
    _previewVersion++;
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _salesTaxCtrl.dispose();
    _otherCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  Invoice _buildDraftInvoice() {
    final client = _selectedClient ??
        const Client(
          id: 'temp',
          companyName: 'Cliente sin seleccionar',
        );
    return Invoice(
      id: _invoiceId,
      invoiceNumber: _numberCtrl.text.trim().isEmpty
          ? widget.store.formattedNextInvoiceNumber
          : _numberCtrl.text.trim(),
      invoiceDate: _invoiceDate,
      dueDate: _dueDate,
      client: client,
      items: _items,
      salesTax: double.tryParse(_salesTaxCtrl.text.trim()) ?? 0.0,
      otherCharge: double.tryParse(_otherCtrl.text.trim()) ?? 0.0,
      terms: _termsCtrl.text.trim(),
      status: _status,
      createdAt: DateTime.now(),
    );
  }

  void _refresh() {
    setState(() => _previewVersion++);
  }

  void _resetNew() {
    setState(() {
      _invoiceId = widget.store.newId();
      _numberCtrl.text = widget.store.formattedNextInvoiceNumber;
      _invoiceDate = DateTime.now();
      _dueDate = null;
      _selectedClient = widget.store.clients.isNotEmpty
          ? widget.store.clients.first
          : null;
      _items = [];
      _salesTaxCtrl.clear();
      _otherCtrl.clear();
      _termsCtrl.text = widget.store.businessInfo.defaultTerms;
      _status = InvoiceStatus.pending;
      _previewVersion++;
    });
  }

  Future<void> _saveInvoice({bool showToast = true}) async {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un cliente primero')),
      );
      return;
    }
    final inv = _buildDraftInvoice();
    await widget.store.saveInvoice(inv);
    if (showToast && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice #${inv.invoiceNumber} guardado en Historial'),
          backgroundColor: AppTheme.primary,
        ),
      );
    }
    widget.onSaved?.call();
  }

  Future<void> _sharePdf() async {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un cliente primero')),
      );
      return;
    }
    final inv = _buildDraftInvoice();
    await widget.store.saveInvoice(inv);
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    await PdfService.shareInvoicePdf(
      inv,
      widget.store.businessInfo,
      sharePositionOrigin: origin,
    );
  }

  Future<void> _saveAsTemplate() async {
    final nameCtrl = TextEditingController(
      text: _selectedClient != null
          ? '${_selectedClient!.companyName} - Frecuente'
          : 'Plantilla',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardar como plantilla'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nombre de la plantilla',
            hintText: 'Ej. Ward County - Monthly Office',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await widget.store.saveTemplate(_buildDraftInvoice(), name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Plantilla "$name" guardada'),
            backgroundColor: AppTheme.primary,
          ),
        );
      }
    }
  }

  Future<void> _pickCatalogItem() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.store,
        builder: (ctx, _) {
          final catalog = widget.store.catalog;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Agregar desde catálogo',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _quickAddCatalogItem(),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Nuevo concepto'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: catalog.map((item) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await _addCatalogService(item);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primarySoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.add_circle_outline,
                                size: 18,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                item.defaultPrice > 0
                                    ? '${item.name}  •  ${_currency.format(item.defaultPrice)}'
                                    : item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _quickAddCatalogItem() async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    var promptUnit = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nuevo concepto al catálogo'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del concepto *',
                    hintText: 'Ej. Deep Clean Kitchen',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Precio base (USD, opcional)',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Preguntar número de apto/room'),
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
                if (name.isEmpty) return;
                final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                await widget.store.saveServiceItem(
                  ServiceItem(
                    id: widget.store.newId(),
                    name: name,
                    defaultPrice: price,
                    promptUnit: promptUnit,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar en catálogo'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addCatalogService(ServiceItem item) async {
    final unitCtrl = TextEditingController();
    final priceCtrl = TextEditingController(
      text: item.defaultPrice > 0 ? item.defaultPrice.toStringAsFixed(2) : '',
    );
    var includeDate = false;
    var serviceDate = DateTime.now();
    final shortDateFormat = DateFormat('MMM/dd/yyyy');

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item.name),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.promptUnit) ...[
                    TextField(
                      controller: unitCtrl,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Número de Apto / Room (ej. 306, I-8, M-4)',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Monto (USD) — opcional',
                      prefixText: '\$ ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Agregar fecha del servicio'),
                    subtitle: Text(
                      includeDate
                          ? shortDateFormat.format(serviceDate).toUpperCase()
                          : 'Ej. DEC/12/2026',
                    ),
                    value: includeDate,
                    onChanged: (v) => setDialogState(() => includeDate = v),
                  ),
                  if (includeDate)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: serviceDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => serviceDate = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                        label: Text(
                          'Cambiar fecha: ${shortDateFormat.format(serviceDate).toUpperCase()}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Agregar al Invoice'),
            ),
          ],
        ),
      ),
    );

    if (added != true) return;

    final parts = <String>[item.name.toUpperCase()];
    final unit = unitCtrl.text.trim();
    if (unit.isNotEmpty) {
      parts.add(unit.toUpperCase());
    }

    final parsedPrice = double.tryParse(priceCtrl.text.trim());
    final hasPrice = parsedPrice != null && parsedPrice > 0;

    setState(() {
      _items.add(
        InvoiceLineItem(
          id: widget.store.newId(),
          description: parts.join(' '),
          serviceDate: includeDate ? serviceDate : null,
          unitPrice: hasPrice ? parsedPrice : null,
          isNote: !hasPrice,
        ),
      );
      _previewVersion++;
    });
  }

  Future<void> _addMonthNote() async {
    final defaultNote = DateFormat('MMMM yyyy').format(DateTime.now()).toUpperCase();
    final ctrl = TextEditingController(text: defaultNote);
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar nota de mes / período'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Texto descriptivo (sin precio)',
            hintText: 'Ej. DECEMBER 2026',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    if (text != null && text.isNotEmpty) {
      setState(() {
        _items.add(
          InvoiceLineItem(
            id: widget.store.newId(),
            description: text.toUpperCase(),
            isNote: true,
          ),
        );
        _previewVersion++;
      });
    }
  }

  Future<void> _editLineItem({InvoiceLineItem? item, int? index}) async {
    final descCtrl = TextEditingController(text: item?.description ?? '');
    final qtyCtrl = TextEditingController(
      text: item?.quantity != null ? item!.quantity.toString() : '',
    );
    final priceCtrl = TextEditingController(
      text: item?.unitPrice != null ? item!.unitPrice!.toStringAsFixed(2) : '',
    );
    var isNote = item?.isNote ?? false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Nueva fila' : 'Editar fila'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Descripción / Dirección *',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Solo nota descriptiva (sin precio)'),
                  value: isNote,
                  onChanged: (v) => setDialogState(() => isNote = v),
                ),
                if (!isNote) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Cant / Hrs (opc.)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Precio (USD)',
                            prefixText: '\$ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final desc = descCtrl.text.trim();
                if (desc.isEmpty) return;
                final updated = InvoiceLineItem(
                  id: item?.id ?? widget.store.newId(),
                  description: desc,
                  quantity: isNote ? null : double.tryParse(qtyCtrl.text.trim()),
                  unitPrice: isNote ? null : double.tryParse(priceCtrl.text.trim()),
                  isNote: isNote,
                );
                setState(() {
                  if (index != null) {
                    _items[index] = updated;
                  } else {
                    _items.add(updated);
                  }
                  _previewVersion++;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTemplate() async {
    final templates = widget.store.templates;
    if (templates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay plantillas guardadas aún')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Cargar plantilla frecuente',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...templates.map(
              (tpl) => ListTile(
                leading: const Icon(Icons.bookmark, color: AppTheme.primary),
                title: Text(
                  tpl.templateName ?? tpl.client.companyName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${tpl.client.companyName} • ${_currency.format(tpl.total)}',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _loadInitial(tpl, isDuplicate: true);
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 680;
    final draft = _buildDraftInvoice();

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: _buildForm(draft, isWide: true),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 5,
            child: _buildLivePdfPane(draft),
          ),
        ],
      );
    }

    return _buildForm(draft, isWide: false);
  }

  Widget _buildLivePdfPane(Invoice draft) {
    return Container(
      color: const Color(0xFFEEF2F5),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: AppTheme.primary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Vista previa PDF en tiempo real',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey('pdf_$_previewVersion'),
              build: (_) =>
                  PdfService.buildInvoicePdf(draft, widget.store.businessInfo),
              useActions: false,
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              loadingWidget: const Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(Invoice draft, {required bool isWide}) {
    final clients = widget.store.clients;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top quick actions row (Templates + New)
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _pickTemplate,
              icon: const Icon(Icons.bookmark_outline, size: 18),
              label: const Text('Plantillas'),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _resetNew,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Limpiar'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // CLIENT & INVOICE META CARD
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cliente y Datos del Invoice',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: clients.any((c) => c.id == _selectedClient?.id)
                      ? _selectedClient?.id
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Cliente (Bill To)',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                  items: clients
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            c.companyName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    setState(() {
                      _selectedClient = clients.firstWhere((c) => c.id == id);
                      _previewVersion++;
                    });
                  },
                ),
                if (_selectedClient != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      [
                        _selectedClient!.streetAddress,
                        _selectedClient!.cityStateZip,
                        _selectedClient!.phone,
                      ].where((s) => s.isNotEmpty).join(' • '),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _numberCtrl,
                        onChanged: (_) => _refresh(),
                        decoration: const InputDecoration(
                          labelText: 'Invoice No.',
                          prefixText: '# ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _invoiceDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() {
                              _invoiceDate = picked;
                              _previewVersion++;
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Invoice Date',
                          ),
                          child: Text(_dateFormat.format(_invoiceDate)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate ?? _invoiceDate.add(const Duration(days: 15)),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() {
                        _dueDate = picked;
                        _previewVersion++;
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Due Date (opcional)',
                      suffixIcon: _dueDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                setState(() {
                                  _dueDate = null;
                                  _previewVersion++;
                                });
                              },
                            )
                          : const Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      _dueDate != null
                          ? _dateFormat.format(_dueDate!)
                          : 'Sin fecha de vencimiento',
                      style: TextStyle(
                        color: _dueDate != null
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // SERVICES / LINE ITEMS CARD
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Conceptos y Servicios',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _pickCatalogItem,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Agregar desde catálogo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _addMonthNote,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: const Text('+ Nota de mes'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _editLineItem(),
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('+ Fila manual'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_items.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Text(
                      'Toca "Agregar desde catálogo" para añadir servicios con 1 toque.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                else
                  ..._items.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final rowDateStr = item.serviceDate != null
                        ? DateFormat('MMM/dd/yyyy')
                            .format(item.serviceDate!)
                            .toUpperCase()
                        : null;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: item.isNote
                            ? AppTheme.background
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: ListTile(
                        dense: true,
                        onTap: () => _editLineItem(item: item, index: idx),
                        title: Text(
                          item.description.isNotEmpty
                              ? item.description
                              : (rowDateStr ?? 'Concepto'),
                          style: TextStyle(
                            fontWeight: item.isNote
                                ? FontWeight.w500
                                : FontWeight.w700,
                            fontStyle: item.isNote
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        item.serviceDate ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2035),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _items[idx] = item.copyWith(
                                        serviceDate: picked,
                                      );
                                      _previewVersion++;
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: rowDateStr != null
                                        ? AppTheme.primarySoft
                                        : AppTheme.background,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: rowDateStr != null
                                          ? AppTheme.primary
                                              .withValues(alpha: 0.4)
                                          : AppTheme.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.calendar_today_outlined,
                                        size: 12,
                                        color: rowDateStr != null
                                            ? AppTheme.primary
                                            : AppTheme.textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        rowDateStr ?? '+ Fecha',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: rowDateStr != null
                                              ? AppTheme.primary
                                              : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (item.quantity != null && !item.isNote)
                                Text(
                                  'Cant: ${item.quantity} × ${_currency.format(item.unitPrice ?? 0)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!item.isNote)
                              Text(
                                _currency.format(item.lineTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppTheme.primary,
                                ),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.redAccent,
                              ),
                              onPressed: () {
                                setState(() {
                                  _items.removeAt(idx);
                                  _previewVersion++;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // COLLAPSIBLE PANELS (K-DEV Calculator Style)
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ExpansionTile(
                title: const Text(
                  'Impuestos y otros cargos',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _salesTaxCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => _refresh(),
                          decoration: const InputDecoration(
                            labelText: 'Sales Tax (USD)',
                            prefixText: '\$ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _otherCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => _refresh(),
                          decoration: const InputDecoration(
                            labelText: 'Other (USD)',
                            prefixText: '\$ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 1),
              ExpansionTile(
                title: const Text(
                  'Terms and Conditions',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  TextField(
                    controller: _termsCtrl,
                    maxLines: 3,
                    onChanged: (_) => _refresh(),
                    decoration: const InputDecoration(
                      labelText: 'Condiciones de pago',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // SUMMARY & ACTIONS CARD (K-DEV Style)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Resumen · USD',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _summaryRow('Subtotal', _currency.format(draft.subtotal)),
                if (draft.salesTax > 0)
                  _summaryRow('Sales Tax', _currency.format(draft.salesTax)),
                if (draft.otherCharge > 0)
                  _summaryRow('Other', _currency.format(draft.otherCharge)),
                const Divider(height: 20),
                _summaryRow(
                  'Total',
                  _currency.format(draft.total),
                  isTotal: true,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _saveInvoice,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Guardar Invoice'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _sharePdf,
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: const Text('Compartir PDF'),
                    ),
                    if (!isWide)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PdfPreviewScreen(
                                invoice: draft,
                                businessInfo: widget.store.businessInfo,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Vista previa PDF'),
                      ),
                    OutlinedButton.icon(
                      onPressed: _saveAsTemplate,
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Guardar plantilla'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _summaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 17 : 15,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
              color: isTotal ? AppTheme.textPrimary : AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 20 : 15,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
              color: isTotal ? AppTheme.primary : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
