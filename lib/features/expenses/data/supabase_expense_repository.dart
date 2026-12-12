import 'package:uuid/uuid.dart';

import '../../../core/backend/cloud_api.dart';
import '../domain/expense.dart';
import '../domain/expense_ledger.dart';
import '../domain/expense_repository.dart';

String sqlDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
Expense expenseFromJson(Map<String, dynamic> row, String owner) {
  if (row['user_id'] != owner) {
    throw const CloudFailure('The account changed. Please reload.');
  }
  final date = DateTime.parse(row['expense_date'] as String);
  return Expense(
    id: row['id'] as String,
    userId: owner,
    amountPaise: (row['amount_paise'] as num).toInt(),
    category: ExpenseCategory.values.firstWhere(
      (value) => value.id == row['category'],
    ),
    paymentMethod: PaymentMethod.values.firstWhere(
      (value) => value.id == row['payment_method'],
    ),
    occurredAt: DateTime(date.year, date.month, date.day),
    note: row['note'] as String?,
    createdAt: DateTime.parse(row['created_at'] as String),
    updatedAt: DateTime.parse(row['updated_at'] as String),
  );
}

ExpenseLedger ledgerFromJson(Map<String, dynamic> json, String owner) =>
    ExpenseLedger(
      expenses: (json['expenses'] as List).map(
        (row) => expenseFromJson(Map<String, dynamic>.from(row as Map), owner),
      ),
      zeroDays: (json['zero_days'] as List).map((value) {
        final row = Map<String, dynamic>.from(value as Map);
        if (row['user_id'] != owner) {
          throw const CloudFailure('The account changed. Please reload.');
        }
        return DateTime.parse(row['spending_date'] as String);
      }),
    );

class SupabaseExpenseRepository implements ExpenseRepository {
  SupabaseExpenseRepository(this.api, this.owner);
  final CloudApi api;
  final String owner;
  final _requestIds = Expando<String>();
  void _checkOwner() {
    if (api.userId != owner) {
      throw const CloudFailure('Your session changed. Please sign in again.');
    }
  }

  Future<ExpenseLedger> _call(
    String name,
    Map<String, dynamic> parameters,
  ) async {
    _checkOwner();
    try {
      final response = await api.call(name, parameters);
      _checkOwner();
      return ledgerFromJson(Map<String, dynamic>.from(response as Map), owner);
    } catch (error) {
      throw CloudFailure(cloudErrorMessage(error));
    }
  }

  @override
  Future<ExpenseLedger> load() => _call('outflow_snapshot', {});
  @override
  Future<ExpenseLedger> clearAll() => _call('outflow_clear_expense_data', {});
  Map<String, dynamic> _parameters(
    String id,
    ExpenseDraft draft,
    DateTime now,
    bool create,
  ) => {
    'p_id': id,
    'p_amount_paise': draft.amountPaise,
    'p_category': draft.category.id,
    'p_payment_method': draft.paymentMethod.id,
    'p_expense_date': sqlDate(draft.date),
    'p_note': draft.note,
    'p_create': create,
    'p_utc_offset_minutes': now.timeZoneOffset.inMinutes,
  };
  @override
  Future<ExpenseLedger> create(ExpenseDraft draft, DateTime now) {
    final id = draft.requestId ?? (_requestIds[draft] ??= const Uuid().v4());
    return _call('outflow_save_expense', _parameters(id, draft, now, true));
  }

  @override
  Future<ExpenseLedger> update(String id, ExpenseDraft draft, DateTime now) =>
      _call('outflow_save_expense', _parameters(id, draft, now, false));
  @override
  Future<ExpenseLedger> delete(String id) => _call('outflow_delete_expense', {
    'p_id': id,
    'p_utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
  });
  @override
  Future<ExpenseLedger> markZeroSpendingDay(DateTime date, DateTime now) =>
      _zero(date, now, false);
  @override
  Future<ExpenseLedger> removeZeroSpendingDay(DateTime date, DateTime now) =>
      _zero(date, now, true);
  Future<ExpenseLedger> _zero(DateTime date, DateTime now, bool remove) =>
      _call('outflow_set_zero_day', {
        'p_date': sqlDate(date),
        'p_remove': remove,
        'p_utc_offset_minutes': now.timeZoneOffset.inMinutes,
      });
}
