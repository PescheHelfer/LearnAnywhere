import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import '../theme/learn_anywhere_tokens.dart';
import 'game_palette.dart';
import 'game_strip.dart';
import 'territory_row.dart';
import 'territory_tally.dart';

/// The game strip of Territory: draws whatever [state] it is handed, and
/// reads nothing back (ADR-0009).
///
/// With room, the row of territories ([TerritoryRow]) at a fixed picture
/// size, with the counts line ([TerritoryReadout]) beneath it. A strip too
/// narrow for the row first narrows its gaps, then steps down a size; below
/// Small, in a view too short, or when told to be [compact], it shows the
/// [TerritoryCompactLine] instead (see [GameStripSizing]). A screen reader
/// hears each territory as one item, read as its tooltip, and the counts
/// line. Takes the same parameters as the Tug of War strip, so every shell
/// places either the same way.
///
/// The counts show each new state at once; the row follows a rating in one
/// segment of [segmentDuration]: the changed territory's boundaries move to
/// their new heights while its outline lights up green for a correct or red
/// for a wrong, and a rating that changed no counts (the state's last touch)
/// pulses its territory at half strength. The rating that masters a question
/// is such a change, straight to mastered (its draw comes in the same
/// state). A state handed over mid-segment cuts it short and heads for the
/// new one, the territory still on its way included. Anything else that
/// changes the board (territories appearing, leaving or growing as the
/// askable questions change, questions turning mastered or back without a
/// rating of their own) snaps. Nothing ticks or repaints once the row has
/// caught up.
class TerritoryStrip extends StatefulWidget {
  /// Creates the strip for [state], in a session view [viewHeight] tall.
  const TerritoryStrip({
    super.key,
    required this.state,
    required this.viewHeight,
    this.sizing = GameStripSizing.small,
    this.animate = true,
    this.compact = false,
  });

  /// How long the row takes to follow a rating.
  static const Duration segmentDuration = Duration(milliseconds: 350);

  /// The board as it stands.
  final TerritoryState state;

  /// The height of the session view the strip sits in, the strip included.
  final double viewHeight;

  /// How the picture's height follows [viewHeight].
  final GameStripSizing sizing;

  /// Whether the row moves to each new state; otherwise it snaps there. The
  /// platform's request for less motion snaps it too.
  final bool animate;

  /// Whether to show the compact line however much room there is.
  final bool compact;

  @override
  State<TerritoryStrip> createState() => _TerritoryStripState();
}

/// The share of a segment the glow takes to rise; it fades over the rest.
const double _glowRise = 0.15;

/// How strongly a last touch pulses, against a last change's glow.
const double _touchStrength = 0.5;

