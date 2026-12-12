import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/tokens.dart';
import '../../../expenses/domain/amount_validation.dart';
import '../../../history/domain/heatmap_calendar.dart';

Future<String?> chooseSetting(
  BuildContext context,
  String title,
  String current,
  Map<String, String> options,
) => showDialog<String>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      for (final option in options.entries)
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, option.key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(child: Text(option.value)),
                if (option.key == current) const Icon(Icons.check),
              ],
            ),
          ),
        ),
    ],
  ),
);

Future<bool> confirmAccountAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String? phrase,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _Confirmation(
        title: title,
        message: message,
        action: action,
        phrase: phrase,
      ),
    ) ??
    false;

class _Confirmation extends StatefulWidget {
  const _Confirmation({
    required this.title,
    required this.message,
    required this.action,
    this.phrase,
  });
  final String title, message, action;
  final String? phrase;
  @override
  State<_Confirmation> createState() => _ConfirmationState();
}

class _ConfirmationState extends State<_Confirmation> {
  String _confirmation = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          if (widget.phrase != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Type ${widget.phrase} to continue.'),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (text) => setState(() => _confirmation = text),
              decoration: const InputDecoration(labelText: 'Confirmation'),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: widget.phrase != null && _confirmation != widget.phrase
            ? null
            : () => Navigator.pop(context, true),
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        child: Text(widget.action),
      ),
    ],
  );
}

class ThresholdDialog extends StatefulWidget {
  const ThresholdDialog({super.key, required this.current});
  final SpendingThresholds current;
  @override
  State<ThresholdDialog> createState() => _ThresholdDialogState();
}

class _ThresholdDialogState extends State<ThresholdDialog> {
  late final _fields = [
    widget.current.level1Max,
    widget.current.level2Max,
    widget.current.level3Max,
  ].map((value) => TextEditingController(text: amountInput(value))).toList();
  String? _error;
  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  void _save() {
    final values = _fields.map((field) => parsePaise(field.text)).toList();
    if (values.any((v) => v == null)) {
      setState(
        () => _error =
            'Enter three positive rupee amounts with up to two decimal places.',
      );
      return;
    }
    final thresholds = SpendingThresholds(
      level1Max: values[0]!,
      level2Max: values[1]!,
      level3Max: values[2]!,
    );
    if (!thresholds.isValid) {
      setState(
        () => _error = 'Each amount must be greater than the previous amount.',
      );
      return;
    }
    Navigator.pop(context, thresholds);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Heatmap thresholds'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Upper limits for the first three spending levels. Larger daily totals use the fourth level. Currency: INR.',
          ),
          for (var index = 0; index < _fields.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: TextField(
                controller: _fields[index],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Level ${index + 1} upper limit',
                  prefixText: '₹ ',
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _save, child: const Text('Save thresholds')),
    ],
  );
}
