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
/// marks beneath it; in a short or narrow session view, or when told to be
/// [compact], the readout alone (see [GameStripSizing]).
///
/// The readout shows each new state at once; the picture follows it in
/// segments of [segmentDuration]: the rope slides there, and when the state
/// ended a round, the winners celebrate at the line it was won on and the
/// rope goes back to the middle. A state handed over mid-segment cuts it
/// short and heads straight for the new one, so a fast learner never waits.
/// Nothing ticks or repaints once the picture has caught up.
class TugOfWarStrip extends StatefulWidget {
  /// Creates the strip for [state], in a session view [viewHeight] tall.
  const TugOfWarStrip({
    super.key,
    required this.state,
    required this.viewHeight,
    this.sizing = GameStripSizing.desktop,
    this.shortBelow = 420,
    this.animate = true,
    this.compact = false,
  });

  /// How long each segment of the picture's animation takes.
  static const Duration segmentDuration = Duration(milliseconds: 350);

  /// The game as it stands.
  final TugOfWarState state;

  /// The height of the session view the strip sits in, the strip included.
  final double viewHeight;

  /// How the picture's height follows [viewHeight].
  final GameStripSizing sizing;

  /// The strip width, at 100 % zoom, below which the readout takes its short
  /// form. A breakpoint, so it grows with the zoom (ADR-0002).
  final double shortBelow;

  /// Whether the picture moves to each new state; otherwise it snaps there.
  /// The platform's request for less motion snaps it too.
  final bool animate;

  /// Whether to show the readout alone however much room there is.
  final bool compact;

  @override
  State<TugOfWarStrip> createState() => _TugOfWarStripState();
}

enum _SegmentKind { move, celebrate, reset }

/// One stretch of the picture's animation, from rope position [from] to [to].
final class _Segment {
  const _Segment(this.kind, this.from, this.to, [this.result]);

  final _SegmentKind kind;
  final double from;
  final double to;

  /// How the round came out, for a [_SegmentKind.celebrate].
  final TugOfWarResult? result;
}

