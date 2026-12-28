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
/// With room, the picture of the two teams with the [TugOfWarScoreLine]
/// beneath it; in a short or narrow session view, or when told to be
/// [compact], the [TugOfWarCompactLine] alone (see [GameStripSizing]).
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
    this.sizing = GameStripSizing.small,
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
        return GameStrip(
          viewHeight: widget.viewHeight,
          sizing: widget.sizing,
          compact: widget.compact,
          picture: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) => _picture(state),
          ),
          readout: TugOfWarScoreLine(state: state, short: short),
          compactLine: TugOfWarCompactLine(state: state, short: short),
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
    final String long = _longReadout(messages, state);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!short &&
            gameReadoutWidth(context, long, style) <= constraints.maxWidth) {
          return Text(long, style: style, maxLines: 1);
        }
        // Shrinks as a last resort rather than overflow: a long game at a
        // high zoom outgrows even the short form in the narrowest strip.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                messages
                    .message(LearnAnywhereMessage.gameTugOfWarRoundShort)
                    .replaceAll('{round}', '${state.round}')
                    .replaceAll('{used}', '${state.roundRatings}')
                    .replaceAll('{limit}', '${state.rules.roundLimit}'),
                style: style,
                maxLines: 1,
              ),
              const SizedBox(width: 8),
              _IconScores(state: state),
            ],
          ),
        );
      },
    );
  }
}

/// The compact strip of Tug of War: a small gauge of where the rope stands,
/// then the game read out in one line ([TugOfWarReadout]).
///
/// The gauge is a row of dots, one per step from win line to win line: each
/// team's win line a bar in its colour, the rope's place the flag's colour,
/// the middle a little stronger than the rest. It is sized from the readout
/// text, so it follows the zoom, and a screen reader skips it: the picture
/// it stands in for is not read out either.
class TugOfWarCompactLine extends StatelessWidget {
  /// Creates the compact line of [state].
  const TugOfWarCompactLine({
    super.key,
    required this.state,
    this.short = false,
  });

  /// The game as it stands.
  final TugOfWarState state;

  /// Whether the readout takes its short form even where the long one fits.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double height = gameReadoutStyle(context).fontSize! * 1.3;
    final int winLine = state.rules.winLine;
    return Row(
      children: <Widget>[
        ExcludeSemantics(
          child: CustomPaint(
            key: const Key('tugOfWarGauge'),
            size: Size(height * 0.75 * (2 * winLine + 1), height),
            painter: _TugOfWarGaugePainter(
              rope: state.rope,
              winLine: winLine,
              palette: LearnAnywhereGamePalette.of(theme),
              neutral: theme.colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: TugOfWarReadout(state: state, short: short)),
      ],
    );
  }
}

final class _TugOfWarGaugePainter extends CustomPainter {
  const _TugOfWarGaugePainter({
    required this.rope,
    required this.winLine,
    required this.palette,
    required this.neutral,
  });

  final int rope;
  final int winLine;
  final LearnAnywhereGamePalette palette;

  /// The dots' colour (the normal foreground, faded).
  final Color neutral;

