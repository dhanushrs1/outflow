import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../domain/expense.dart';

IconData categoryIcon(ExpenseCategory category) => switch (category) {
  ExpenseCategory.food => Icons.restaurant_outlined,
  ExpenseCategory.transport => Icons.directions_bus_outlined,
  ExpenseCategory.shopping => Icons.shopping_bag_outlined,
  ExpenseCategory.groceries => Icons.local_grocery_store_outlined,
  ExpenseCategory.entertainment => Icons.movie_outlined,
  ExpenseCategory.bills => Icons.bolt_outlined,
  ExpenseCategory.health => Icons.favorite_border_rounded,
  ExpenseCategory.education => Icons.school_outlined,
  ExpenseCategory.travel => Icons.flight_outlined,
  ExpenseCategory.personalCare => Icons.spa_outlined,
  ExpenseCategory.other => Icons.more_horiz_rounded,
};

Color categoryColor(ExpenseCategory category, Brightness brightness) {
  final index = ExpenseCategory.values.indexOf(category);
  return (brightness == Brightness.dark
      ? CategoryTokens.dark
      : CategoryTokens.light)[index];
}

IconData paymentIcon(PaymentMethod method) => switch (method) {
  PaymentMethod.upi => Icons.qr_code_rounded,
  PaymentMethod.cash => Icons.payments_outlined,
  PaymentMethod.debitCard ||
  PaymentMethod.creditCard => Icons.credit_card_outlined,
  PaymentMethod.bankTransfer => Icons.account_balance_outlined,
  PaymentMethod.other => Icons.more_horiz_rounded,
};
