import '../../../core/config/app_config.dart';
import '../../profile/application/preference_providers.dart';

import 'package:uuid/uuid.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/foundation_components.dart';
import '../application/expense_providers.dart';
import '../application/form_navigation_guard.dart';
import '../domain/amount_validation.dart';
import '../domain/expense.dart';
import '../domain/expense_ledger.dart';
import 'widgets/expense_selections.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key, this.initialDate, this.expenseId});
  final DateTime? initialDate;
  final String? expenseId;
  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  String _requestId = const Uuid().v4();
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory? _category;
  PaymentMethod? _payment;
  late DateTime _date;
  Expense? _original;
  bool _initialized = false;
  bool _dirty = false;
  bool _saving = false;
  bool _selectionErrors = false;
  bool _confirmingLeave = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _date = calendarDate(widget.initialDate ?? ref.read(appNowProvider));
    if (widget.expenseId == null) _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.expenseId == null) {
        ref.read(expenseFormGuardProvider.notifier).register(_mayLeave);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AddExpenseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != oldWidget.initialDate &&
        widget.initialDate != null &&
        !_dirty) {
      _date = calendarDate(widget.initialDate!);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _reset() {
    _requestId = const Uuid().v4();
    _amount.clear();
    _note.clear();
    _category = null;
    _payment = null;
    _date = calendarDate(ref.read(appNowProvider));
    _dirty = false;
    _selectionErrors = false;
    _saveError = null;
    _form.currentState?.reset();
  }

  Future<bool> _mayLeave() async {
    if (!mounted) return true;
    if (_saving || _confirmingLeave) return false;
    if (!_dirty) return true;
    _confirmingLeave = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: const Text('Your changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    _confirmingLeave = false;
    if (discard == true && mounted) setState(_reset);
    return discard == true;
  }

  Future<void> _close() async {
    if (!await _mayLeave() || !mounted) return;
    if (widget.expenseId != null && context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _selectionErrors = true;
      _saveError = null;
    });
    if (!_form.currentState!.validate() ||
        _category == null ||
        _payment == null) {
      return;
    }
    ref.invalidate(appNowProvider);
    if (_date.isAfter(calendarDate(ref.read(appNowProvider)))) {
      setState(() => _saveError = 'Choose today or a previous date.');
      return;
    }
    setState(() => _saving = true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final draft = ExpenseDraft(
        amountPaise: parsePaise(_amount.text)!,
        category: _category!,
        paymentMethod: _payment!,
        date: _date,
        note: _note.text,
        requestId: _requestId,
      );
      final controller = ref.read(expenseLedgerProvider.notifier);
      if (_original == null) {
        await controller.create(draft);
      } else {
        await controller.updateExpense(_original!.id, draft);
      }
      if (!mounted) return;
      final editing = widget.expenseId != null;
      setState(() {
        _saving = false;
        _reset();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            editing
                ? (ref.read(appConfigProvider).preview
                      ? 'Expense updated · In-memory demo'
                      : 'Expense updated')
                : (ref.read(appConfigProvider).preview
                      ? 'Expense saved · In-memory demo'
                      : 'Expense saved'),
          ),
        ),
      );
      if (editing && context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = 'Could not confirm this save. Check your internet connection and retry. Your changes are still here.';
        });
      }
    }
  }

  void _addQuickAmount(int rupees) {
    final current = parsePaise(_amount.text) ?? 0;
    final next = current + rupees * 100;
    if (next > maxExpensePaise) return;
    setState(() {
      _amount.text = amountInput(next);
      _dirty = true;
    });
  }

  Future<void> _pickDate() async {
    final today = calendarDate(ref.read(appNowProvider));
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (date != null && mounted) {
      setState(() {
        _date = calendarDate(date);
        _dirty = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(expensePreferencesProvider).value;
    if (widget.expenseId == null && !_dirty && !_saving) {
      _category = preferences.category;
      _payment = preferences.payment;
    }
    final ledger = ref.watch(expenseLedgerProvider);
    if (!ledger.hasValue) {
      return Scaffold(
        body: ledger.hasError
            ? ErrorState(
                message: 'Could not load expenses.',
                onRetry: () => ref.invalidate(expenseLedgerProvider),
              )
            : const LoadingState(),
      );
    }
    if (!_initialized && ledger.hasValue) {
      _original = ledger.requireValue.expenses
          .where((expense) => expense.id == widget.expenseId)
          .firstOrNull;
      if (_original != null) {
        final expense = _original!;
        _amount.text = amountInput(expense.amountPaise);
        _note.text = expense.note ?? '';
        _category = expense.category;
        _payment = expense.paymentMethod;
        _date = calendarDate(expense.occurredAt);
      }
      _initialized = true;
    }
    if (widget.expenseId != null && !_initialized) {
      return const Scaffold(body: LoadingState());
    }
    if (widget.expenseId != null && _original == null) {
      return Scaffold(
        body: ScreenContainer(
          title: 'Expense unavailable',
          description: 'This expense could not be found.',
          children: [
            SecondaryButton(label: 'Close', onPressed: () => context.pop()),
          ],
        ),
      );
    }
    final theme = Theme.of(context);
    final zeroConflict = ledger.value?.zeroDays.contains(_date) ?? false;
    final content = PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: ScreenContainer(
        title: widget.expenseId == null ? 'Add Expense' : 'Edit Expense',
        description: ref.watch(appConfigProvider).preview
            ? 'In-memory demo · Changes reset on restart.'
            : null,
        leading: IconButton(
          tooltip: 'Close expense form',
          onPressed: _saving ? null : _close,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        children: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(title: 'Amount'),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _amount,
                  key: const ValueKey('expense-amount'),
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: 'Amount in rupees',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text(
                        '₹',
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: AppSpacing.xxl,
                    ),
                    hintText: '0.00',
                    helperText: 'Up to ₹99,99,999.99',
                    errorMaxLines: 3,
                  ),
                  style: theme.textTheme.displaySmall,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  validator: validateAmount,
                  onChanged: (_) => setState(() => _dirty = true),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final quick in [100, 250, 500])
                      ActionChip(
                        label: Text('+ ₹$quick'),
                        onPressed: _saving
                            ? null
                            : () => _addQuickAmount(quick),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeading(title: 'Category'),
                const SizedBox(height: AppSpacing.sm),
                IgnorePointer(
                  ignoring: _saving,
                  child: ExpenseCategoryPicker(
                    value: _category,
                    onChanged: (value) => setState(() {
                      _category = value;
                      _dirty = true;
                    }),
                  ),
                ),
                if (_selectionErrors && _category == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'Choose a category.',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeading(title: 'Payment Method'),
                const SizedBox(height: AppSpacing.sm),
                IgnorePointer(
                  ignoring: _saving,
                  child: PaymentMethodPicker(
                    value: _payment,
                    onChanged: (value) => setState(() {
                      _payment = value;
                      _dirty = true;
                    }),
                  ),
                ),
                if (_selectionErrors && _payment == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'Choose a payment method.',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Material(
                  color: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.control,
                    side: BorderSide(color: theme.colorScheme.outline),
                  ),
                  child: InkWell(
                    borderRadius: AppRadius.control,
                    onTap: _saving ? null : _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              formatDate(_date),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (zeroConflict) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'This date is marked as zero spending. Saving an expense will remove that marker.',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _note,
                  key: const ValueKey('expense-note'),
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'What was this expense for?',
                  ),
                  minLines: 2,
                  maxLines: 4,
                  maxLength: maxNoteLength,
                  validator: (value) =>
                      (value?.trim().length ?? 0) > maxNoteLength
                      ? 'Keep the note within 280 characters.'
                      : null,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() => _dirty = true),
                ),
                if (_saveError != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _saveError!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: _saving
                        ? 'Saving…'
                        : widget.expenseId == null
                        ? 'Save Expense'
                        : 'Save Changes',
                    icon: _saving ? null : Icons.arrow_forward_rounded,
                    onPressed: _saving || !ledger.hasValue ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return widget.expenseId == null ? content : Scaffold(body: content);
  }
}
