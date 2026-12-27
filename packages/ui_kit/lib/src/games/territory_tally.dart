import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import '../theme/learn_anywhere_tokens.dart';
import 'game_palette.dart';
import 'game_strip.dart';
import 'territory_row.dart';

/// The board's questions per zone ([TerritoryZoneKind.counted]), summed
/// over its territories: they add up to the board's questions.
List<(TerritoryZoneKind, int)> _boardZones(TerritorySummary summary) {
  var mastered = 0;
  var correct = 0;
  var open = 0;
  var wrong = 0;
  for (final TerritoryFigures figures in summary.territories) {
    mastered += figures.mastered;
    correct += figures.correct;
    open += figures.open;
    wrong += figures.wrong;
  }
  return TerritoryZoneKind.counted(
    showsMastery: summary.showsMastery,
    mastered: mastered,
    correct: correct,
    open: open,
    wrong: wrong,
  );
}

/// The tally's one screen-reader label, "Questions: 11 mastered, 11 correct,
/// 9 open, 9 wrong".
String territoryTallyLabel(
  LearnAnywhereLocalizations messages,
  TerritorySummary summary,
) => messages
    .message(LearnAnywhereMessage.gameTerritoryTally)
    .replaceAll(
      '{zones}',
      <String>[
        for (final (TerritoryZoneKind zone, int count) in _boardZones(summary))
          messages.messageWithCount(zone.countMessage, count),
      ].join(', '),
    );

/// How the tally lays out at one picture height, measured before it is
/// built so the strip can tell whether it fits beside the row.
final class _TallyLayout {
  _TallyLayout._({
    required this.columns,
    required this.style,
    required this.lineHeight,
    required this.numberWidth,
    required this.swatchHeight,
    required this.width,
  });

  /// Room between a swatch and its count.
  static const double afterSwatch = 5;

  /// Room between a count and its word.
  static const double afterNumber = 4;

  /// Room between two columns, or two entries on one line.
  static const double columnGap = 14;

  /// The tally of [summary] in a picture [height] tall; null when not even
  /// one line of its text fits that height.
  static _TallyLayout? measure(
    BuildContext context,
    TerritorySummary summary,
    double height,
  ) {
    final TextStyle style = gameReadoutStyle(
      context,
    ).copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]);
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final List<(TerritoryZoneKind, int)> zones = _boardZones(summary);
    final int questions = zones.fold(
      0,
      (int sum, (TerritoryZoneKind, int) zone) => sum + zone.$2,
    );
    final double lineHeight = _measure(context, '0', style).height;
    if (lineHeight > height) {
      return null;
    }
    // The counts take the width of the board's question count, so the words
    // stay put while the counts change.
    final double numberWidth = _measure(context, '$questions', style).width;
    final double swatch = (lineHeight * 0.8).roundToDouble();
    final List<_TallyEntry> entries = <_TallyEntry>[
      for (final (TerritoryZoneKind zone, int count) in zones)
        _TallyEntry(
          zone: zone,
          count: count,
          word: messages.message(zone.wordMessage),
        ),
    ];
    final int rows = 2 * lineHeight <= height ? 2 : 1;
    final List<List<_TallyEntry>> columns = <List<_TallyEntry>>[
      for (var i = 0; i < entries.length; i += rows)
        entries.sublist(i, math.min(i + rows, entries.length)),
    ];
    double entryWidth(_TallyEntry entry) =>
        swatch * TerritoryRowLayout.widthPerHeight +
        afterSwatch +
        numberWidth +
        afterNumber +
        _measure(context, entry.word, style).width;
    final double width =
        columns
            .map(
              (List<_TallyEntry> column) =>
                  column.map(entryWidth).reduce(math.max),
            )
            .reduce((double a, double b) => a + b) +
        columnGap * (columns.length - 1);
    return _TallyLayout._(
      columns: columns,
      style: style,
      lineHeight: lineHeight,
      numberWidth: numberWidth,
      swatchHeight: swatch,
      // A pixel to spare, so rounding never makes the text overflow it.
      width: width.ceilToDouble() + 1,
    );
  }

  static Size _measure(BuildContext context, String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final Size size = painter.size;
    painter.dispose();
    return size;
  }

  /// The entries column by column, in zone order.
  final List<List<_TallyEntry>> columns;
  final TextStyle style;
  final double lineHeight;
  final double numberWidth;

  /// Each swatch's height, a little less than a line's.
  final double swatchHeight;

  /// The width the tally takes.
  final double width;
}

final class _TallyEntry {
  const _TallyEntry({
    required this.zone,
    required this.count,
    required this.word,
  });

  final TerritoryZoneKind zone;
  final int count;
  final String word;
}

