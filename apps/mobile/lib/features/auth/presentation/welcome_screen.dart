import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 48,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        Icons.eco_rounded,
                        size: 40,
                        color: scheme.onPrimaryContainer,
                        semanticLabel: l10n.appTitle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(l10n.welcomeTitle, style: theme.textTheme.displaySmall),
                  const SizedBox(height: 16),
                  Text(
                    l10n.welcomeSubtitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 48),
                  FilledButton(
                    key: const Key('welcomeRegister'),
                    onPressed: () => context.push('/register'),
                    child: Text(l10n.welcomeCreateAccount),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('welcomeLogin'),
                    onPressed: () => context.push('/login'),
                    child: Text(l10n.welcomeLogin),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    l10n.wellnessDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
