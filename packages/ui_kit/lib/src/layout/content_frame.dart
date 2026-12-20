import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../fields/field_row.dart';
import '../theme/learn_anywhere_tokens.dart';
import '../theme/learn_anywhere_zoom.dart';

/// The *content frame*: the width-limited box a screen's content sits in, so a
/// maximised window does not pin everything to one corner.
///
/// It is centred by default. [alignment] can hold it at the start edge
/// instead, for a screen that should keep its width without being centred.
///
/// Centring is horizontal only. Content keeps the frame's full height and is
/// anchored to the top, deliberately: a session's feedback line appears and
/// disappears as answers are given, and a vertically centred frame would make
/// the whole mask jump on every answer.
///
/// The frame is always clamped to the width it is given. At or below
/// [maxWidth] it steps out of the way entirely — its margins are zero and the
/// child gets exactly the constraints the frame was given, so a narrow window
/// lays out exactly as it does with the frame off, and no horizontal scrollbar
/// can ever appear on the page itself. The child keeps its element (and its
/// state) whatever the width and whether or not the frame is [enabled].
///
/// Expects tight constraints, which is what the shell's content area gives
/// it: the margins only narrow what the frame is given, so under loose
/// constraints a child that sizes itself smaller would not fill the frame.
final class ContentFrame extends StatelessWidget {
  /// Frames [child] at no more than [maxWidth].
  const ContentFrame({
    required this.maxWidth,
    required this.child,
    this.enabled = true,
    this.alignment = AlignmentDirectional.center,
    super.key,
  });

  /// The widest the frame may become. Wider surfaces gain margins instead.
  final double maxWidth;

  /// Whether the frame limits the width at all. When false the frame keeps no
  /// margins at any width, and [child] gets the constraints the frame was
  /// given, untouched. Where the limited frame sits is [alignment]'s business,
  /// so a frame held at the start edge is still enabled.
  final bool enabled;

  /// Where the frame sits across a surface wider than [maxWidth]: its `start`
  /// is the frame's horizontal position, -1 the start edge, 0 the centre, 1
  /// the end edge, and nothing beyond those. Its `y` is ignored, because the
  /// frame never centres vertically.
  final AlignmentDirectional alignment;

  /// The screen to frame.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // One tree shape at every width and in both states, the margins merely
    // collapsing to zero. Returning [child] bare on one side of the threshold
    // and wrapped on the other would move the screen under a new parent each
    // time the window crossed it, and Flutter would replace the screen's
    // State: a session thrown back to its setup, an unsaved edit lost.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available = constraints.maxWidth;
        final double slack = enabled && available.isFinite
            ? math.max(0, available - maxWidth)
            : 0;
        final double position = alignment.start.clamp(-1.0, 1.0);
        final double start = slack * (position + 1) / 2;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: start, end: slack - start),
          child: child,
        );
      },
    );
  }
}

/// Fixed chrome around a pill whose label sits beside a leading icon: the
/// icon, the gap after it and the button's own horizontal padding.
///
/// None of the three follows the text size, which is why this is a constant
/// while every label beside it is measured. Pinned against real Material
/// buttons by the desktop shell's content-frame test.
const double iconPillChrome = 66;

/// Fixed chrome around a pill with no icon — its horizontal padding alone.
const double plainPillChrome = 48;

/// The width of a pill's label column: the label above its key name, whichever
/// of the two is wider.
///
/// Measured in the very styles the two are painted in, so the figure follows
/// the language, the zoom level and the host's font without being told about
/// any of them.
double measurePillLabelWidth(
  BuildContext context,
  String label,
  String keyName,
) => math.max(
  measureTextWidth(
    label,
    Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
  ),
  measureTextWidth(keyName, LearnAnywhereTokens.keyHint(context)),
);

/// The content-frame width for a screen that is not sized from a deck.
///
/// The fixed part is zoomed, because the layouts it has to keep intact are —
/// the Mask Editor's two-column breakpoint above all.
double fixedContentFrameWidth(BuildContext context) =>
    LearnAnywhereZoom.scaleBox(
      context,
      LearnAnywhereTokens.contentFrameFixedWidth,
    ) +
    LearnAnywhereTokens.contentFrameMargin;

/// The content-frame width for the session and editor screens, derived from
/// [mask] so a deck's own geometry decides how much room it gets.
///
/// The larger of two things, plus a margin: the widest field row [mask] can
/// produce, and [minimumWidth] — what the screen's own control rows need to
/// stay on one line. Taking the mask alone would let a deck of short fields
/// derive a frame narrower than the buttons and stack them permanently, which
/// is worse than no frame at all.
///
/// The mask is measured the way the **Unit Editor** lays it out — with the
/// used/allowed counter reserved — even when the caller is the session, which
/// has no counter. The editor's is the wider of the two, and using it on both
/// screens is what stops the frame shifting as the learner moves between
/// learning and editing the same deck.
double deckContentFrameWidth(
  BuildContext context,
  LearningMask mask, {
  required double minimumWidth,
}) {
  final TextStyle valueStyle = LearnAnywhereTokens.monospace(
    Theme.of(context).textTheme.bodyMedium,
  );
  final double charWidth = measureMonospaceCharWidth(valueStyle);
  double widestValue = 0;
  for (final CategoryDefinition category in mask.categories) {
    for (final FieldDefinition field in category.fields) {
      if (field.isHidden) continue;
      final double valueWidth = computeFieldValueWidth(
        fieldLength: field.length,
        charWidth: charWidth,
        extraWidth: measureFieldCounterWidth(context, field.length),
      );
      if (valueWidth > widestValue) widestValue = valueWidth;
    }
  }
  // A mask with nothing visible in it has no width of its own; the control
  // rows alone then decide the frame.
  final double maskWidth = widestValue == 0
      ? 0
      : LearnAnywhereTokens.fieldRowAccentWidth +
            computeFieldLabelWidth(context, mask) +
            LearnAnywhereTokens.fieldRowDividerThickness +
            widestValue +
            2 * LearnAnywhereTokens.fieldRowGridBorderWidth;
  return math.max(maskWidth, minimumWidth) +
      LearnAnywhereTokens.contentFrameMargin;
}
