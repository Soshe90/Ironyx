import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatters/unit_formatters.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/page_body.dart';
import '../../domain/rest_countdown.dart';

/// The running rest of the open workout, pinned above its exercises.
/// Nothing at all until a rest is started.
///
/// Above the list, not above the Finish button: the keyboard covers the
/// bottom of the screen, and the next set is typed in during the rest.
class RestTimerBar extends ConsumerWidget {
  const RestTimerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RestCountdown? rest = ref.watch(restCountdownControllerProvider);
    if (rest == null) return const SizedBox.shrink();
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final RestCountdownController controller =
        ref.read(restCountdownControllerProvider.notifier);
    final bool over = rest.seconds == 0;
    final String time = UnitFormatters.duration(
      Duration(seconds: rest.seconds),
    );

    final bool alertsOff = ref.watch(restAlertsOffProvider);

    return Material(
      color: scheme.secondaryContainer,
      child: PageBody(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      // Announced when it ends, not on every second.
                      liveRegion: over,
                      label: over
                          ? l10n.restOver
                          : l10n.restRemainingSemantic(time),
                      excludeSemantics: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          over ? l10n.restOver : time,
                          style: AppTypography.cardMetric(
                            scheme,
                            size: AppTypography.metricSizeMd,
                          ).copyWith(color: scheme.onSecondaryContainer),
                        ),
                      ),
                    ),
                  ),
                  if (over)
                    IconButton(
                      onPressed: controller.start,
                      icon: const Icon(Icons.refresh),
                      tooltip: l10n.draftRestartRest,
                    )
                  else ...<Widget>[
                    _StepButton(
                      label: '\u2212${RestCountdownController.stepSeconds}',
                      tooltip: l10n.restLess,
                      onPressed:
                          rest.seconds > RestCountdownController.stepSeconds
                              ? () => controller
                                  .adjust(-RestCountdownController.stepSeconds)
                              : null,
                    ),
                    _StepButton(
                      label: '+${RestCountdownController.stepSeconds}',
                      tooltip: l10n.restMore,
                      onPressed: () => controller
                          .adjust(RestCountdownController.stepSeconds),
                    ),
                    IconButton(
                      onPressed:
                          rest.running ? controller.pause : controller.resume,
                      icon: Icon(rest.running ? Icons.pause : Icons.play_arrow),
                      tooltip: rest.running
                          ? l10n.draftPauseRest
                          : l10n.draftResumeRest,
                    ),
                  ],
                  IconButton(
                    onPressed: controller.stop,
                    icon: Icon(over ? Icons.close : Icons.stop),
                    tooltip: over ? l10n.actionClose : l10n.draftStopRest,
                  ),
                ],
              ),
            ),
            if (alertsOff) const _AlertsOffNote(),
          ],
        ),
      ),
    );
  }
}

/// Says that the rest's end will not reach a locked phone, because
/// notifications are refused (ADR-4: never a silent failure). Closed for
/// the rest of the run of the app with its X.
class _AlertsOffNote extends ConsumerWidget {
  const _AlertsOffNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.notifications_off_outlined,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.restAlertsOff,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSecondaryContainer),
            ),
          ),
          IconButton(
            onPressed: ref.read(restAlertsOffProvider.notifier).dismiss,
            icon: const Icon(Icons.close, size: 18),
            tooltip: l10n.actionClose,
          ),
        ],
      ),
    );
  }
}

/// "−15" or "+15": the size of an icon button, read out in words.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: ExcludeSemantics(
          child: SizedBox(
            width: AppSpacing.xl,
            height: AppSpacing.xl,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              // The sign stays in front of its number in Arabic too.
              child: Text(
                label,
                textDirection: TextDirection.ltr,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      );
}