/// The legend beside the row: the board's questions counted per zone, each
/// count with a swatch in its zone's colour ([TerritorySwatch]), "11
/// mastered · 11 correct · 9 open · 9 wrong". Four entries on a board that
/// shows mastery (Drill mode and Level learning), three elsewhere, correct
/// in green; open counts the questions not asked yet too, so the counts add
/// up to the board's questions.
///
/// Each count is right-aligned in the width of the board's question count,
/// so the words stay put as the counts change, in the readout's text style
/// with tabular figures. In two rows, filled column by column, where two
/// lines fit in the picture [height], in one line otherwise; where not even
/// one line fits, there is no tally ([widthFor] is null). A screen reader
/// reads it as one item ([territoryTallyLabel]); it never takes the focus.
class TerritoryTally extends StatelessWidget {
  /// Creates the tally of [summary] for a picture [height] tall.
  const TerritoryTally({super.key, required this.summary, required this.height})
    : _layout = null;

  const TerritoryTally._laidOut(this.summary, this.height, this._layout);

  /// The room between the row and the tally.
  static const double gap = LearnAnywhereTokens.gapMedium;

  /// The board, summed up.
  final TerritorySummary summary;

  /// The picture's height, which decides between two rows and one line.
  final double height;

  /// The layout measured for [summary] at [height], if measured already.
  final _TallyLayout? _layout;

  /// The width the tally of [summary] takes beside a picture [height] tall,
  /// or null when its text does not fit that height.
  static double? widthFor(
    BuildContext context,
    TerritorySummary summary,
    double height,
  ) => _TallyLayout.measure(context, summary, height)?.width;

  @override
  Widget build(BuildContext context) {
    final _TallyLayout? layout =
        _layout ?? _TallyLayout.measure(context, summary, height);
    if (layout == null) {
      return const SizedBox.shrink();
    }
    final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
      Theme.of(context),
    );
    final Color outline = Theme.of(context).colorScheme.onSurface;
    Widget entry(_TallyEntry entry) => SizedBox(
      height: layout.lineHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TerritorySwatch(
            colour: entry.zone.colourIn(
              palette,
              showsMastery: summary.showsMastery,
            ),
            outline: outline,
            height: layout.swatchHeight,
          ),
          const SizedBox(width: _TallyLayout.afterSwatch),
          SizedBox(
            width: layout.numberWidth,
            child: Text(
              '${entry.count}',
              style: layout.style,
              textAlign: TextAlign.end,
              maxLines: 1,
              softWrap: false,
            ),
          ),
          const SizedBox(width: _TallyLayout.afterNumber),
          Text(entry.word, style: layout.style, maxLines: 1, softWrap: false),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: territoryTallyLabel(
        LearnAnywhereLocalizations.of(context),
        summary,
      ),
      child: ExcludeSemantics(
        child: SizedBox(
          width: layout.width,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < layout.columns.length; i += 1) ...<Widget>[
                if (i > 0) const SizedBox(width: _TallyLayout.columnGap),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final _TallyEntry e in layout.columns[i]) entry(e),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// [row], the row of [summary]'s territories, at the start edge, with the
/// tally ([TerritoryTally]) beside it, vertically centred, [TerritoryTally.gap]
/// after it, where the row still fits beside it at the height it is given,
/// its gaps narrowed if need be. Otherwise the tally gives way: it never
/// decides the picture's size.
class TerritoryRowBesideTally extends StatelessWidget {
  /// Creates the slot for [row], the row of [summary].
  const TerritoryRowBesideTally({
    super.key,
    required this.summary,
    required this.row,
  });

  /// The board, summed up.
  final TerritorySummary summary;

  /// The row of [summary]'s territories.
  final Widget row;

  /// The width the row of [summary] and the tally beside it take in [width]
  /// at [height], or null when the tally does not fit there.
  static double? widthIn(
    BuildContext context,
    TerritorySummary summary, {
    required double width,
    required double height,
  }) {
    final (_TallyLayout, double)? fit = _fit(context, summary, width, height);
    return fit == null ? null : fit.$2 + TerritoryTally.gap + fit.$1.width;
  }

  /// The tally's layout and the row's width beside it, or null.
  static (_TallyLayout, double)? _fit(
    BuildContext context,
    TerritorySummary summary,
    double width,
    double height,
  ) {
    final int count = summary.territories.length;
    final _TallyLayout? tally = count == 0
        ? null
        : _TallyLayout.measure(context, summary, height);
    if (tally == null) {
      return null;
    }
    final TerritoryRowLayout? row = TerritoryRowLayout.fit(
      count: count,
      width: width - TerritoryTally.gap - tally.width,
      height: height,
    );
    return row == null ? null : (tally, row.width);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double height = constraints.maxHeight;
        final (_TallyLayout, double)? fit = _fit(
          context,
          summary,
          constraints.maxWidth,
          height,
        );
        if (fit == null) {
          return Align(alignment: AlignmentDirectional.centerStart, child: row);
        }
        return Row(
          children: <Widget>[
            SizedBox(width: fit.$2, height: height, child: row),
            const SizedBox(width: TerritoryTally.gap),
            TerritoryTally._laidOut(summary, height, fit.$1),
          ],
        );
      },
    );
  }
}
