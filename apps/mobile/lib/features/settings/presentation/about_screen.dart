import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.about)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l10n.appTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(l10n.aboutBody, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          SectionTitle(l10n.disclaimerTitle),
          InfoBanner(
            icon: Icons.health_and_safety_outlined,
            message: l10n.wellnessDisclaimer,
          ),
        ],
      ),
    );
  }
}