class _TerritoryStripState extends State<TerritoryStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: TerritoryStrip.segmentDuration,
  )..addStatusListener(_onStatus);

  /// Where each territory's boundaries started the running segment, as
  /// fractions of the hexagon's height; null when no segment runs.
  List<TerritoryZones?>? _from;

  /// The territory the running segment lights up, at its peak strength;
  /// null when no segment runs.
  TerritoryGlow? _lit;

  /// The picture's height at the last layout, or null when the strip showed
  /// its compact line: a strip with no row has nothing to animate.
  double? _pictureHeight;

  bool get _animates =>
      widget.animate &&
      _pictureHeight != null &&
      !MediaQuery.disableAnimationsOf(context);

  bool get _running => _from != null || _lit != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_animates) {
      _snap();
    }
  }

  @override
  void didUpdateWidget(TerritoryStrip old) {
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

  /// Drops whatever runs: the row shows the state as it stands.
  void _snap() {
    _controller.stop();
    _from = null;
    _lit = null;
  }

  /// Starts a segment from wherever the row is now to the new state, which
  /// followed [old], if a rating brought it; snaps otherwise.
  void _headFor(TerritoryState old) {
    final TerritoryState state = widget.state;
    final bool changed = _isNew(state.lastChange, old.lastChange);
    final bool touched = !changed && _isNew(state.lastTouch, old.lastTouch);
    if (!changed && !touched) {
      _snap();
      return;
    }
    // Only the marked territory moves, and one still on its way from the
    // segment this cuts short, if the board still has it in the same place
    // with the same places; the rest snap.
    final TerritoryMark mark = changed ? state.lastChange! : state.lastTouch!;
    final List<TerritoryZones?>? moving = _running ? _from : null;
    final List<TerritoryZones>? shown = _row(
      summarizeTerritory(old),
    ).fractionsAt(_pictureHeight!);
    final List<Territory> before = old.territories;
    final List<Territory> after = state.territories;
    bool moves(int i) =>
        i == mark.territory ||
        (moving != null && i < moving.length && moving[i] != null);
    _from = before.length != after.length
        ? null
        : <TerritoryZones?>[
            for (var i = 0; i < after.length; i += 1)
              before[i].places != after[i].places || shown == null || !moves(i)
                  ? null
                  : shown[i],
          ];
    _lit = TerritoryGlow(
      territory: mark.territory,
      rating: mark.rating,
      strength: changed ? 1 : _touchStrength,
    );
    _controller.forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    // The last frame already showed the rest: the boundaries arrived and the
    // glow faded out, so nothing needs painting again.
    if (status == AnimationStatus.completed) {
      _from = null;
      _lit = null;
    }
  }

  /// The row of [summary] at this moment of the running segment.
  TerritoryRow _row(TerritorySummary summary) {
    if (!_running) {
      return TerritoryRow(summary: summary);
    }
    final double t = _controller.value;
    final TerritoryGlow? lit = _lit;
    final double glowLevel = t < _glowRise
        ? t / _glowRise
        : (1 - t) / (1 - _glowRise);
    return TerritoryRow(
      summary: summary,
      from: _from,
      progress: Curves.easeInOut.transform(t),
      glow: lit == null
          ? null
          : TerritoryGlow(
              territory: lit.territory,
              rating: lit.rating,
              strength: lit.strength * glowLevel.clamp(0.0, 1.0),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TerritorySummary summary = summarizeTerritory(widget.state);
    final int count = summary.territories.length;
    double minPictureWidth(double height) =>
        TerritoryRowLayout.minWidth(count, height);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _pictureHeight = widget.sizing.pictureHeightIn(
          context,
          width: constraints.maxWidth,
          viewHeight: widget.viewHeight,
          compact: widget.compact,
          minPictureWidth: minPictureWidth,
        );
        return GameStrip(
          viewHeight: widget.viewHeight,
          sizing: widget.sizing,
          compact: widget.compact,
          minPictureWidth: minPictureWidth,
          picture: TerritoryRowBesideTally(
            summary: summary,
            row: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) => _row(summary),
            ),
          ),
          readout: TerritoryReadout(summary: summary),
          compactLine: TerritoryCompactLine(summary: summary),
        );
      },
    );
  }
}

/// Whether [mark] is newer than [before]: its counter moves on with every
/// new mark, wherever it lands.
bool _isNew(TerritoryMark? mark, TerritoryMark? before) =>
    mark != null && (before == null || mark.counter != before.counter);

/// The board counted by territory state in one line: territories, never
/// questions or attempts. Zero counts are shown, so the line does not jump.
///
/// The long form, "Claimed 3 · Advancing 2 · Contested 1 · Neutral 4", where
/// it fits; otherwise the short form, a hexagon per state like the
/// territories with its count, each read out in words to a screen reader.
/// Icons from the bundled Material font, never text glyphs. The text follows
/// the zoom.
class TerritoryReadout extends StatelessWidget {
  /// Creates the counts line of [summary].
  const TerritoryReadout({super.key, required this.summary});

  /// The board, summed up.
  final TerritorySummary summary;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = gameReadoutStyle(context);
    final String long = _countsLine(
      LearnAnywhereLocalizations.of(context),
      summary,
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool fits =
            gameReadoutWidth(context, long, style) <= constraints.maxWidth;
        final Widget line = fits
            ? Text(long, style: style, maxLines: 1)
            // Shrinks as a last resort rather than overflow: the narrowest
            // strip at a high zoom outgrows even the short form.
            : FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: _IconCounts(summary: summary),
              );
        return Align(alignment: AlignmentDirectional.centerStart, child: line);
      },
    );
  }
}

/// The compact strip of Territory: the board's territories in miniature
/// ([TerritoryMiniRow]), then the counts line ([TerritoryReadout]), long
/// where it fits, short otherwise.
///
/// The mini row is sized from the readout text, so it follows the zoom,
/// shrinks only where it would take more than half the line. Its
/// territories are too small to point at, so they carry no tooltips, and a
/// screen reader skips them: the counts beside them say what they show.
class TerritoryCompactLine extends StatelessWidget {
  /// Creates the compact line of [summary].
  const TerritoryCompactLine({super.key, required this.summary});

  /// The board, summed up.
  final TerritorySummary summary;

  @override
  Widget build(BuildContext context) {
    final double height = gameReadoutStyle(context).fontSize! * 1.3;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => Row(
        children: <Widget>[
          // Never more than half the line: in the narrowest strip at a high
          // zoom the mini row shrinks rather than crowd the counts out.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: ExcludeSemantics(
                child: TerritoryMiniRow(summary: summary, height: height),
              ),
            ),
          ),
          const SizedBox(width: LearnAnywhereTokens.gapSmall),
          Expanded(child: TerritoryReadout(summary: summary)),
        ],
      ),
    );
  }
}

