import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/backend/cloud_api.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/profile/data/export_service.dart';
import 'package:outflow/features/profile/domain/csv_export.dart';
import 'package:outflow/features/profile/domain/spending_overview.dart';

import 'cloud_repository_test.dart' show FakeCloud;

class TestSaver implements CsvFileSaver {
  int calls = 0;
  bool saved = true;
  @override
  Future<bool> save(String filename, Uint8List bytes) async {
    calls++;
    return saved;
  }
}

class SwitchingRepository extends DemoExpenseRepository {
  SwitchingRepository(this.api, super.initial);
  final FakeCloud api;
  @override
  Future<ExpenseLedger> load() async {
    api.userId = 'bob';
    return super.load();
  }
}

void main() {
  Expense record(String id, int amount, DateTime day, {String? note}) =>
      Expense(
        id: id,
        userId: 'alice',
        amountPaise: amount,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.cash,
        occurredAt: day,
        createdAt: DateTime.utc(2026, 1, 2, 3),
        updatedAt: DateTime.utc(2026, 1, 3, 4),
        note: note,
      );
  test('CSV is UTF-8, exact decimal INR, escaped multiline text, UTC metadata, and separate zero dates', () {
    final ledger = ExpenseLedger(
      expenses: [
        record(
          'id',
          12345,
          DateTime(2026, 1, 2),
          note: 'Tea, "snacks"\n₹ खर्च',
        ),
      ],
      zeroDays: [DateTime(2026, 1, 1)],
    );
    final csv = utf8.decode(exportExpensesCsv(ledger, 'alice'));
    expect(exportExpensesCsv(ledger, 'alice').take(3), [239, 187, 191]);
    expect(csv, contains('"2026-01-02","123.45","Food & Dining","Cash"'));
    expect(csv, contains('"Tea, ""snacks""\n₹ खर्च"'));
    expect(csv, contains('2026-01-02T03:00:00.000Z'));
    expect(csv.endsWith('\r\n'), isTrue);
    final zero = utf8.decode(exportZeroDaysCsv(ledger, 'alice'));
    expect(zero, contains('"Confirmed zero-spending date"\r\n"2026-01-01"'));
    expect(zero, isNot(contains('Tea')));
    expect(() => exportExpensesCsv(ledger, 'bob'), throwsStateError);
  });
  test('spreadsheet formulas, including whitespace/control prefixes, are neutralized', () {
    for (final value in [
      '=SUM(A1:A2)',
      '+cmd',
      '-1+2',
      '@SUM(A1)',
      '  =1+1',
      '\t=1',
      '\r+1',
      '\n@cmd',
      '\u0000=1',
      '\ufeff=1',
    ]) {
      expect(csvCell(value).startsWith('"\''), isTrue, reason: value);
    }
    expect(csvCell('ordinary text'), '"ordinary text"');
    expect(csvCell('a,b"c'), '"a,b""c"');
  });
  test(
    'lifetime overview counts unique spending days and explicit zero markers',
    () {
      final overview = SpendingOverview(
        ExpenseLedger(
          expenses: [
            record('a', 100, DateTime(2026, 1, 1)),
            record('b', 234, DateTime(2026, 1, 1)),
          ],
          zeroDays: [DateTime(2026, 1, 2)],
        ),
      );
      expect(
        [
          overview.count,
          overview.totalPaise,
          overview.recordedDays,
          overview.zeroDays,
        ],
        [2, 334, 1, 1],
      );
    },
  );
  test('export loads fresh owned data, preserves cancellation, and rejects account changes before saving', () async {
    final ledger = ExpenseLedger(
      expenses: [record('a', 100, DateTime(2026, 1, 1))],
    );
    final api = FakeCloud();
    final saver = TestSaver();
    expect(
      await ExportService(
        DemoExpenseRepository(ledger),
        api,
        saver,
      ).export('alice', zeroDays: false),
      isTrue,
    );
    saver.saved = false;
    expect(
      await ExportService(
        DemoExpenseRepository(ledger),
        api,
        saver,
      ).export('alice', zeroDays: true),
      isFalse,
    );
    await expectLater(
      ExportService(
        SwitchingRepository(api, ledger),
        api,
        saver,
      ).export('alice', zeroDays: false),
      throwsA(isA<CloudFailure>()),
    );
    expect(saver.calls, 2);
  });
}
