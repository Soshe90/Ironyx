import 'package:flutter/widgets.dart';

/// The trailing figure or button of a row whose label shrinks (a volume, an
/// estimate, a duration, a header's action), kept from pushing the row past
/// the screen's edge at large text sizes.
///
/// A trailing part has its natural width, and the label beside it takes
/// what is left. With the phone's text size raised to about twice, the
/// trailing part alone could be wider than the row, and the row overflowed
/// (found on six screens by `accessibility_test.dart`, 2026-12-20). Here it
/// may take at most [maxWidthFraction] of the screen's width and is scaled
/// down only when it would not fit; at ordinary sizes it is laid out
/// exactly as before.
///
/// Measured against the screen, not the row: a row hands its fixed
/// children unbounded width, so the row's own width is not known here.
class TrailingFit extends StatelessWidget {
  const TrailingFit({
    required this.child,
    this.maxWidthFraction = 0.35,
    super.key,
  });

  final Widget child;
  final double maxWidthFraction;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * maxWidthFraction,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: child,
        ),
      );
}
