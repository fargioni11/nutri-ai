import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/data_export.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccountConfirmTitle),
        content: Text(
          '${l10n.deleteAccountConfirmBody}\n\n${l10n.deleteAccountSubscriptionNote}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const Key('confirmDeleteAccount'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
    } catch (e) {
      if (context.mounted) showMessage(context, failureMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (auth case AuthSignedIn(:final user))
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(
                l10n.signedInAs(user.email),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          SectionTitle(l10n.language),
          _OptionsCard<String?>(
            selected: settings.languageCode,
            options: [
              (null, l10n.languageSystem),
              ('es', l10n.languageSpanish),
              ('en', l10n.languageEnglish),
            ],
            onSelected: controller.setLanguage,
            keyPrefix: 'language',
          ),
          const SizedBox(height: 16),
          SectionTitle(l10n.theme),
          _OptionsCard<ThemeMode>(
            selected: settings.themeMode,
            options: [
              (ThemeMode.system, l10n.themeSystem),
              (ThemeMode.light, l10n.themeLight),
              (ThemeMode.dark, l10n.themeDark),
            ],
            onSelected: controller.setThemeMode,
            keyPrefix: 'theme',
          ),
          const SizedBox(height: 16),
          SectionTitle(l10n.preferences),
          Card(
            child: SwitchListTile(
              key: const Key('hapticsSwitch'),
              value: settings.hapticsEnabled,
              onChanged: controller.setHaptics,
              title: Text(l10n.haptics),
              subtitle: Text(l10n.hapticsHelp),
            ),
          ),
          Card(
            child: ListTile(
              key: const Key('openReminders'),
              leading: const Icon(Icons.notifications_none_rounded),
              title: Text(l10n.reminders),
              subtitle: Text(l10n.remindersHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/reminders'),
            ),
          ),
          Card(
            child: ListTile(
              key: const Key('openHealthImport'),
              leading: const Icon(Icons.health_and_safety_outlined),
              title: Text(l10n.healthImportTitle),
              subtitle: Text(l10n.healthImportHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/health-import'),
            ),
          ),
          Card(
            child: ListTile(
              key: const Key('openSubscription'),
              leading: const Icon(Icons.workspace_premium_outlined),
              title: Text(l10n.subscriptionTitle),
              subtitle: Text(l10n.subscriptionHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/subscription'),
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle(l10n.account),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(l10n.about),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/about'),
                ),
                const Divider(),
                const _ExportDataTile(),
                const Divider(),
                ListTile(
                  key: const Key('logout'),
                  leading: const Icon(Icons.logout_rounded),
                  title: Text(l10n.logout),
                  onTap: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                ),
                const Divider(),
                ListTile(
                  key: const Key('deleteAccount'),
                  leading: Icon(
                    Icons.delete_forever_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    l10n.deleteAccount,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Right of access/portability (ADR-0014): download and hand to the share sheet.
class _ExportDataTile extends ConsumerStatefulWidget {
  const _ExportDataTile();

  @override
  ConsumerState<_ExportDataTile> createState() => _ExportDataTileState();
}

class _ExportDataTileState extends ConsumerState<_ExportDataTile> {
  var _busy = false;

  Future<void> _export() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.exportDataTitle),
        content: Text(l10n.exportDataBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const Key('exportDataConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.exportDataConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final file = await ref.read(dataExportRepositoryProvider).download();
      final shared = await ref.read(exportSharerProvider).share(file);
      if (shared && mounted) showMessage(context, l10n.exportDataDone);
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      key: const Key('exportData'),
      leading: const Icon(Icons.download_rounded),
      title: Text(l10n.exportData),
      subtitle: Text(l10n.exportDataHelp),
      trailing: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
      onTap: _busy ? null : _export,
    );
  }
}

class _OptionsCard<T> extends StatelessWidget {
  const _OptionsCard({
    required this.selected,
    required this.options,
    required this.onSelected,
    required this.keyPrefix,
  });

  final T selected;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        children: [
          for (final (value, label) in options)
            Semantics(
              selected: value == selected,
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                key: Key('${keyPrefix}_${value ?? 'system'}'),
                title: Text(label),
                trailing: value == selected
                    ? Icon(Icons.check_rounded, color: scheme.primary)
                    : null,
                onTap: () => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}
