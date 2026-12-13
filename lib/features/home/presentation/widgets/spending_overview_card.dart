import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../expenses/domain/expense_ledger.dart';
import '../../domain/dashboard_summary.dart';

class SpendingOverviewCard extends StatelessWidget {
  const SpendingOverviewCard({super.key, required this.summary});
  final DashboardSummary summary;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = summary.today;
    final status = switch (day.status) {
      DailySpendingStatus.recorded =>
        '${day.count} ${day.count == 1 ? 'transaction' : 'transactions'}',
      DailySpendingStatus.confirmedZero => 'Confirmed ₹0 today',
      _ => 'Unrecorded today',
    };
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [DashboardTokens.hero, DashboardTokens.heroSecondary],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: SvgPicture.asset(
                'assets/svg/hero_wave.svg',
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: DefaultTextStyle(
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: DashboardTokens.onHero,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's spending",
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: DashboardTokens.heroMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.short,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatRupees(day.totalPaise),
                          key: ValueKey(day.totalPaise),
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: DashboardTokens.onHero,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            status,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: DashboardTokens.heroMuted,
                            ),
                          ),
                        ),
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.go(AppRoutes.history),
                            child: const SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: DashboardTokens.hero,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
