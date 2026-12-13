import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/foundation_components.dart';

class DashboardEmptyHistory extends StatelessWidget {
  const DashboardEmptyHistory({super.key});
  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.receipt_long_outlined,
    svgAsset: 'assets/svg/empty_no_expenses.svg',
    title: 'No expenses yet',
    message: 'Start your journey by adding your first expense.',
    action: PrimaryButton(
      label: 'Add Expense',
      icon: Icons.add_rounded,
      onPressed: () => context.go(AppRoutes.addExpense),
    ),
  );
}

class DashboardLoading extends StatelessWidget {
  const DashboardLoading({super.key});
  @override
  Widget build(BuildContext context) =>
      const LoadingState(message: 'Loading your dashboard…');
}

class DashboardError extends StatelessWidget {
  const DashboardError({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
    child: ErrorState(
      message: 'Please check your internet connection and try again.',
      onRetry: onRetry,
    ),
  );
}