/// A game of Territory summed up at the end of a session: the final row at
/// Medium size ([GameStripSizing.medium]), standing still, with its
/// tooltips and the tally beside it ([TerritoryTally]), and the counts line
/// ([TerritoryReadout]) under it. Too narrow for the tally beside the row,
/// it leaves the tally out; narrower than the Medium row needs, it shows the
/// compact line ([TerritoryCompactLine]) instead.
///
/// It takes only the width it needs, the row's with its tally or the long
/// counts line's, whichever is wider, and never more than it is given; it
/// expects a bounded width. Nothing in it moves, so it needs no repaint
/// boundary.
class TerritoryResult extends StatelessWidget {
  /// Creates the result of [summary].
  const TerritoryResult({super.key, required this.summary});

  /// The board as the session left it, summed up.
  final TerritorySummary summary;

  @override
  Widget build(BuildContext context) {
    final double height = GameStripSizing.medium.height;
    final int count = summary.territories.length;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        if (TerritoryRowLayout.minWidth(count, height) > width) {
          return SizedBox(
            width: width,
            child: TerritoryCompactLine(summary: summary),
          );
        }
        final double rowWidth = TerritoryRowLayout.fit(
          count: count,
          width: double.infinity,
          height: height,
        )!.width;
        // With the tally beside it where it fits in [width]; the row then
        // keeps its widest gaps if it can.
        final double pictureWidth =
            TerritoryRowBesideTally.widthIn(
              context,
              summary,
              width: width,
              height: height,
            ) ??
            rowWidth;
        final double lineWidth = gameReadoutWidth(
          context,
          _countsLine(LearnAnywhereLocalizations.of(context), summary),
          gameReadoutStyle(context),
        ).ceilToDouble();
        return SizedBox(
          width: math.min(width, math.max(pictureWidth, lineWidth)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                height: height,
                child: TerritoryRowBesideTally(
                  summary: summary,
                  row: TerritoryRow(summary: summary),
                ),
              ),
              const SizedBox(height: 2),
              TerritoryReadout(summary: summary),
            ],
          ),
        );
      },
    );
  }
}

/// "Claimed 3", "Advancing 2", "Contested 1" and "Neutral 4" for [summary].
List<String> _countWords(
  LearnAnywhereLocalizations messages,
  TerritorySummary summary,
) {
  return <String>[
    messages.messageWithCount(
      LearnAnywhereMessage.gameTerritoryClaimed,
      summary.claimed,
    ),
    messages.messageWithCount(
      LearnAnywhereMessage.gameTerritoryAdvancing,
      summary.advancing,
    ),
    messages.messageWithCount(
      LearnAnywhereMessage.gameTerritoryContested,
      summary.contested,
    ),
    messages.messageWithCount(
      LearnAnywhereMessage.gameTerritoryNeutral,
      summary.neutral,
    ),
  ];
}

/// The long counts line, "Claimed 3 · Advancing 2 · Contested 1 · Neutral 4",
/// for [summary].
String _countsLine(
  LearnAnywhereLocalizations messages,
  TerritorySummary summary,
) => _countWords(messages, summary).join(' · ');

/// The short form: per state a hexagon coloured like the territories in
/// it, with its count, labelled in words for screen readers. Claimed is a
/// filled green hexagon, advancing a green outline, contested a filled red
/// one and neutral a filled gray one.
class _IconCounts extends StatelessWidget {
  const _IconCounts({required this.summary});

  final TerritorySummary summary;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = gameReadoutStyle(context);
    final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
      Theme.of(context),
    );
    final List<String> words = _countWords(
      LearnAnywhereLocalizations.of(context),
      summary,
    );
    final double iconSize = style.fontSize! * 1.25;
    final List<(IconData, Color, int)> states = <(IconData, Color, int)>[
      (Icons.hexagon, palette.learner, summary.claimed),
      (Icons.hexagon_outlined, palette.learner, summary.advancing),
      (Icons.hexagon, palette.opponent, summary.contested),
      (Icons.hexagon, palette.neutral, summary.neutral),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < states.length; i += 1)
          Semantics(
            label: words[i],
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: i == 0 ? 0 : LearnAnywhereTokens.gapSmall,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(states[i].$1, size: iconSize, color: states[i].$2),
                  const SizedBox(width: 2),
                  Text('${states[i].$3}', style: style, maxLines: 1),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
