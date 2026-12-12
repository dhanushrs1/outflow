import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../authentication/application/auth_providers.dart';
import '../data/preference_store.dart';
import '../domain/preferences.dart';

export '../domain/preferences.dart';

class PreferenceState<T> {
  const PreferenceState(
    this.value, {
    this.loading = false,
    this.saving = false,
    this.error,
  });
  final T value;
  final bool loading;
  final bool saving;
  final String? error;
}

const appearanceKey = 'outflow.appearance.v1';
String expensePreferenceKey(String owner) =>
    'outflow.expense-preferences.v1.$owner';
final appearanceControllerProvider =
    NotifierProvider<AppearanceController, PreferenceState<AppAppearance>>(
      AppearanceController.new,
    );

class AppearanceController extends Notifier<PreferenceState<AppAppearance>> {
  @override
  PreferenceState<AppAppearance> build() {
    final store = ref.watch(preferenceStoreProvider);
    Future<void>(() async {
      try {
        final value = await store.read(appearanceKey);
        if (ref.mounted) {
          state = PreferenceState(
            AppAppearance.values.where((v) => v.name == value).firstOrNull ??
                AppAppearance.system,
          );
        }
      } catch (_) {
        if (ref.mounted) {
          state = const PreferenceState(
            AppAppearance.system,
            error: 'Could not load appearance. System default is in use.',
          );
        }
      }
    });
    return const PreferenceState(AppAppearance.system, loading: true);
  }

  Future<void> setAppearance(AppAppearance value) async {
    if (state.loading || state.saving) return;
    final previous = state.value;
    state = PreferenceState(value, saving: true);
    try {
      await ref.read(preferenceStoreProvider).write(appearanceKey, value.name);
      if (ref.mounted) state = PreferenceState(value);
    } catch (_) {
      if (ref.mounted) {
        state = PreferenceState(
          previous,
          error: 'Could not save appearance. Please try again.',
        );
      }
    }
  }
}

// Root-owned appearance is injected into each isolated account container.
final appearanceViewProvider = Provider<PreferenceState<AppAppearance>>(
  (ref) => ref.watch(appearanceControllerProvider),
);
final appearanceActionsProvider = Provider<AppearanceController>(
  (ref) => ref.read(appearanceControllerProvider.notifier),
);

final expensePreferencesProvider =
    NotifierProvider<
      ExpensePreferencesController,
      PreferenceState<ExpensePreferences>
    >(ExpensePreferencesController.new);

class ExpensePreferencesController
    extends Notifier<PreferenceState<ExpensePreferences>> {
  late String _key;
  int _generation = 0;
  @override
  PreferenceState<ExpensePreferences> build() {
    final generation = ++_generation;
    final owner = ref.watch(appConfigProvider).preview
        ? 'preview'
        : ref.watch(authViewProvider.select((view) => view.user?.id));
    final key = expensePreferenceKey(owner ?? 'signed-out');
    _key = key;
    final store = ref.watch(preferenceStoreProvider);
    Future<void>(() async {
      try {
        final text = await store.read(key);
        final value = text == null
            ? const ExpensePreferences()
            : ExpensePreferences.fromJson(
                jsonDecode(text) as Map<String, dynamic>,
              );
        if (ref.mounted && generation == _generation) {
          state = PreferenceState(value);
        }
      } catch (_) {
        if (ref.mounted && generation == _generation) {
          state = const PreferenceState(
            ExpensePreferences(),
            error: 'Could not load expense preferences. Defaults are in use.',
          );
        }
      }
    });
    return const PreferenceState(ExpensePreferences(), loading: true);
  }

  Future<void> save(ExpensePreferences value) async {
    if (!value.thresholds.isValid) {
      throw ArgumentError(
        'Thresholds must be positive and strictly increasing.',
      );
    }
    if (state.loading || state.saving) return;
    final generation = _generation;
    final key = _key;
    final previous = state.value;
    state = PreferenceState(value, saving: true);
    try {
      await ref
          .read(preferenceStoreProvider)
          .write(key, jsonEncode(value.toJson()));
      if (ref.mounted && generation == _generation) {
        state = PreferenceState(value);
      }
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = PreferenceState(
          previous,
          error: 'Could not save expense preferences. Please try again.',
        );
      }
    }
  }
}
