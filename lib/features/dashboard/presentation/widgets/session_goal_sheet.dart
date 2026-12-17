import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheet_handle.dart';
import '../../../progress/domain/consistency_calculators.dart';

/// Asks how many sessions a week the user is aiming for.
///
/// Resolves to the chosen number, or null when the sheet is dismissed.
Future<int?> showSessionGoalSheet(
  BuildContext context, {
  required int current,
}) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      // Above the shell, so the scrim covers the bottom bar as well.
      useRootNavigator: true,
      builder: (_) => _SessionGoalSheet(current: current),
    );

class _SessionGoalSheet extends StatelessWidget {
  const _SessionGoalSheet({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;

    return SafeArea(
      // Seven rows do not fit a phone held sideways, or very large text.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(child: SheetHandle()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.dashboardSessionGoal,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.dashboardSessionGoalNote,
                    style: AppTypography.caption(theme),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            RadioGroup<int>(
              groupValue: current,
              onChanged: (int? value) => Navigator.pop(context, value),
              child: Column(
                children: <Widget>[
                  for (int sessions = minWeeklySessionTarget;
                      sessions <= maxWeeklySessionTarget;
                      sessions++)
                    RadioListTile<int>(
                      value: sessions,
                      title: Text(l10n.progressWorkoutCount(sessions)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}
