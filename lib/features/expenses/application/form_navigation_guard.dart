import 'package:flutter_riverpod/flutter_riverpod.dart';

final expenseFormGuardProvider =
    NotifierProvider<ExpenseFormGuard, Future<bool> Function()?>(
      ExpenseFormGuard.new,
    );

class ExpenseFormGuard extends Notifier<Future<bool> Function()?> {
  @override
  Future<bool> Function()? build() => null;
  void register(Future<bool> Function() guard) => state = guard;
}
