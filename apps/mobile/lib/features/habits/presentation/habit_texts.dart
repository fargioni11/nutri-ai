import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/habits.dart';

String habitTitle(AppLocalizations l10n, HabitKind kind) => switch (kind) {
  HabitKind.logDay => l10n.habitLogDay,
  HabitKind.water => l10n.habitWater,
  HabitKind.fiber => l10n.habitFiber,
  HabitKind.vegetables => l10n.habitVegetables,
  HabitKind.movement => l10n.habitMovement,
};

String habitHint(AppLocalizations l10n, HabitKind kind) => switch (kind) {
  HabitKind.logDay => l10n.habitLogDayHint,
  HabitKind.water => l10n.habitWaterHint,
  HabitKind.fiber => l10n.habitFiberHint,
  HabitKind.vegetables => l10n.habitVegetablesHint,
  HabitKind.movement => l10n.habitMovementHint,
};

IconData habitIcon(HabitKind kind) => switch (kind) {
  HabitKind.logDay => Icons.edit_note_rounded,
  HabitKind.water => Icons.water_drop_outlined,
  HabitKind.fiber => Icons.grass_rounded,
  HabitKind.vegetables => Icons.eco_outlined,
  HabitKind.movement => Icons.directions_walk_rounded,
};
