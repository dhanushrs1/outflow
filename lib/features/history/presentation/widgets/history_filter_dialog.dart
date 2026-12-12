import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/domain/amount_validation.dart';
import '../../domain/history_query.dart';

Future<ExpenseFilters?> showHistoryFilters(
  BuildContext context,
  ExpenseFilters current,
) => showDialog<ExpenseFilters>(
  context: context,
  builder: (context) => _HistoryFilterDialog(current: current),
);

class _HistoryFilterDialog extends StatefulWidget {
  const _HistoryFilterDialog({required this.current});
  final ExpenseFilters current;
  @override
  State<_HistoryFilterDialog> createState() => _HistoryFilterDialogState();
}

class _HistoryFilterDialogState extends State<_HistoryFilterDialog> {
  late final TextEditingController _minimum;
  late final TextEditingController _maximum;
  ExpenseCategory? _category;
  PaymentMethod? _payment;
  String? _error;
  @override
  void initState() {
    super.initState();
    final current = widget.current;
    _minimum = TextEditingController(
      text: current.minPaise == null ? '' : amountInput(current.minPaise!),
    );
    _maximum = TextEditingController(
      text: current.maxPaise == null ? '' : amountInput(current.maxPaise!),
    );
    _category = current.category;
    _payment = current.payment;
  }

  @override
  void dispose() {
    _minimum.dispose();
    _maximum.dispose();
    super.dispose();
  }

  int? _parse(String value) => parsePaise(value, allowZero: true);
  void _apply() {
    final minValue = _minimum.text.trim().isEmpty
        ? null
        : _parse(_minimum.text);
    final maxValue = _maximum.text.trim().isEmpty
        ? null
        : _parse(_maximum.text);
    if ((_minimum.text.trim().isNotEmpty && minValue == null) ||
        (_maximum.text.trim().isNotEmpty && maxValue == null) ||
        (minValue != null && maxValue != null && minValue > maxValue)) {
      setState(
        () => _error =
            'Enter valid amounts with minimum no greater than maximum.',
      );
      return;
    }
    Navigator.pop(
      context,
      ExpenseFilters(
        category: _category,
        payment: _payment,
        minPaise: minValue,
        maxPaise: maxValue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Filter transactions'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Use the period selector for the date range.'),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<ExpenseCategory>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              const DropdownMenuItem(child: Text('All categories')),
              for (final item in ExpenseCategory.values)
                DropdownMenuItem(value: item, child: Text(item.label)),
            ],
            onChanged: (value) => _category = value,
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<PaymentMethod>(
            initialValue: _payment,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Payment method'),
            items: [
              const DropdownMenuItem(child: Text('All methods')),
              for (final item in PaymentMethod.values)
                DropdownMenuItem(value: item, child: Text(item.label)),
            ],
            onChanged: (value) => _payment = value,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _minimum,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Minimum amount (₹)'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _maximum,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Maximum amount (₹)'),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _apply, child: const Text('Apply filters')),
    ],
  );
}