class _TugOfWarStripState extends State<TugOfWarStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: TugOfWarStrip.segmentDuration,
  )..addStatusListener(_onStatus);

  /// The segments still to run after [_current].
  final List<_Segment> _queue = <_Segment>[];

  /// The segment running now, or null when the picture is at rest.
  _Segment? _current;

  /// Where the rope rests when no segment runs.
  late double _rest = widget.state.rope.toDouble();

  /// Whether the strip showed its picture at its last layout. A compact
  /// strip, asked for or not, has nothing to animate.
  bool _pictureShown = false;

  bool get _animates =>
      widget.animate &&
      _pictureShown &&
      !MediaQuery.disableAnimationsOf(context);

  /// Where the picture shows the rope right now.
  double get _shown {
    final _Segment? segment = _current;
    if (segment == null || segment.kind == _SegmentKind.celebrate) {
      return segment?.from ?? _rest;
    }
    final double t = Curves.easeInOut.transform(_controller.value);
    return segment.from + (segment.to - segment.from) * t;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_animates) {
      _snap();
    }
  }

  @override
  void didUpdateWidget(TugOfWarStrip old) {
    super.didUpdateWidget(old);
    if (!_animates) {
      _snap();
    } else if (!identical(widget.state, old.state)) {
      _headFor(old.state);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Drops whatever runs and shows the state as it stands.
  void _snap() {
    _queue.clear();
    _controller.stop();
    _current = null;
    _rest = widget.state.rope.toDouble();
  }

  /// Plans the way from wherever the picture is now to the new state, which
  /// followed [old].
  void _headFor(TugOfWarState old) {
    final TugOfWarState state = widget.state;
    final double start = _shown;
    final int finished = state.roundsFinished - old.roundsFinished;
    final bool newGame =
        finished < 0 ||
        (finished == 0 && state.roundRatings < old.roundRatings) ||
        state.rules.winLine != old.rules.winLine ||
        state.rules.roundLimit != old.rules.roundLimit;
    _snap();
    if (newGame) {
      return;
    }
    final double target = state.rope.toDouble();
    final TugOfWarRoundEnd? end = state.lastRoundEnd;
    if (finished == 1 && end != null) {
      final double reached = end.rope.toDouble();
      _queue.addAll(<_Segment>[
        _Segment(_SegmentKind.move, start, reached),
        _Segment(_SegmentKind.celebrate, reached, reached, end.result),
        _Segment(_SegmentKind.reset, reached, target),
      ]);
    } else if (start != target) {
      // One step, or (never from one rating) several rounds at once.
      _queue.add(_Segment(_SegmentKind.move, start, target));
    }
    _rest = start;
    _next();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _rest = _current?.to ?? _rest;
      _next();
      // The last frame showed the segment's end; this one shows the rest,
      // with nobody leaning or jumping any more.
      if (_current == null && mounted) {
        setState(() {});
      }
    }
  }

  /// Starts the next segment, or leaves the picture at rest.
  void _next() {
    if (_queue.isEmpty) {
      _current = null;
      return;
    }
    _current = _queue.removeAt(0);
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final TugOfWarState state = widget.state;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _pictureShown =
            widget.sizing.pictureHeightIn(
              context,
              width: constraints.maxWidth,
              viewHeight: widget.viewHeight,
              compact: widget.compact,
            ) !=
            null;
        final bool short =
            constraints.maxWidth <
            LearnAnywhereZoom.scaleBox(context, widget.shortBelow);
        final Widget readout = TugOfWarReadout(state: state, short: short);
        return GameStrip(
          viewHeight: widget.viewHeight,
          sizing: widget.sizing,
          compact: widget.compact,
          picture: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) => _picture(state),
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

  /// The picture at this moment of the running segment.
  TugOfWarPicture _picture(TugOfWarState state) {
    final _Segment? segment = _current;
    final double t = _controller.value;
    return TugOfWarPicture(
      position: _shown,
      winLine: state.rules.winLine,
      pull: segment?.kind == _SegmentKind.move
          ? (segment!.to - segment.from).sign * math.sin(t * math.pi)
          : 0,
      hop: segment?.kind == _SegmentKind.celebrate
          ? math.sin(t * 2 * math.pi).abs()
          : 0,
      celebrating: segment?.kind == _SegmentKind.celebrate
          ? segment!.result
          : null,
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
/// only when it is handed something new. [TugOfWarStrip] moves it.
class TugOfWarPicture extends StatelessWidget {
  /// Creates the picture with the rope at [position].
  const TugOfWarPicture({
    super.key,
    required this.position,
    required this.winLine,
    this.pull = 0,
    this.hop = 0,
    this.celebrating,
  });

  /// Where the rope stands, in steps: positive toward the learner (on the
  /// right), negative toward the opponent. Fractional while it moves.
  final double position;

  /// The steps to either win line.
  final int winLine;

  /// How hard the rope is being pulled, -1 to 1: positive toward the
  /// learner. The pulling team leans further back, the other stumbles
  /// forward.
  final double pull;

  /// How high the [celebrating] team jumps, 0 to 1.
  final double hop;

  /// The result being celebrated: the winners jump with their arms up, and a
  /// draw makes the centre line pulse. Null when nobody celebrates.
  final TugOfWarResult? celebrating;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _TugOfWarPainter(
        position: position,
        winLine: winLine,
        pull: pull,
        hop: hop,
        celebrating: celebrating,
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
    required this.pull,
    required this.hop,
    required this.celebrating,
    required this.palette,
    required this.centre,
  });

  final double position;
  final int winLine;
  final double pull;
  final double hop;
  final TugOfWarResult? celebrating;
  final LearnAnywhereGamePalette palette;

  /// The centre marker's colour (the normal foreground, faded).
  final Color centre;

  /// How far each team leans back into the pull, in radians.
  static const double _stance = 0.16;

  /// How much further a full [pull] leans the pulling team back, in radians.
  static const double _pullLean = 0.28;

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
    final double drawPulse = celebrating == TugOfWarResult.drawn ? hop : 0;
    _dashed(
      canvas,
      Offset(cx, pad),
      Offset(cx, groundY),
      centre.withValues(alpha: 0.45 + 0.5 * drawPulse),
      1 + 2 * drawPulse,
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
        lean: _stance + _pullLean * pull,
        cheering: celebrating == TugOfWarResult.won,
        hop: hop,
        index: i,
      );
      _figure(
        canvas,
        opponentFront - i * sp - handReach * 0.5,
        groundY,
        1,
        fh,
        ropeY,
        palette.opponent,
        lean: _stance - _pullLean * pull,
        cheering: celebrating == TugOfWarResult.lost,
        hop: hop,
        index: i,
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
  /// leaning back by [lean] radians and holding the rope; or, while
  /// [cheering], with its arms up, [hop] off the ground. The [index]-th of its
  /// team, so the team does not jump as one.
  void _figure(
    Canvas canvas,
    double footX,
    double groundY,
    int face,
    double fh,
    double ropeY,
    Color colour, {
    required double lean,
    required bool cheering,
    required double hop,
    required int index,
  }) {
    final double lift = cheering
        ? hop * fh * 0.18 * (index.isEven ? 1 : 0.7)
        : 0;
    final double footY = groundY - lift;
    // (forward, up) from the feet, tipped back by [lean].
    Offset at(double forward, double up) => Offset(
      footX + face * (forward * math.cos(lean) - up * math.sin(lean)),
      footY - (forward * math.sin(lean) + up * math.cos(lean)),
    );
    final Offset hip = at(0, fh * 0.42);
    final Offset neck = at(0, fh * 0.74);
    final Offset head = at(0, fh * 0.87);
    final Offset hand = cheering
        ? at(fh * 0.05, fh)
        : Offset(footX + face * fh * 0.3, ropeY - lift);
    final Path body = Path()
      ..moveTo(footX + face * fh * 0.16, footY)
      ..lineTo(hip.dx, hip.dy)
      ..lineTo(footX - face * fh * 0.14, footY)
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
      old.pull != pull ||
      old.hop != hop ||
      old.celebrating != celebrating ||
      old.palette != palette ||
      old.centre != centre;
}
