import 'expense.dart';

int? parsePaise(String input, {bool allowZero = false}) {
  final value = input.trim();
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  final paise =
      int.parse(parts.first) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  return paise >= (allowZero ? 0 : 1) && paise <= maxExpensePaise
      ? paise
      : null;
}

String? validateAmount(String? value) => parsePaise(value ?? '') == null
    ? 'Enter ₹0.01–₹99,99,999.99 with up to 2 decimal places.'
    : null;
String amountInput(int paise) =>
    '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';
