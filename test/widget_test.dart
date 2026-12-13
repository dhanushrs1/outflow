import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/app/router/app_router.dart';
import 'package:outflow/core/theme/app_theme.dart';
import 'package:outflow/core/theme/tokens.dart';
import 'package:outflow/core/widgets/foundation_components.dart';
import 'package:outflow/core/widgets/outflow_navigation_bar.dart';

void main() {
  testWidgets('all destinations navigate, including the centered add action', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
          appConfigProvider.overrideWithValue(const AppConfig.preview()),
        ],
        child: const OutflowApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Know where it goes.'), findsOneWidget);
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .debugShowCheckedModeBanner,
      isFalse,
    );
    for (final destination in [
      'History',
      'Add expense',
      'Analytics',
      'Profile',
      'Home',
    ]) {
      await tester.tap(find.byTooltip(destination));
      await tester.pumpAndSettle();
      final expected = switch (destination) {
        'Home' => 'Know where it goes.',
        'Add expense' => 'Add Expense',
        _ => destination,
      };
      expect(find.text(expected), findsWidgets);
      expect(tester.takeException(), isNull);
    }
    await tester.ensureVisible(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    expect(find.text('Add Expense'), findsOneWidget);
  });

  testWidgets('tab scroll state survives switching destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
          appConfigProvider.overrideWithValue(const AppConfig.preview()),
        ],
        child: const OutflowApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    final offset = scrollable.position.pixels;
    expect(offset, greaterThan(0));
    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      offset,
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'all foundations fit a narrow screen with large text in ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
              appConfigProvider.overrideWithValue(const AppConfig.preview()),
            ],
            child: const OutflowApp(),
          ),
        );
        await tester.pumpAndSettle();
        final theme = Theme.of(
          tester.element(find.byType(OutflowNavigationBar)),
        );
        expect(theme.brightness, brightness);
        expect(
          theme.scaffoldBackgroundColor,
          brightness == Brightness.dark
              ? AppColors.darkBackground
              : AppColors.lightBackground,
        );
        for (final destination in [
          'History',
          'Add expense',
          'Analytics',
          'Profile',
          'Home',
        ]) {
          await tester.tap(find.byTooltip(destination));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets(
    'router supports direct locations and recovers from unknown routes',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
          appConfigProvider.overrideWithValue(const AppConfig.preview()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(appRouterProvider);
      router.go(AppRoutes.history);
      await tester.pumpAndSettle();
      expect(find.text('History'), findsWidgets);
      router.go('/missing');
      await tester.pumpAndSettle();
      expect(find.text('Page unavailable'), findsOneWidget);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('Know where it goes.'), findsOneWidget);
    },
  );

  testWidgets('navigation exposes selected destination and named add action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(OutflowNavigationBar)).height,
        lessThan(
          tester.view.physicalSize.height / tester.view.devicePixelRatio / 2,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        matchesSemantics(
          label: 'Home',
          isButton: true,
          hasTapAction: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      expect(
        find.descendant(
          of: find.byType(OutflowNavigationBar),
          matching: find.bySemanticsLabel('Add expense'),
        ),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('shared actions support disabled and retry behavior', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              const PrimaryButton(label: 'Unavailable', onPressed: null),
              ErrorState(
                message: 'Unable to load expenses.',
                onRetry: () => retries++,
              ),
              const EmptyState(
                icon: Icons.receipt_outlined,
                title: 'No records',
                message: 'Record an expense to begin.',
              ),
            ],
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Unavailable'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
    expect(find.text('No records'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: const LoadingState(message: 'Loading expenses…')),
      ),
    );
    expect(find.byType(SkeletonDashboard), findsOneWidget);
    expect(
      tester.widget<LoadingState>(find.byType(LoadingState)).message,
      'Loading expenses…',
    );
  });
}
