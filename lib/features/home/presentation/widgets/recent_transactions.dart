import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/presentation/widgets/expense_transaction_row.dart';

class RecentTransactions extends StatelessWidget {
  const RecentTransactions({
    super.key,
    required this.expenses,
    required this.today,
  });
  final List<Expense> expenses;
  final DateTime today;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          const SectionHeading(title: 'Recent transactions'),
          TextButton(
            onPressed: () => context.go(AppRoutes.history),
            child: Text(
              'View all',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      for (var i = 0; i < expenses.length; i++) ...[
        if (i > 0)
          Divider(
            height: AppSpacing.md,
            color: Theme.of(context).colorScheme.outline,
          ),
        ExpenseTransactionRow(
          expense: expenses[i],
          today: today,
          onTap: () => context.push('/expense/${expenses[i].id}'),
        ),
      ],
      if (expenses.isEmpty)
        const Text('Your recorded expenses will appear here.'),
    ],
  );
}
