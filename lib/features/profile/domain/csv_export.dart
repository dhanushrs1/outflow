import 'dart:convert';
import 'dart:typed_data';

import '../../expenses/domain/expense.dart';
import '../../expenses/domain/expense_ledger.dart';

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String csvCell(String value) {
  // Leading whitespace/control characters must not hide a spreadsheet formula.
  final probe = value.replaceFirst(
    RegExp(r'^[\s\u0000-\u0020\u007f\u00a0\ufeff]+'),
    '',
  );
  final safe =
      RegExp(r'^[=+@\-]').hasMatch(probe) ||
          RegExp(r'^[\t\r\n]').hasMatch(value)
      ? "'$value"
      : value;
  return '"${safe.replaceAll('"', '""')}"';
}

Uint8List _encode(List<List<String>> rows) => Uint8List.fromList(
  utf8.encode(
    '\ufeff${rows.map((row) => row.map(csvCell).join(',')).join('\r\n')}\r\n',
  ),
);

void _checkOwner(ExpenseLedger ledger, String owner) {
  if (ledger.expenses.any((e) => e.userId != owner)) {
    throw StateError('Export ownership mismatch');
  }
}

Uint8List exportExpensesCsv(ExpenseLedger ledger, String owner) {
  _checkOwner(ledger, owner);
  final rows = [...ledger.expenses]..sort(compareExpenses);
  return _encode([
    [
      'Expense ID',
      'Expense date',
      'Amount (INR)',
      'Category',
      'Payment method',
      'Note',
      'Created timestamp',
      'Updated timestamp',
    ],
    for (final e in rows)
      [
        e.id,
        _date(e.occurredAt),
        '${e.amountPaise ~/ 100}.${(e.amountPaise % 100).toString().padLeft(2, '0')}',
        e.category.label,
        e.paymentMethod.label,
        e.note ?? '',
        e.createdAt.toUtc().toIso8601String(),
        e.updatedAt.toUtc().toIso8601String(),
      ],
  ]);
}

Uint8List exportZeroDaysCsv(ExpenseLedger ledger, String owner) {
  _checkOwner(ledger, owner);
  final dates = [...ledger.zeroDays]..sort();
  return _encode([
    ['Confirmed zero-spending date'],
    for (final day in dates) [_date(day)],
  ]);
}
