import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_expense_repository.dart';
import '../domain/expense.dart';
import '../domain/expense_ledger.dart';
import '../domain/expense_repository.dart';
import '../../../core/config/app_config.dart';
import '../../../core/backend/cloud_api.dart';
import '../../authentication/application/auth_providers.dart';
import '../data/supabase_expense_repository.dart';

final appNowProvider = Provider<DateTime>((ref) {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return DateTime.now();
});
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  if (ref.watch(appConfigProvider).preview) {
    return DemoExpenseRepository.seeded(ref.read(appNowProvider));
  }
  final owner = ref.watch(authSessionProvider.select((view) => view.user?.id));
  if (owner == null) throw const CloudFailure('Sign in to access expenses.');
  return SupabaseExpenseRepository(ref.watch(cloudApiProvider), owner);
});
final expenseLedgerProvider =
    AsyncNotifierProvider<ExpenseLedgerController, ExpenseLedger>(
      ExpenseLedgerController.new,
    );

class ExpenseLedgerController extends AsyncNotifier<ExpenseLedger> {
  bool _writing = false;
  int _revision = 0;
  Future<ExpenseLedger>? _initialLoad;
  @override
  Future<ExpenseLedger> build() {
    final loading = ref.watch(expenseRepositoryProvider).load();
    _initialLoad = loading;
    return loading.whenComplete(() {
      if (identical(_initialLoad, loading)) _initialLoad = null;
    });
  }

  Future<void> refresh() async {
    if (_writing) return;
    final initial = _initialLoad;
    if (initial != null) {
      try {
        await initial;
      } catch (_) {}
      return;
    }
    final revision = ++_revision;
    final repository = ref.read(expenseRepositoryProvider);
    state = const AsyncLoading();
    try {
      final ledger = await repository.load();
      if (ref.mounted && revision == _revision) state = AsyncData(ledger);
    } catch (error, stack) {
      if (ref.mounted && revision == _revision) {
        state = AsyncError(error, stack);
      }
    }
  }

  Future<void> _write(
    Future<ExpenseLedger> Function(ExpenseRepository, DateTime) operation,
  ) async {
    if (_initialLoad != null) {
      throw const CloudFailure(
        'Wait for your expenses to finish loading, then try again.',
      );
    }
    if (_writing) {
      throw StateError('Another change is being saved. Please wait.');
    }
    _writing = true;
    ++_revision;
    try {
      ref.invalidate(appNowProvider);
      final ledger = await operation(
        ref.read(expenseRepositoryProvider),
        ref.read(appNowProvider),
      );
      if (ref.mounted) state = AsyncData(ledger);
    } catch (error, stack) {
      if (ref.mounted && state.isLoading) state = AsyncError(error, stack);
      rethrow;
    } finally {
      _writing = false;
    }
  }

  Future<void> create(ExpenseDraft draft) =>
      _write((repository, now) => repository.create(draft, now));
  Future<void> updateExpense(String id, ExpenseDraft draft) =>
      _write((repository, now) => repository.update(id, draft, now));
  Future<void> delete(String id) =>
      _write((repository, now) => repository.delete(id));
  Future<void> clearAll() => _write((repository, now) => repository.clearAll());
  Future<void> confirmZeroToday(DateTime date) => _write((repository, now) {
    if (calendarDate(date) != calendarDate(now)) {
      throw StateError('The date changed. Please try again.');
    }
    return repository.markZeroSpendingDay(date, now);
  });
  Future<void> markZeroDay(DateTime date) =>
      _write((repository, now) => repository.markZeroSpendingDay(date, now));
  Future<void> removeZeroDay(DateTime date) =>
      _write((repository, now) => repository.removeZeroSpendingDay(date, now));
}
