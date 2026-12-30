import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_store.dart';
import '../models/invoice.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import 'pdf_preview_screen.dart';

class HistoryScreen extends StatefulWidget {
  final AppStore store;
  final void Function(Invoice invoice) onEditInvoice;
  final void Function(Invoice invoice) onDuplicateInvoice;

  const HistoryScreen({
    super.key,
    required this.store,
    required this.onEditInvoice,
    required this.onDuplicateInvoice,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  final _currency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
  final _dateFormat = DateFormat('MMM dd, yyyy');
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final all = widget.store.invoices;
        final filtered = _query.isEmpty
            ? all
            : all.where((inv) {
                final q = _query.toLowerCase();
                return inv.invoiceNumber.toLowerCase().contains(q) ||
                    inv.client.companyName.toLowerCase().contains(q);
              }).toList();

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Buscar por cliente o número de invoice...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 56,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  all.isEmpty
                                      ? 'Aún no hay invoices guardados'
                                      : 'No se encontraron resultados',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final inv = filtered[index];
                            final isPaid = inv.status == InvoiceStatus.paid;
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primarySoft,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '#${inv.invoiceNumber}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            inv.client.companyName,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          _currency.format(inv.total),
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: AppTheme.textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _dateFormat.format(inv.invoiceDate),
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          isPaid ? 'Pagado' : 'Pendiente',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: isPaid
                                                ? AppTheme.paidGreen
                                                : AppTheme.pendingAmber,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Switch.adaptive(
                                          value: isPaid,
                                          activeTrackColor: AppTheme.paidGreen,
                                          onChanged: (_) =>
                                              widget.store.toggleInvoiceStatus(inv.id),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 18),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => PdfPreviewScreen(
                                                  invoice: inv,
                                                  businessInfo:
                                                      widget.store.businessInfo,
                                                ),
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                                          label: const Text('Ver PDF'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () async {
                                            final box = context.findRenderObject() as RenderBox?;
                                            final origin = box != null
                                                ? box.localToGlobal(Offset.zero) & box.size
                                                : null;
                                            await PdfService.shareInvoicePdf(
                                              inv,
                                              widget.store.businessInfo,
                                              sharePositionOrigin: origin,
                                            );
                                          },
                                          icon: const Icon(Icons.ios_share, size: 18),
                                          label: const Text('Compartir'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => widget.onDuplicateInvoice(inv),
                                          icon: const Icon(Icons.copy_outlined, size: 18),
                                          label: const Text('Duplicar'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => widget.onEditInvoice(inv),
                                          icon: const Icon(Icons.edit_outlined, size: 18),
                                          label: const Text('Editar'),
                                        ),
                                        IconButton(
                                          tooltip: 'Eliminar',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.redAccent,
                                          ),
                                          onPressed: () => _confirmDelete(inv),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(Invoice inv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Invoice'),
        content: Text('¿Eliminar el Invoice #${inv.invoiceNumber}?'),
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
    if (ok == true) {
      await widget.store.deleteInvoice(inv.id);
    }
  }
}
