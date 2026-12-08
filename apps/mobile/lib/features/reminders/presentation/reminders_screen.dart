import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../data/reminders_providers.dart';
import '../domain/reminders.dart';

String reminderName(AppLocalizations l10n, ReminderKind kind) => switch (kind) {
  ReminderKind.breakfast => l10n.reminderBreakfast,
  ReminderKind.lunch => l10n.reminderLunch,
  ReminderKind.dinner => l10n.reminderDinner,
  ReminderKind.water => l10n.reminderWater,
  ReminderKind.habits => l10n.reminderHabits,
};

IconData _icon(ReminderKind kind) => switch (kind) {
  ReminderKind.breakfast => Icons.free_breakfast_outlined,
  ReminderKind.lunch => Icons.lunch_dining_outlined,
  ReminderKind.dinner => Icons.dinner_dining_outlined,
  ReminderKind.water => Icons.water_drop_outlined,
  ReminderKind.habits => Icons.event_available_outlined,
};

/// OS notification permission, re-read when the screen opens or the app
/// resumes (the person may have changed it in the phone settings).
final _permissionProvider = FutureProvider.autoDispose<bool?>(
  (ref) => ref.watch(notificationGatewayProvider).permissionGranted(),
);

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(_permissionProvider),
  );
  var _denied = false;

  @override
  void initState() {
    super.initState();
    _lifecycle; // start listening
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _toggle(ReminderKind kind, bool enabled) async {
    final result = await ref
        .read(remindersControllerProvider.notifier)
        .setEnabled(kind, enabled);
    if (!mounted) return;
    setState(() => _denied = result == ReminderToggleResult.permissionDenied);
    ref.invalidate(_permissionProvider);
  }

  Future<void> _pickTime(ReminderKind kind, ReminderSetting setting) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: setting.hour, minute: setting.minute),
    );
    if (picked == null || !mounted) return;
    await ref
        .read(remindersControllerProvider.notifier)
        .setTime(kind, picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(remindersControllerProvider);
    final permission = ref.watch(_permissionProvider).value;
    final theme = Theme.of(context);
    final systemOff = settings.anyEnabled && permission == false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.remindersIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          if (_denied || systemOff)
            Card(
              key: const Key('remindersPermissionCard'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notifications_off_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _denied
                                ? l10n.remindersPermissionDenied
                                : l10n.remindersPermissionOff,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('remindersOpenSettings'),
                        onPressed: () => ref
                            .read(notificationGatewayProvider)
                            .openSettings(),
                        child: Text(l10n.remindersOpenSettings),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Card(
            child: Column(
              children: [
                for (final kind in ReminderKind.values) ...[
                  if (kind.index > 0) const Divider(height: 1),
                  _ReminderTile(
                    kind: kind,
                    setting: settings[kind],
                    onToggle: (v) => _toggle(kind, v),
                    onPickTime: () => _pickTime(kind, settings[kind]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.remindersPrivacy, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(l10n.remindersInexact, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.kind,
    required this.setting,
    required this.onToggle,
    required this.onPickTime,
  });

  final ReminderKind kind;
  final ReminderSetting setting;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = reminderName(l10n, kind);
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: setting.hour, minute: setting.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Column(
      children: [
        SwitchListTile(
          key: Key('reminderSwitch_${kind.name}'),
          secondary: Icon(_icon(kind)),
          title: Text(name),
          subtitle: Text(l10n.reminderAt(time)),
          value: setting.enabled,
          onChanged: onToggle,
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 8, bottom: 4),
            child: TextButton.icon(
              key: Key('reminderTime_${kind.name}'),
              onPressed: onPickTime,
              icon: const Icon(Icons.schedule_rounded),
              label: Text(
                time,
                semanticsLabel: '${l10n.reminderChangeTime(name)}, $time',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
