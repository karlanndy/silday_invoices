import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models/business_info.dart';
import '../models/invoice.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';

class PdfPreviewScreen extends StatelessWidget {
  final Invoice invoice;
  final BusinessInfo businessInfo;

  const PdfPreviewScreen({
    super.key,
    required this.invoice,
    required this.businessInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice #${invoice.invoiceNumber}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () async {
                final box = context.findRenderObject() as RenderBox?;
                final origin = box != null
                    ? box.localToGlobal(Offset.zero) & box.size
                    : null;
                await PdfService.shareInvoicePdf(
                  invoice,
                  businessInfo,
                  sharePositionOrigin: origin,
                );
              },
              icon: const Icon(Icons.ios_share, size: 18),
              label: const Text('Compartir'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => PdfService.buildInvoicePdf(invoice, businessInfo),
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: 'Invoice_${invoice.invoiceNumber}.pdf',
        loadingWidget: const Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      ),
    );
  }
}
