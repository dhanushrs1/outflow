import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/foundation_components.dart';

class DashboardEmptyHistory extends StatelessWidget {
  const DashboardEmptyHistory({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Start with your first expense',
        message: 'A small entry is the start of a clearer spending picture. No expenses are recorded yet.',
      ),
      const SizedBox(height: AppSpacing.md),
      PrimaryButton(
        label: 'Record your first expense',
        onPressed: () => context.go(AppRoutes.addExpense),
      ),
    ],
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
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
    child: ErrorState(
      message: 'Could not reach your expenses. Check your internet connection and try again.',
      onRetry: onRetry,
    ),
  );
}
