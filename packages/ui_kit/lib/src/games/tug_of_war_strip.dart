import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import '../theme/learn_anywhere_theme.dart';
import '../theme/learn_anywhere_zoom.dart';
import 'game_palette.dart';
import 'game_strip.dart';

/// The game strip of Tug of War: draws whatever [state] it is handed, and
/// reads nothing back (ADR-0009).
///
/// With room, the picture of the two teams with the readout and the round's
/// marks beneath it; in a short or narrow session view, the readout alone
/// (see [GameStripSizing]).
class TugOfWarStrip extends StatelessWidget {
  /// Creates the strip for [state], in a session view [viewHeight] tall.
  const TugOfWarStrip({
    super.key,
    required this.state,
    required this.viewHeight,
    this.sizing = GameStripSizing.desktop,
    this.shortBelow = 420,
  });

  /// The game as it stands.
  final TugOfWarState state;

  /// The height of the session view the strip sits in, the strip included.
  final double viewHeight;

  /// How the picture's height follows [viewHeight].
  final GameStripSizing sizing;

  /// The strip width, at 100 % zoom, below which the readout takes its short
  /// form. A breakpoint, so it grows with the zoom (ADR-0002).
  final double shortBelow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool short =
            constraints.maxWidth <
            LearnAnywhereZoom.scaleBox(context, shortBelow);
        final Widget readout = TugOfWarReadout(state: state, short: short);
        return GameStrip(
          viewHeight: viewHeight,
          sizing: sizing,
          picture: TugOfWarPicture(
            position: state.rope.toDouble(),
            winLine: state.rules.winLine,
          ),
          readout: Row(
            children: <Widget>[
              Expanded(child: readout),
              const SizedBox(width: 8),
              TugOfWarRoundMarks(
                trail: state.roundTrail,
                roundLimit: state.rules.roundLimit,
              ),
            ],
          ),
          compactLine: readout,
        );
      },
    );
  }
}

/// Tug of War read out in one line.
///
/// The long form, "Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0", unless it is
/// asked to be [short] or does not fit; otherwise the short form
/// "R3 · 5/10" with a trophy, a cross and an equals icon for the rounds won,
/// lost and drawn, each labelled for screen readers. Icons from the bundled
/// Material font, never text glyphs, which would depend on system fonts.
class TugOfWarReadout extends StatelessWidget {
  /// Creates the readout of [state].
  const TugOfWarReadout({super.key, required this.state, this.short = false});

  /// The game as it stands.
  final TugOfWarState state;

  /// Whether to take the short form even where the long one would fit.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final TextStyle style = gameReadoutStyle(context);
    String round(LearnAnywhereMessage key) => messages
        .message(key)
        .replaceAll('{round}', '${state.round}')
        .replaceAll('{used}', '${state.roundRatings}')
        .replaceAll('{limit}', '${state.rules.roundLimit}');
    String count(LearnAnywhereMessage key, int value) =>
        messages.message(key).replaceAll('{count}', '$value');
    final String won = count(LearnAnywhereMessage.gameTugOfWarWon, state.won);
    final String lost = count(LearnAnywhereMessage.gameTugOfWarLost, state.lost);
    final String drawn = count(
      LearnAnywhereMessage.gameTugOfWarDrawn,
      state.drawn,
    );
    final String long = <String>[
      round(LearnAnywhereMessage.gameTugOfWarRound),
      won,
      lost,
      drawn,
    ].join(' · ');
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!short &&
            _fits(context, long, style, constraints.maxWidth)) {
          return Text(long, style: style, maxLines: 1);
        }
        final double iconSize = style.fontSize! * 1.25;
        Widget score(IconData icon, int value, String label) => Semantics(
          label: label,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: iconSize, color: style.color),
                const SizedBox(width: 2),
                Text('$value', style: style, maxLines: 1),
              ],
            ),
          ),
        );
        // Shrinks as a last resort rather than overflow: a long game at a
        // high zoom outgrows even the short form in the narrowest strip.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                round(LearnAnywhereMessage.gameTugOfWarRoundShort),
                style: style,
                maxLines: 1,
              ),
              score(Icons.emoji_events, state.won, won),
              score(Icons.close, state.lost, lost),
              // The Material font has no equals sign; its two bars read as
              // one.
              score(Icons.drag_handle, state.drawn, drawn),
            ],
          ),
        );
      },
    );
  }

  static bool _fits(
    BuildContext context,
    String text,
    TextStyle style,
    double width,
  ) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final bool fits = painter.width <= width;
    painter.dispose();
    return fits;
  }
}

