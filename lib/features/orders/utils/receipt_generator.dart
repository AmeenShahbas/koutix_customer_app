import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/formatters.dart';

/// 100% offline receipt PDF generator — no server required.
class ReceiptGenerator {
  ReceiptGenerator._();

  /// Generate receipt PDF and save to device Downloads folder.
  /// Returns the file path.
  static Future<String> generateAndSave({
    required Map<String, dynamic> orderData,
    required Color primaryColor,
  }) async {
    final pdf = pw.Document();

    final storeName = orderData['storeName'] ?? 'Store';
    final storeAddress = orderData['storeAddress'] ?? '';
    final orderId = orderData['orderId'] ?? '';
    final items = (orderData['items'] as List<dynamic>?) ?? [];
    final subtotal = (orderData['subtotal'] as num?)?.toDouble() ?? 0;
    final vat = (orderData['vat'] as num?)?.toDouble() ??
        Formatters.vatAmount(subtotal);
    final total = (orderData['total'] as num?)?.toDouble() ??
        Formatters.totalWithVat(subtotal);
    final receiptQrData = orderData['receiptQrData'] ?? orderId;
    final dateTime = DateTime.now();

    final pdfColor = PdfColor(
      primaryColor.r,
      primaryColor.g,
      primaryColor.b,
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── Header ─────────────────────────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'KOUTIX',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: pdfColor,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Queue-free shopping',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        storeName,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (storeAddress.isNotEmpty)
                        pw.Text(
                          storeAddress,
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 20),
              pw.Divider(color: pdfColor, thickness: 2),
              pw.SizedBox(height: 12),

              // ── Order Info ─────────────────────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Order ID: ${Formatters.orderId(orderId)}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    Formatters.dateTime(dateTime),
                    style: pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              // ── Items Table ────────────────────────────────────────
              pw.Table(
                border: pw.TableBorder(
                  horizontalInside: pw.BorderSide(
                    color: PdfColors.grey300,
                    width: 0.5,
                  ),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(4),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(2),
                },
                children: [
                  // Header row
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#F8F9FA'),
                    ),
                    children: [
                      _tableCell('Item', isHeader: true),
                      _tableCell('Qty', isHeader: true),
                      _tableCell('Unit Price', isHeader: true),
                      _tableCell('Total', isHeader: true),
                    ],
                  ),
                  // Data rows
                  ...items.map((item) {
                    final i = item is Map ? item : {};
                    final qty = (i['quantity'] ?? 1) as num;
                    final price = (i['price'] ?? 0) as num;
                    return pw.TableRow(
                      children: [
                        _tableCell(i['name'] ?? ''),
                        _tableCell('$qty'),
                        _tableCell(Formatters.priceValue(price.toDouble())),
                        _tableCell(
                          Formatters.priceValue(
                            price.toDouble() * qty.toInt(),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),

              pw.SizedBox(height: 16),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 8),

              // ── Totals ─────────────────────────────────────────────
              _totalRow('Subtotal', Formatters.price(subtotal)),
              pw.SizedBox(height: 4),
              _totalRow('VAT (5%)', Formatters.price(vat)),
              pw.SizedBox(height: 8),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: pdfColor,
                    ),
                  ),
                  pw.Text(
                    Formatters.price(total),
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: pdfColor,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 24),

              // ── QR Code ────────────────────────────────────────────
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: receiptQrData.toString(),
                  width: 100,
                  height: 100,
                ),
              ),

              pw.Spacer(),

              // ── Footer ─────────────────────────────────────────────
              pw.Center(
                child: pw.Text(
                  'Thank you for shopping at $storeName',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: pdfColor,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text(
                  'Powered by Koutix — No queue, no wait.',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey500,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    // Save to Downloads
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'koutix_receipt_${orderId.substring(0, orderId.length.clamp(0, 8))}_${dateTime.millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    return file.path;
  }

  /// Share receipt PDF via share_plus.
  static Future<void> shareReceipt(String filePath) async {
    await Share.shareXFiles(
      [XFile(filePath)],
      text: 'My Koutix receipt',
    );
  }

  static pw.Widget _tableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 11,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.grey700 : PdfColors.grey900,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, String value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 11),
        ),
      ],
    );
  }
}
