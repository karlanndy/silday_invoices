import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/business_info.dart';
import '../models/invoice.dart';

class PdfService {
  static final _currency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
  static final _dateFormat = DateFormat('MMM-dd-yyyy');

  static pw.MemoryImage? _cachedLogo;

  static Future<pw.MemoryImage?> _loadLogo() async {
    if (_cachedLogo != null) return _cachedLogo;
    try {
      final data = await rootBundle.load('assets/images/logo_silday.png');
      _cachedLogo = pw.MemoryImage(data.buffer.asUint8List());
      return _cachedLogo;
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> buildInvoicePdf(
    Invoice invoice,
    BusinessInfo business,
  ) async {
    final doc = pw.Document(
      title: 'Invoice ${invoice.invoiceNumber} - ${business.companyName}',
      author: business.ownerName,
    );

    final logo = await _loadLogo();
    final teal = PdfColor.fromHex('#008B94');
    final headerBg = PdfColor.fromHex('#5C636A');
    final infoBg = PdfColor.fromHex('#E6E9EC');
    final redAccent = PdfColor.fromHex('#D32F2F');
    final borderDark = PdfColor.fromHex('#222222');

    // Ensure at least 7 rows in the table for a clean, balanced invoice sheet
    final minRows = 7;
    final displayItems = List<InvoiceLineItem?>.from(invoice.items);
    while (displayItems.length < minRows) {
      displayItems.add(null);
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // HEADER: Logo + INVOICE + Company Title
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logo != null)
                    pw.Container(
                      width: 135,
                      height: 105,
                      alignment: pw.Alignment.centerLeft,
                      child: pw.Image(logo, fit: pw.BoxFit.contain),
                    ),
                  pw.SizedBox(width: 16),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'INVOICE',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 3,
                            color: PdfColors.grey900,
                          ),
                        ),
                        pw.SizedBox(height: 14),
                        pw.Align(
                          alignment: pw.Alignment.center,
                          child: pw.Text(
                            business.companyName.toUpperCase(),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontSize: 16,
                              letterSpacing: 2,
                              color: PdfColors.grey900,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          height: 2,
                          color: teal,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 18),

              // BILL FROM / BILL TO / INVOICE META BAND
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: infoBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // BILL FROM
                    pw.Expanded(
                      flex: 4,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'BILL FROM:',
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey800,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          _infoLine('NAME:', business.ownerName.toUpperCase()),
                          _infoLine('COMPANY:', business.companyName.toUpperCase()),
                          _infoLine('ADDRESS:', business.streetAddress.toUpperCase()),
                          _infoLine(
                            'CITY/ST/ZIP:',
                            '${business.city.toUpperCase()}, ${business.state.toUpperCase()} ${business.zipCode}',
                          ),
                          _infoLine('PHONE:', business.phone),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    // BILL TO
                    pw.Expanded(
                      flex: 4,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'BILL TO:',
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey800,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          if (invoice.client.contactName.trim().isNotEmpty)
                            _infoLine('NAME:', invoice.client.contactName.toUpperCase()),
                          _infoLine(
                            'COMPANY:',
                            invoice.client.companyName.toUpperCase(),
                          ),
                          if (invoice.client.streetAddress.trim().isNotEmpty)
                            _infoLine(
                              'ADDRESS:',
                              invoice.client.streetAddress.toUpperCase(),
                            ),
                          if (invoice.client.cityStateZip.isNotEmpty)
                            _infoLine(
                              'CITY/ST/ZIP:',
                              invoice.client.cityStateZip.toUpperCase(),
                            ),
                          if (invoice.client.phone.trim().isNotEmpty)
                            _infoLine('PHONE:', invoice.client.phone),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    // INVOICE META
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                'INVOICE NO.',
                                style: pw.TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Text(
                                invoice.invoiceNumber,
                                style: pw.TextStyle(
                                  fontSize: 13,
                                  fontWeight: pw.FontWeight.bold,
                                  color: redAccent,
                                ),
                              ),
                            ],
                          ),
                          pw.Divider(height: 8, thickness: 0.7, color: PdfColors.grey600),
                          _metaLine(
                            'INVOICE DATE:',
                            _dateFormat.format(invoice.invoiceDate).toUpperCase(),
                          ),
                          pw.SizedBox(height: 6),
                          _metaLine(
                            'DUE DATE:',
                            invoice.dueDate != null
                                ? _dateFormat.format(invoice.dueDate!).toUpperCase()
                                : '____________',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 18),

              // ITEMS TABLE
              pw.Table(
                border: pw.TableBorder.all(color: borderDark, width: 1.0),
                columnWidths: const {
                  0: pw.FlexColumnWidth(4.5),
                  1: pw.FlexColumnWidth(1.6),
                  2: pw.FlexColumnWidth(1.6),
                  3: pw.FlexColumnWidth(1.8),
                },
                children: [
                  // Header
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: headerBg),
                    children: [
                      _tableHeaderCell('DESCRIPTION / ADDRESS', pw.Alignment.centerLeft),
                      _tableHeaderCell('QTY / HOURS', pw.Alignment.center),
                      _tableHeaderCell('PRICE (\$)', pw.Alignment.centerRight),
                      _tableHeaderCell('TOTAL (\$)', pw.Alignment.centerRight),
                    ],
                  ),
                  // Rows
                  ...displayItems.map((item) {
                    if (item == null) {
                      return pw.TableRow(
                        children: [
                          _tableBodyCell(' ', pw.Alignment.centerLeft),
                          _tableBodyCell(' ', pw.Alignment.center),
                          _tableBodyCell(' ', pw.Alignment.centerRight),
                          _tableBodyCell(' ', pw.Alignment.centerRight),
                        ],
                      );
                    }
                    final qtyStr = item.isNote || item.quantity == null
                        ? ''
                        : (item.quantity! % 1 == 0
                            ? item.quantity!.toInt().toString()
                            : item.quantity!.toStringAsFixed(2));
                    final priceStr = item.isNote || item.unitPrice == null || item.quantity == null
                        ? ''
                        : _currency.format(item.unitPrice);
                    final totalStr = item.isNote
                        ? ''
                        : _currency.format(item.lineTotal);

                    final dateSuffix = item.serviceDate != null
                        ? DateFormat('MMM/dd/yyyy')
                            .format(item.serviceDate!)
                            .toUpperCase()
                        : '';
                    final descText = [
                      item.description.trim().toUpperCase(),
                      dateSuffix,
                    ].where((s) => s.isNotEmpty).join('   ');

                    return pw.TableRow(
                      children: [
                        _tableBodyCell(
                          descText,
                          pw.Alignment.centerLeft,
                          bold: !item.isNote,
                        ),
                        _tableBodyCell(qtyStr, pw.Alignment.center),
                        _tableBodyCell(priceStr, pw.Alignment.centerRight),
                        _tableBodyCell(totalStr, pw.Alignment.centerRight, bold: true),
                      ],
                    );
                  }),
                ],
              ),

