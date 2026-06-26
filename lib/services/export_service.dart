import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';

/// Handles exporting transactions to PDF and Excel
class ExportService {
  /// Export transactions to PDF and share
  static Future<void> exportToPDF({
    required List<Transaction> transactions,
    required String currency,
    required String userName,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd MMM yyyy');
    final currencyFormat = NumberFormat.currency(symbol: currency);

    // Calculate totals
    final totalIncome = transactions
        .where((t) => t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpenses = transactions
        .where((t) => t.isExpense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final balance = totalIncome - totalExpenses;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Smart Expense Tracker',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#6366F1'),
                    ),
                  ),
                  pw.Text(
                    'Expense Report',
                    style: const pw.TextStyle(
                      fontSize: 14,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Generated: ${dateFormat.format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(),
          pw.SizedBox(height: 8),

          // Period and user info
          pw.Text('User: $userName',
              style: const pw.TextStyle(fontSize: 12)),
          pw.Text(
            'Period: ${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.SizedBox(height: 16),

          // Summary cards
          pw.Row(
            children: [
              _buildSummaryBox('Total Income', currencyFormat.format(totalIncome),
                  PdfColor.fromHex('#10B981')),
              pw.SizedBox(width: 8),
              _buildSummaryBox('Total Expenses',
                  currencyFormat.format(totalExpenses),
                  PdfColor.fromHex('#EF4444')),
              pw.SizedBox(width: 8),
              _buildSummaryBox(
                'Net Balance',
                currencyFormat.format(balance),
                balance >= 0
                    ? PdfColor.fromHex('#6366F1')
                    : PdfColor.fromHex('#EF4444'),
              ),
            ],
          ),
          pw.SizedBox(height: 24),

          // Transactions table
          pw.Text('Transactions',
              style: pw.TextStyle(
                  fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1),
              4: const pw.FlexColumnWidth(2),
            },
            children: [
              // Header row
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F1F5F9'),
                ),
                children: [
                  _tableCell('Date', isHeader: true),
                  _tableCell('Category', isHeader: true),
                  _tableCell('Amount', isHeader: true),
                  _tableCell('Type', isHeader: true),
                  _tableCell('Note', isHeader: true),
                ],
              ),
              // Data rows
              ...transactions.map((tx) => pw.TableRow(
                    children: [
                      _tableCell(dateFormat.format(tx.date)),
                      _tableCell(tx.categoryName),
                      _tableCell(currencyFormat.format(tx.amount)),
                      _tableCell(tx.isIncome ? 'Income' : 'Expense'),
                      _tableCell(tx.note ?? '-'),
                    ],
                  )),
            ],
          ),
        ],
      ),
    );

    // Save and share
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/expense_report.pdf');
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)], text: 'Expense Report');
  }

  /// Export transactions to Excel and share
  static Future<void> exportToExcel({
    required List<Transaction> transactions,
    required String currency,
    required String userName,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Transactions'];
    final dateFormat = DateFormat('dd/MM/yyyy');

    // Header row with styling
    final headers = [
      'Date',
      'Category',
      'Type',
      'Amount ($currency)',
      'Note',
      'Recurring',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#6366F1'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    // Data rows
    for (int i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final row = i + 1;

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue(dateFormat.format(tx.date));
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = TextCellValue(tx.categoryName);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          .value = TextCellValue(tx.isIncome ? 'Income' : 'Expense');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          .value = DoubleCellValue(tx.amount);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          .value = TextCellValue(tx.note ?? '');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
          .value = TextCellValue(tx.recurringFrequency.name);
    }

    // Summary sheet
    final summarySheet = excel['Summary'];
    final totalIncome = transactions
        .where((t) => t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpenses = transactions
        .where((t) => t.isExpense)
        .fold(0.0, (sum, t) => sum + t.amount);

    summarySheet.cell(CellIndex.indexByString('A1')).value =
        TextCellValue('Report Summary');
    summarySheet.cell(CellIndex.indexByString('A2')).value =
        TextCellValue('User: $userName');
    summarySheet.cell(CellIndex.indexByString('A3')).value =
        TextCellValue('Total Income');
    summarySheet.cell(CellIndex.indexByString('B3')).value =
        DoubleCellValue(totalIncome);
    summarySheet.cell(CellIndex.indexByString('A4')).value =
        TextCellValue('Total Expenses');
    summarySheet.cell(CellIndex.indexByString('B4')).value =
        DoubleCellValue(totalExpenses);
    summarySheet.cell(CellIndex.indexByString('A5')).value =
        TextCellValue('Net Balance');
    summarySheet.cell(CellIndex.indexByString('B5')).value =
        DoubleCellValue(totalIncome - totalExpenses);

    // Save and share
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/expense_report.xlsx');
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)],
          text: 'Expense Report - Excel');
    }
  }

  // Helper widgets for PDF
  static pw.Widget _buildSummaryBox(
      String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                    fontSize: 10, color: PdfColors.grey600)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