/// The current round's ratings as marks, one per rating of the round limit:
/// a circle in the learner's colour for a correct, a square in the
/// opponent's colour for a wrong, and a ring for each rating still unused.
///
/// Shape tells them apart as well as colour, and a tooltip spells the counts
/// out. The marks are sized from the readout text, so they follow the zoom.
class TugOfWarRoundMarks extends StatelessWidget {
  /// Creates the marks of [trail] out of [roundLimit].
  const TugOfWarRoundMarks({
    super.key,
    required this.trail,
    required this.roundLimit,
  });

  /// The round's ratings in order, correct `true` and wrong `false`.
  final List<bool> trail;

  /// The ratings a round takes at most.
  final int roundLimit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
      theme,
    );
    final Color ring = LearnAnywhereChromeTheme.mutedForegroundOf(theme);
    final double size = gameReadoutStyle(context).fontSize! * 0.6;
    final int correct = trail.where((bool c) => c).length;
    final String tooltip = LearnAnywhereLocalizations.of(context)
        .message(LearnAnywhereMessage.gameTugOfWarRoundMarks)
        .replaceAll('{used}', '${trail.length}')
        .replaceAll('{limit}', '$roundLimit')
        .replaceAll('{correct}', '$correct')
        .replaceAll('{wrong}', '${trail.length - correct}')
        .replaceAll('{unused}', '${roundLimit - trail.length}');
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < roundLimit; i++)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.15),
              child: SizedBox.square(
                dimension: size,
                child: DecoratedBox(
                  decoration: i >= trail.length
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ring,
                            width: math.max(1, size * 0.15),
                          ),
                        )
                      : trail[i]
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.learner,
                        )
                      : BoxDecoration(color: palette.opponent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The picture of Tug of War: two teams of three pull a rope across a centre
/// marker, each behind its own win line and flag, and a flag on the rope
/// shows where it stands.
///
/// It fills whatever box it is given and draws to that box's height, so it
/// is as tall as its strip makes it and never follows the zoom. It paints
/// only when it is handed something new.
class TugOfWarPicture extends StatelessWidget {
  /// Creates the picture with the rope at [position].
  const TugOfWarPicture({
    super.key,
    required this.position,
    required this.winLine,
  });

  /// Where the rope stands, in steps: positive toward the learner (on the
  /// right), negative toward the opponent. Fractional while it moves.
  final double position;

  /// The steps to either win line.
  final int winLine;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _TugOfWarPainter(
        position: position,
        winLine: winLine,
        palette: LearnAnywhereGamePalette.of(theme),
        centre: theme.colorScheme.onSurface,
      ),
    );
  }
}

final class _TugOfWarPainter extends CustomPainter {
  const _TugOfWarPainter({
    required this.position,
    required this.winLine,
    required this.palette,
    required this.centre,
  });

  final double position;
  final int winLine;
  final LearnAnywhereGamePalette palette;

  /// The centre marker's colour (the normal foreground, faded).
  final Color centre;

  /// How far each team leans back into the pull, in radians.
  static const double _stance = 0.16;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    const double pad = 3;
    const double gap = 6;
    const double minStep = 8;
    final double groundY = h - pad;
    // Aspect-aware: the figures shrink before the rope's travel gets short.
    final double fh = math.max(
      10,
      math.min(h - 2 * pad, (w / 2 - pad - gap - 2 * winLine * minStep) / 1.75),
    );
    final double sp = fh * 0.5;
    // The back figure, its foot and its leaned-back head need about 1.75 fh.
    double half = (w / 2 - pad - gap - fh * 1.75) / 2;
    half = math.min(half, winLine * fh * 0.9);
    half = math.max(half, winLine * 4.0);
    final double cx = w / 2;
    final double off = position * half / winLine;
    final double ropeY = groundY - fh * 0.5;

