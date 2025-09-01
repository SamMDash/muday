import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:intl/intl.dart';

class InvoiceService {
  static const String _companyName = 'Zemen E-Commerce';
  static const String _companyAddress = '123 Business Street\nCity, State 12345\nPhone: (555) 123-4567';
  static const String _companyEmail = 'support@zemen.com';

  /// Generate invoice PDF for an order
  Future<File> generateInvoice(OrderModel order) async {
    final pdf = pw.Document();

    // Add invoice page
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(order),
          pw.SizedBox(height: 32),
          _buildCompanyAndBillingInfo(order),
          pw.SizedBox(height: 32),
          _buildOrderItems(order),
          pw.SizedBox(height: 32),
          _buildTotals(order),
          pw.SizedBox(height: 32),
          _buildPaymentInfo(order),
          pw.SizedBox(height: 32),
          _buildFooter(),
        ],
      ),
    );

    // Save PDF to file
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/invoice_${order.shortId}.pdf');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Build invoice header with invoice number and date
  pw.Widget _buildHeader(OrderModel order) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'INVOICE',
              style: pw.TextStyle(
                fontSize: 28,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue800,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Invoice #${order.shortId}',
              style: const pw.TextStyle(fontSize: 16),
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Date: ${DateFormat('MMM d, yyyy').format(order.createdAt)}',
              style: const pw.TextStyle(fontSize: 12),
            ),
            if (order.isPaid && order.paidAt != null)
              pw.Text(
                'Paid: ${DateFormat('MMM d, yyyy').format(order.paidAt!)}',
                style: const pw.TextStyle(fontSize: 12),
              ),
            if (order.isDelivered && order.deliveredAt != null)
              pw.Text(
                'Delivered: ${DateFormat('MMM d, yyyy').format(order.deliveredAt!)}',
                style: const pw.TextStyle(fontSize: 12),
              ),
          ],
        ),
      ],
    );
  }

  /// Build company info and billing address
  pw.Widget _buildCompanyAndBillingInfo(OrderModel order) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Company info
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'From:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                _companyName,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              pw.Text(
                _companyAddress,
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.Text(
                _companyEmail,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
        // Billing info
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Bill To:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                order.shippingAddress.fullName,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              pw.Text(
                '${order.shippingAddress.address}\n'
                '${order.shippingAddress.city}, ${order.shippingAddress.postalCode}\n'
                '${order.shippingAddress.country}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Build order items table
  pw.Widget _buildOrderItems(OrderModel order) {
    return pw.Column(
      children: [
        // Table header
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          color: PdfColors.grey300,
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text(
                  'Item',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  'Qty',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  'Price',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.right,
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  'Total',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        // Table rows
        ...order.orderItems.map((item) => _buildItemRow(item)),
      ],
    );
  }

  /// Build individual item row
  pw.Widget _buildItemRow(OrderItem item) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300),
        ),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              item.name,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              item.qty.toString(),
              style: const pw.TextStyle(fontSize: 10),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              '\$${item.price.toStringAsFixed(2)}',
              style: const pw.TextStyle(fontSize: 10),
              textAlign: pw.TextAlign.right,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              '\$${item.total.toStringAsFixed(2)}',
              style: const pw.TextStyle(fontSize: 10),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  /// Build totals section
  pw.Widget _buildTotals(OrderModel order) {
    final subtotal = order.totalPrice - order.taxPrice - order.shippingPrice;
    
    return pw.Column(
      children: [
        pw.Divider(thickness: 2),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                _buildTotalRow('Subtotal:', '\$${subtotal.toStringAsFixed(2)}'),
                _buildTotalRow('Tax:', '\$${order.taxPrice.toStringAsFixed(2)}'),
                _buildTotalRow('Shipping:', '\$${order.shippingPrice.toStringAsFixed(2)}'),
                pw.SizedBox(height: 8),
                _buildTotalRow(
                  'Total:', 
                  '\$${order.totalPrice.toStringAsFixed(2)}',
                  isTotal: true,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Build individual total row
  pw.Widget _buildTotalRow(String label, String amount, {bool isTotal = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Container(
            width: 100,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: isTotal ? 14 : 12,
              ),
              textAlign: pw.TextAlign.right,
            ),
          ),
          pw.SizedBox(width: 16),
          pw.Container(
            width: 80,
            child: pw.Text(
              amount,
              style: pw.TextStyle(
                fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: isTotal ? 14 : 12,
              ),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  /// Build payment information
  pw.Widget _buildPaymentInfo(OrderModel order) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Payment Information',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 14,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Payment Method: ${order.paymentMethod}',
          style: const pw.TextStyle(fontSize: 12),
        ),
        pw.Text(
          'Payment Status: ${order.isPaid ? "Paid" : "Pending"}',
          style: const pw.TextStyle(fontSize: 12),
        ),
        if (order.paymentResult != null && order.paymentResult!.id.isNotEmpty)
          pw.Text(
            'Transaction ID: ${order.paymentResult!.id}',
            style: const pw.TextStyle(fontSize: 12),
          ),
      ],
    );
  }

  /// Build invoice footer
  pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(),
        pw.Center(
          child: pw.Text(
            'Thank you for your business!',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 16,
              color: PdfColors.blue800,
            ),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Center(
          child: pw.Text(
            'For questions about this invoice, please contact us at $_companyEmail',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
      ],
    );
  }
}