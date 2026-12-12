import '../../expenses/domain/expense.dart';
import '../../history/domain/heatmap_calendar.dart';

enum AppAppearance {
  system('System default'),
  light('Light mode'),
  dark('Dark mode');

  const AppAppearance(this.label);
  final String label;
}

class ExpensePreferences {
  const ExpensePreferences({
    this.payment,
    this.category,
    this.thresholds = spendingThresholds,
  });
  final PaymentMethod? payment;
  final ExpenseCategory? category;
  final SpendingThresholds thresholds;

  Map<String, dynamic> toJson() => {
    'payment': payment?.id,
    'category': category?.id,
    'thresholds': [
      thresholds.level1Max,
      thresholds.level2Max,
      thresholds.level3Max,
    ],
  };
  factory ExpensePreferences.fromJson(Map<String, dynamic> json) {
    final values = json['thresholds'];
    final thresholds =
        values is List && values.length == 3 && values.every((v) => v is int)
        ? SpendingThresholds(
            level1Max: values[0] as int,
            level2Max: values[1] as int,
            level3Max: values[2] as int,
          )
        : spendingThresholds;
    if (!thresholds.isValid) {
      throw const FormatException('Invalid spending thresholds');
    }
    return ExpensePreferences(
      payment: PaymentMethod.values
          .where((v) => v.id == json['payment'])
          .firstOrNull,
      category: ExpenseCategory.values
          .where((v) => v.id == json['category'])
          .firstOrNull,
      thresholds: thresholds,
    );
  }
}