              // TOTALS BLOCK
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Expanded(flex: 6, child: pw.SizedBox()),
                  pw.Expanded(
                    flex: 4,
                    child: pw.Table(
                      border: pw.TableBorder(
                        left: pw.BorderSide(color: borderDark, width: 1),
                        right: pw.BorderSide(color: borderDark, width: 1),
                        bottom: pw.BorderSide(color: borderDark, width: 1),
                        horizontalInside: pw.BorderSide(color: borderDark, width: 0.8),
                        verticalInside: pw.BorderSide(color: borderDark, width: 1),
                      ),
                      columnWidths: const {
                        0: pw.FlexColumnWidth(1.6),
                        1: pw.FlexColumnWidth(1.8),
                      },
                      children: [
                        _totalRow('SUBTOTAL', _currency.format(invoice.subtotal)),
                        _totalRow(
                          'SALES TAX',
                          invoice.salesTax > 0 ? _currency.format(invoice.salesTax) : '',
                        ),
                        _totalRow(
                          'OTHER',
                          invoice.otherCharge > 0 ? _currency.format(invoice.otherCharge) : '',
                        ),
                        _totalRow(
                          'TOTAL',
                          _currency.format(invoice.total),
                          isBold: true,
                          highlight: PdfColor.fromHex('#F0F9FA'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // TERMS AND CONDITIONS
              if (invoice.terms.trim().isNotEmpty) ...[
                pw.Center(
                  child: pw.Text(
                    'TERMS AND CONDITIONS',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      decoration: pw.TextDecoration.underline,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  invoice.terms,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey800,
                    lineSpacing: 3,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _infoLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2.5),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label ',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey800,
              ),
            ),
            pw.TextSpan(
              text: value,
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _metaLine(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey800,
          ),
        ),
        pw.SizedBox(height: 1.5),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
      ],
    );
  }

  static pw.Widget _tableHeaderCell(String text, pw.Alignment alignment) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      alignment: alignment,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  static pw.Widget _tableBodyCell(
    String text,
    pw.Alignment alignment, {
    bool bold = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6.5),
      alignment: alignment,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: PdfColors.black,
        ),
      ),
    );
  }

  static pw.TableRow _totalRow(
    String label,
    String value, {
    bool isBold = false,
    PdfColor? highlight,
  }) {
    return pw.TableRow(
      decoration: highlight != null ? pw.BoxDecoration(color: highlight) : null,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isBold ? 9.5 : 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isBold ? 10 : 8.5,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  static Future<File> savePdfToFile(
    Invoice invoice,
    BusinessInfo business,
  ) async {
    final bytes = await buildInvoicePdf(invoice, business);
    final dir = await getApplicationDocumentsDirectory();
    final safeClient = invoice.client.companyName
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = 'Invoice_${invoice.invoiceNumber}_$safeClient.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> shareInvoicePdf(
    Invoice invoice,
    BusinessInfo business, {
    Rect? sharePositionOrigin,
  }) async {
    final file = await savePdfToFile(invoice, business);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Invoice #${invoice.invoiceNumber} - ${business.companyName}',
      text:
          'Invoice #${invoice.invoiceNumber} for ${invoice.client.companyName} (${_currency.format(invoice.total)})',
      sharePositionOrigin: sharePositionOrigin,
    );
  }
}
