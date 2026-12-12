import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/foundation_components.dart';

const privacyInformation =
    'Expenses are entered manually. Outflow does not read SMS messages, connect to bank accounts, or automatically detect transactions.\n\n'
    'When signed in, expenses, zero-spending dates, and profile name/image information are stored in Supabase. Google provides authentication; email remains in Supabase Auth.\n\n'
    'The authentication session is saved using device secure storage. Appearance and account-specific expense defaults are stored locally as non-sensitive preferences. Expense records are not saved in a permanent local database or queued offline.\n\n'
    'You can export your own records to UTF-8 CSV and choose where to save them. Spreadsheet-sensitive text is escaped. Exported copies are outside Outflow’s control; delete or protect those copies yourself. Temporary export files are removed after the document picker completes or is cancelled under normal operation.\n\n'
    'Delete all expense data removes your cloud expenses and zero-spending markers, while retaining your account/profile. Delete account requires a deployed backend function and recent Google authentication, and removes your Auth user and associated profile/financial rows. Existing exported copies and provider backups are not erased by these actions.\n\n'
    'Development preview does not sign in or use Supabase. Its sample expense records reset on restart. Outflow adds no advertising or analytics tracking.';

class PrivacyInformation extends StatelessWidget {
  const PrivacyInformation({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Data & Privacy')),
    body: const ScreenContainer(
      title: 'Your data',
      description: 'How Outflow handles your information.',
      children: [Text(privacyInformation)],
    ),
  );
}
