import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import 'game_palette.dart';
import 'game_strip.dart';

/// The game strip of Territory: draws whatever [state] it is handed, and
/// reads nothing back (ADR-0009).
///
/// With room, the row of territories ([TerritoryRow]) with the counts line
/// ([TerritoryReadout]) beneath it; in a short or narrow session view, or
/// when told to be [compact], the counts line alone (see [GameStripSizing]).
/// Takes the same parameters as the Tug of War strip, so every shell places
/// either the same way.
class TerritoryStrip extends StatelessWidget {
  /// Creates the strip for [state], in a session view [viewHeight] tall.
  const TerritoryStrip({
    super.key,
    required this.state,
    required this.viewHeight,
    this.sizing = GameStripSizing.small,
    this.animate = true,
    this.compact = false,
  });

  /// The board as it stands.
  final TerritoryState state;

  /// The height of the session view the strip sits in, the strip included.
  final double viewHeight;

  /// How the picture's height follows [viewHeight].
  final GameStripSizing sizing;

  /// Whether the row moves to each new state; otherwise it snaps there. The
  /// row snaps for now either way.
  final bool animate;

  /// Whether to show the counts line alone however much room there is.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TerritorySummary summary = summarizeTerritory(state);
    return GameStrip(
      viewHeight: viewHeight,
      sizing: sizing,
      compact: compact,
      picture: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ExcludeSemantics(child: TerritoryRow(summary: summary)),
      ),
      readout: TerritoryReadout(summary: summary),
      compactLine: TerritoryReadout(summary: summary),
    );
  }
}

/// The territories in one row from the start edge, each a pointy-topped
/// hexagon as tall as the space it is given: green from the top for its
/// correct questions, red from the bottom for its wrong ones, the neutral
/// gray between, and an outline in the text colour.
class TerritoryRow extends StatelessWidget {
  /// Creates the row of [summary]'s territories.
  const TerritoryRow({super.key, required this.summary});

  /// The board, summed up.
  final TerritorySummary summary;

  /// The gap between two territories.
  static const double gap = 6;

  /// A hexagon's width per unit of its height.
  static final double widthPerHeight = math.sqrt(3) / 2;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int count = summary.territories.length;
        final double height = constraints.maxHeight;
        final double natural = count == 0
            ? 0
            : count * height * widthPerHeight + (count - 1) * gap;
        return CustomPaint(
          size: Size(math.min(natural, constraints.maxWidth), height),
          painter: _TerritoryRowPainter(
            territories: summary.territories,
            palette: LearnAnywhereGamePalette.of(theme),
            line: theme.colorScheme.onSurface,
          ),
        );
      },
    );
  }
}

final class _TerritoryRowPainter extends CustomPainter {
  const _TerritoryRowPainter({
    required this.territories,
    required this.palette,
    required this.line,
  });

  final List<TerritoryFigures> territories;
  final LearnAnywhereGamePalette palette;

  /// The outline's colour (the text colour).
  final Color line;

  static const double _outline = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final int count = territories.length;
    if (count == 0) {
      return;
    }
    // Inset by half the outline, so the stroke stays inside the row.
    const double inset = _outline / 2;
    final double height = size.height - 2 * inset;
    // A row wider than the strip narrows its hexagons rather than overflow.
    final double width = math.min(
      height * TerritoryRow.widthPerHeight,
      (size.width - 2 * inset - (count - 1) * TerritoryRow.gap) / count,
    );
    if (width <= 0 || height <= 0) {
      return;
    }
    for (var i = 0; i < count; i += 1) {
      final TerritoryFigures figures = territories[i];
      final Rect box = Rect.fromLTWH(
        inset + i * (width + TerritoryRow.gap),
        inset,
        width,
        height,
      );
      final Path hexagon = _hexagon(box);
      canvas
        ..save()
        ..clipPath(hexagon);
      final double green = box.height * figures.correct / figures.places;
      final double red = box.height * figures.wrong / figures.places;
      canvas
        ..drawRect(box, Paint()..color = palette.neutral)
        ..drawRect(
          Rect.fromLTWH(box.left, box.top, box.width, green),
          Paint()..color = palette.learner,
        )
        ..drawRect(
          Rect.fromLTWH(box.left, box.bottom - red, box.width, red),
          Paint()..color = palette.opponent,
        )
        ..restore()
        ..drawPath(
          hexagon,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _outline
            ..strokeJoin = StrokeJoin.round
            ..color = line,
        );
    }
  }

  /// A pointy-topped hexagon filling [box].
  static Path _hexagon(Rect box) {
    final double quarter = box.height / 4;
    return Path()
      ..moveTo(box.center.dx, box.top)
      ..lineTo(box.right, box.top + quarter)
      ..lineTo(box.right, box.bottom - quarter)
      ..lineTo(box.center.dx, box.bottom)
      ..lineTo(box.left, box.bottom - quarter)
      ..lineTo(box.left, box.top + quarter)
      ..close();
  }

  @override
  bool shouldRepaint(_TerritoryRowPainter old) =>
      old.palette != palette ||
      old.line != line ||
      !_sameFigures(old.territories, territories);

  static bool _sameFigures(List<TerritoryFigures> a, List<TerritoryFigures> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i += 1) {
      if (a[i].places != b[i].places ||
          a[i].correct != b[i].correct ||
          a[i].wrong != b[i].wrong) {
        return false;
      }
    }
    return true;
  }
}

/// The board counted by territory state in one line, "Claimed 3 · Advancing
/// 2 · Contested 1 · Neutral 4": territories, never questions or attempts.
/// Zero counts are shown, so the line does not jump. A strip too narrow for
/// it shrinks it rather than overflow.
class TerritoryReadout extends StatelessWidget {
  /// Creates the counts line of [summary].
  const TerritoryReadout({super.key, required this.summary});

  /// The board, summed up.
  final TerritorySummary summary;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    String count(LearnAnywhereMessage key, int value) =>
        messages.message(key).replaceAll('{count}', '$value');
    final String line = <String>[
      count(LearnAnywhereMessage.gameTerritoryClaimed, summary.claimed),
      count(LearnAnywhereMessage.gameTerritoryAdvancing, summary.advancing),
      count(LearnAnywhereMessage.gameTerritoryContested, summary.contested),
      count(LearnAnywhereMessage.gameTerritoryNeutral, summary.neutral),
    ].join(' · ');
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(line, style: gameReadoutStyle(context), maxLines: 1),
      ),
    );
  }
}
