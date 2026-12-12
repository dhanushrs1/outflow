import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/backend/cloud_api.dart';
import 'package:outflow/features/expenses/data/supabase_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/profile/data/profile_repository.dart';
import 'package:outflow/features/authentication/domain/auth_gateway.dart';

class FakeCloud implements CloudApi {
  @override
  String? userId = 'alice';
  final calls = <(String, Map<String, dynamic>)>[];
  Object? failure;
  Completer<dynamic>? pending;
  dynamic response = <String, dynamic>{'expenses': [], 'zero_days': []};
  @override
  Future<dynamic> call(String function, Map<String, dynamic> parameters) async {
    calls.add((function, parameters));
    if (failure != null) throw failure!;
    return pending == null ? response : pending!.future;
  }
}

Map<String, dynamic> expenseRow({String owner = 'alice'}) => {
  'id': 'expense-id',
  'user_id': owner,
  'amount_paise': 12345,
  'category': 'personal_care',
  'payment_method': 'bank_transfer',
  'expense_date': '2026-01-31',
  'note': 'Monthly supplies',
  'created_at': '2026-01-31T18:30:00Z',
  'updated_at': '2026-02-01T00:00:00Z',
};

void main() {
  final now = DateTime(2026, 2, 1);
  ExpenseDraft draft({String? requestId}) => ExpenseDraft(
    amountPaise: 12345,
    category: ExpenseCategory.personalCare,
    paymentMethod: PaymentMethod.bankTransfer,
    date: DateTime(2026, 1, 31),
    note: '  Monthly supplies  ',
    requestId: requestId,
  );

  test('serialization preserves exact paise, local calendar dates and UTC metadata', () {
    final ledger = ledgerFromJson({
      'expenses': [expenseRow()],
      'zero_days': [
        {'user_id': 'alice', 'spending_date': '2026-01-30'},
      ],
    }, 'alice');
    final expense = ledger.expenses.single;
    expect(expense.amountPaise, 12345);
    expect(expense.category, ExpenseCategory.personalCare);
    expect(expense.paymentMethod, PaymentMethod.bankTransfer);
    expect(expense.occurredAt, DateTime(2026, 1, 31));
    expect(expense.createdAt.isUtc, isTrue);
    expect(ledger.zeroDays, contains(DateTime(2026, 1, 30)));
    expect(
      () => expenseFromJson(expenseRow(owner: 'bob'), 'alice'),
      throwsA(isA<CloudFailure>()),
    );
    expect(
      () => ledgerFromJson({
        'expenses': [],
        'zero_days': [
          {'user_id': 'bob', 'spending_date': '2026-01-30'},
        ],
      }, 'alice'),
      throwsA(isA<CloudFailure>()),
    );
  });

  test('CRUD and zero-day operations use transactional RPCs and stable IDs on retries', () async {
    final api = FakeCloud();
    final repository = SupabaseExpenseRepository(api, 'alice');
    expect((await repository.load()).expenses, isEmpty);
    api.failure = Exception('offline');
    await expectLater(
      repository.create(draft(requestId: 'stable-id'), now),
      throwsA(isA<CloudFailure>()),
    );
    api.failure = null;
    await repository.create(draft(requestId: 'stable-id'), now);
    expect(api.calls[1].$2['p_id'], api.calls[2].$2['p_id']);
    expect(api.calls.last.$2, containsPair('p_amount_paise', 12345));
    expect(api.calls.last.$2, containsPair('p_expense_date', '2026-01-31'));
    expect(api.calls.last.$2, containsPair('p_note', 'Monthly supplies'));
    expect(api.calls.last.$2.containsKey('user_id'), isFalse);
    final sameDraft = draft();
    await repository.create(sameDraft, now);
    final generated = api.calls.last.$2['p_id'];
    await repository.create(sameDraft, now);
    expect(api.calls.last.$2['p_id'], generated);
    await repository.update('existing', draft(), now);
    expect(api.calls.last.$2['p_create'], isFalse);
    expect(api.calls.last.$2['p_id'], 'existing');
    await repository.delete('existing');
    expect(api.calls.last.$1, 'outflow_delete_expense');
    await repository.markZeroSpendingDay(now, now);
    expect(api.calls.last.$1, 'outflow_set_zero_day');
    expect(api.calls.last.$2['p_remove'], isFalse);
    await repository.removeZeroSpendingDay(now, now);
    expect(api.calls.last.$2['p_remove'], isTrue);
  });

  test(
    'late responses and subsequent calls cannot cross account boundaries',
    () async {
      final api = FakeCloud()..pending = Completer<dynamic>();
      final repository = SupabaseExpenseRepository(api, 'alice');
      final pending = repository.load();
      final rejected = expectLater(pending, throwsA(isA<CloudFailure>()));
      api.userId = 'bob';
      api.pending!.complete({
        'expenses': [expenseRow()],
        'zero_days': [],
      });
      await rejected;
      await expectLater(
        repository.delete('expense-id'),
        throwsA(isA<CloudFailure>()),
      );
      expect(api.calls, hasLength(1));
    },
  );

  test('profile initialization retains email only in auth and checks response ownership', () async {
    final api = FakeCloud()
      ..response = {'id': 'alice', 'display_name': 'Alice', 'avatar_url': null};
    final repository = SupabaseProfileRepository(api);
    const identity = UserIdentity(
      id: 'alice',
      email: 'alice@example.test',
      displayName: 'Alice',
    );
    expect((await repository.fetch(identity)).email, identity.email);
    expect(api.calls.single.$2.containsKey('email'), isFalse);
    api.response = {'id': 'bob', 'display_name': 'Bob', 'avatar_url': null};
    await expectLater(repository.fetch(identity), throwsA(isA<CloudFailure>()));
  });
}