  @override
  void paint(Canvas canvas, Size size) {
    final int slots = 2 * winLine + 1;
    final double w = size.width / slots;
    final double cy = size.height / 2;
    final double r = math.min(w, size.height) * 0.28;
    for (int i = 0; i < slots; i++) {
      final int step = i - winLine;
      final double x = w * (i + 0.5);
      if (step == -winLine || step == winLine) {
        canvas.drawLine(
          Offset(x, cy - r * 1.6),
          Offset(x, cy + r * 1.6),
          Paint()
            ..color = step < 0 ? palette.opponent : palette.learner
            ..strokeWidth = math.max(2, r * 0.8)
            ..strokeCap = StrokeCap.round,
        );
      } else if (step == rope) {
        canvas
          ..drawCircle(Offset(x, cy), r * 1.45, Paint()..color = palette.marker)
          ..drawCircle(
            Offset(x, cy),
            r * 1.45,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = palette.markerEdge,
          );
      } else {
        canvas.drawCircle(
          Offset(x, cy),
          r * 0.6,
          Paint()..color = neutral.withValues(alpha: step == 0 ? 0.8 : 0.45),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TugOfWarGaugePainter old) =>
      old.rope != rope ||
      old.winLine != winLine ||
      old.palette != palette ||
      old.neutral != neutral;
}

/// Tug of War read out beneath its picture, split three ways: the round at
/// the start, the round's marks in the middle, and the rounds won, lost and
/// drawn at the end, "Round 3 ··· Won 2 · Lost 1 · Drawn 0".
///
/// When either side does not fit its half, both take their short forms, "R3"
/// and a trophy, a cross and an equals icon with the counts. The ratings used
/// of the round are left to the marks; a screen reader hears the whole state
/// as one line, the same words as [TugOfWarReadout]'s long form.
class TugOfWarScoreLine extends StatelessWidget {
  /// Creates the score line of [state].
  const TugOfWarScoreLine({super.key, required this.state, this.short = false});

  /// The game as it stands.
  final TugOfWarState state;

  /// Whether to take the short forms even where the long ones would fit.
  final bool short;

  /// The gap between the marks and the text on either side of them.
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final TextStyle style = gameReadoutStyle(context);
    String round(LearnAnywhereMessage key) =>
        messages.message(key).replaceAll('{round}', '${state.round}');
    final String longStart = round(LearnAnywhereMessage.gameTugOfWarRoundNumber);
    final String longEnd = _scoreWords(messages, state).join(' · ');
    final Widget marks = TugOfWarRoundMarks(
      trail: state.roundTrail,
      roundLimit: state.rules.roundLimit,
    );
    return Semantics(
      container: true,
      label: _longReadout(messages, state),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double half =
              (constraints.maxWidth -
                      TugOfWarRoundMarks.widthFor(
                        context,
                        state.rules.roundLimit,
                      ) -
                      2 * _gap) /
                  2;
          final bool long =
              !short &&
              gameReadoutWidth(context, longStart, style) <= half &&
              gameReadoutWidth(context, longEnd, style) <= half;
          // Each side shrinks as a last resort rather than overflow.
          Widget side(Widget child, AlignmentDirectional alignment) =>
              Expanded(
                child: Align(
                  alignment: alignment,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: alignment,
                    child: child,
                  ),
                ),
              );
          return Row(
            children: <Widget>[
              side(
                Text(
                  long
                      ? longStart
                      : round(LearnAnywhereMessage.gameTugOfWarRoundNumberShort),
                  style: style,
                  maxLines: 1,
                ),
                AlignmentDirectional.centerStart,
              ),
              const SizedBox(width: _gap),
              marks,
              const SizedBox(width: _gap),
              side(
                long
                    ? Text(longEnd, style: style, maxLines: 1)
                    : _IconScores(state: state),
                AlignmentDirectional.centerEnd,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Won 2", "Lost 1" and "Drawn 0" for [state].
List<String> _scoreWords(
  LearnAnywhereLocalizations messages,
  TugOfWarState state,
) {
  return <String>[
    messages.messageWithCount(LearnAnywhereMessage.gameTugOfWarWon, state.won),
    messages.messageWithCount(
      LearnAnywhereMessage.gameTugOfWarLost,
      state.lost,
    ),
    messages.messageWithCount(
      LearnAnywhereMessage.gameTugOfWarDrawn,
      state.drawn,
    ),
  ];
}

/// The whole state in one line, "Round 3 · 5/10 · Won 2 · Lost 1 · Drawn 0".
String _longReadout(LearnAnywhereLocalizations messages, TugOfWarState state) {
  final String round = messages
      .message(LearnAnywhereMessage.gameTugOfWarRound)
      .replaceAll('{round}', '${state.round}')
      .replaceAll('{used}', '${state.roundRatings}')
      .replaceAll('{limit}', '${state.rules.roundLimit}');
  return <String>[round, ..._scoreWords(messages, state)].join(' · ');
}

/// The rounds won, lost and drawn as a trophy, a cross and an equals icon,
/// each with its count and labelled in words for screen readers.
class _IconScores extends StatelessWidget {
  const _IconScores({required this.state});

  final TugOfWarState state;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = gameReadoutStyle(context);
    final List<String> words = _scoreWords(
      LearnAnywhereLocalizations.of(context),
      state,
    );
    final double iconSize = style.fontSize! * 1.25;
    Widget score(IconData icon, int value, String label, {bool first = false}) =>
        Semantics(
          label: label,
          excludeSemantics: true,
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: first ? 0 : 8),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        score(Icons.emoji_events, state.won, words[0], first: true),
        score(Icons.close, state.lost, words[1]),
        // The Material font has no equals sign; its two bars read as one.
        score(Icons.drag_handle, state.drawn, words[2]),
      ],
    );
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

  /// One mark's side, from the readout text's size in [context].
  static double _markSize(BuildContext context) =>
      gameReadoutStyle(context).fontSize! * 0.6;

  /// The width the marks of a [roundLimit]-rating round take in [context].
  static double widthFor(BuildContext context, int roundLimit) =>
      roundLimit * _markSize(context) * 1.3;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
      theme,
    );
    final Color ring = LearnAnywhereChromeTheme.mutedForegroundOf(theme);
    final double size = _markSize(context);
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

const double _tugOfWarPad = 3;
const double _tugOfWarGap = 6;

/// How [TugOfWarPicture] lays itself out in a box of [size]: the height of
/// its figures, and the half-width of the field from the centre marker to
/// either win line.
///
/// The field is as wide as the figures make it, never wider than about
/// `winLine` figure heights a side, so a wide strip keeps the picture
/// together in its middle. A narrower box narrows the field first, then the
/// figures, before the strip gives the picture up; a lower box makes the
/// figures, and with them the field, smaller.
@visibleForTesting
({double figure, double half}) tugOfWarGeometry(Size size, int winLine) {
  const double minStep = 8;
  final double w = size.width;
  // Aspect-aware: the figures shrink before the rope's travel gets short.
  final double figure = math.max(
    10,
    math.min(
      size.height - 2 * _tugOfWarPad,
      (w / 2 - _tugOfWarPad - _tugOfWarGap - 2 * winLine * minStep) / 1.75,
    ),
  );
  // The back figure, its foot and its leaned-back head need about 1.75 of
  // its height.
  double half = (w / 2 - _tugOfWarPad - _tugOfWarGap - figure * 1.75) / 2;
  half = math.min(half, winLine * figure * 0.9);
  half = math.max(half, winLine * 4.0);
  return (figure: figure, half: half);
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
    const double pad = _tugOfWarPad;
    const double gap = _tugOfWarGap;
    final double groundY = h - pad;
    final (:double figure, :double half) = tugOfWarGeometry(size, winLine);
    final double fh = figure;
    final double sp = fh * 0.5;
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
      // A tint inside an edge of the team's colour, never a solid fill: the
      // team walks over its own flag whenever the rope leaves the middle,
      // and on a solid flag the figures' lines would melt into it.
      final double inward = x < cx ? 1 : -1;
      final double flag = h * 0.3;
      final Path flagPath = Path()
        ..moveTo(x, pad)
        ..lineTo(x + inward * flag, pad + flag / 2)
        ..lineTo(x, pad + flag)
        ..close();
      canvas
        ..drawPath(flagPath, Paint()..color = colour.withValues(alpha: 0.35))
        ..drawPath(
          flagPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.5, h * 0.025)
            ..strokeJoin = StrokeJoin.round
            ..color = colour,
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