    // Each team's half of the field, its win line and its flag on that line.
    canvas.drawRect(
      Rect.fromLTRB(cx - half, pad, cx, groundY),
      Paint()..color = palette.opponent.withValues(alpha: 0.10),
    );
    canvas.drawRect(
      Rect.fromLTRB(cx, pad, cx + half, groundY),
      Paint()..color = palette.learner.withValues(alpha: 0.10),
    );
    for (final (double x, Color colour) in <(double, Color)>[
      (cx - half, palette.opponent),
      (cx + half, palette.learner),
    ]) {
      _dashed(canvas, Offset(x, pad), Offset(x, groundY), colour, 2, 4, 3);
      // The flag flies inward from the top of the line, clear of the rope.
      final double inward = x < cx ? 1 : -1;
      final double flag = h * 0.3;
      canvas.drawPath(
        Path()
          ..moveTo(x, pad)
          ..lineTo(x + inward * flag, pad + flag / 2)
          ..lineTo(x, pad + flag)
          ..close(),
        Paint()..color = colour,
      );
    }
    _dashed(
      canvas,
      Offset(cx, pad),
      Offset(cx, groundY),
      centre.withValues(alpha: 0.45),
      1,
      3,
      3,
    );

    final double learnerFront = cx + off + half + gap;
    final double opponentFront = cx + off - half - gap;
    final double handReach = fh * 0.3;

    // The rope, from the back opponent's hands to the back learner's.
    canvas.drawLine(
      Offset(opponentFront - 2 * sp + handReach - sp * 0.4, ropeY),
      Offset(learnerFront + 2 * sp - handReach + sp * 0.4, ropeY),
      Paint()
        ..color = palette.rope
        ..strokeWidth = math.max(2, fh * 0.07)
        ..strokeCap = StrokeCap.round,
    );
    for (int i = 0; i < 3; i++) {
      _figure(
        canvas,
        learnerFront + i * sp + handReach * 0.5,
        groundY,
        -1,
        fh,
        ropeY,
        palette.learner,
      );
      _figure(
        canvas,
        opponentFront - i * sp - handReach * 0.5,
        groundY,
        1,
        fh,
        ropeY,
        palette.opponent,
      );
    }
    _ropeFlag(canvas, cx + off, ropeY, fh);
  }

  /// The flag hanging from the rope where it stands, edged so it holds.
  void _ropeFlag(Canvas canvas, double x, double ropeY, double fh) {
    final double fw = fh * 0.22;
    final double fl = fh * 0.34;
    final Path path = Path()
      ..moveTo(x - fw / 2, ropeY)
      ..lineTo(x + fw / 2, ropeY)
      ..lineTo(x + fw / 2, ropeY + fl)
      ..lineTo(x, ropeY + fl * 0.72)
      ..lineTo(x - fw / 2, ropeY + fl)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = palette.marker)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = palette.markerEdge,
      );
  }

  /// A stick figure standing at [footX], facing [face] (+1 right, -1 left),
  /// leaning back and holding the rope.
  void _figure(
    Canvas canvas,
    double footX,
    double groundY,
    int face,
    double fh,
    double ropeY,
    Color colour,
  ) {
    Offset at(double up) => Offset(
      footX - face * up * math.sin(_stance),
      groundY - up * math.cos(_stance),
    );
    final Offset hip = at(fh * 0.42);
    final Offset neck = at(fh * 0.74);
    final Offset head = at(fh * 0.87);
    final Offset hand = Offset(footX + face * fh * 0.3, ropeY);
    final Path body = Path()
      ..moveTo(footX + face * fh * 0.16, groundY)
      ..lineTo(hip.dx, hip.dy)
      ..lineTo(footX - face * fh * 0.14, groundY)
      ..moveTo(hip.dx, hip.dy)
      ..lineTo(neck.dx, neck.dy)
      ..lineTo(hand.dx, hand.dy);
    canvas
      ..drawPath(
        body,
        Paint()
          ..color = colour
          ..strokeWidth = math.max(2, fh * 0.1)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      )
      ..drawCircle(head, fh * 0.11, Paint()..color = colour);
  }

  void _dashed(
    Canvas canvas,
    Offset a,
    Offset b,
    Color colour,
    double width,
    double dash,
    double space,
  ) {
    final Paint paint = Paint()
      ..color = colour
      ..strokeWidth = width;
    final double length = (b - a).distance;
    if (length == 0) {
      return;
    }
    final Offset direction = (b - a) / length;
    for (double d = 0; d < length; d += dash + space) {
      canvas.drawLine(
        a + direction * d,
        a + direction * math.min(d + dash, length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TugOfWarPainter old) =>
      old.position != position ||
      old.winLine != winLine ||
      old.palette != palette ||
      old.centre != centre;
}
