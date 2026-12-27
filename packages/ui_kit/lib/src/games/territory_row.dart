import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import 'game_palette.dart';

/// Where a territory's zones meet, measured down from the top of its
/// hexagon, in the picture's order: mastered, correct, open, wrong.
/// [mastered] is where the mastered green ends and the correct zone begins,
/// [top] where the correct zone ends and the gray begins, [bottom] where the
/// gray ends and the red begins. An empty zone has no height, so with no
/// mastered question [mastered] is 0, and with no gray [top] and [bottom]
/// are equal.
@immutable
final class TerritoryZones {
  /// Creates the boundaries [mastered], [top] and [bottom].
  const TerritoryZones({
    this.mastered = 0,
    required this.top,
    required this.bottom,
  });

  /// The mastered zone's lower edge.
  final double mastered;

  /// The correct zone's lower edge: on a board that shows no mastery, the
  /// green's.
  final double top;

  /// The red's upper edge.
  final double bottom;

  @override
  bool operator ==(Object other) =>
      other is TerritoryZones &&
      other.mastered == mastered &&
      other.top == top &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(mastered, top, bottom);

  @override
  String toString() =>
      'TerritoryZones(mastered: $mastered, top: $top, bottom: $bottom)';
}

/// The zones of a territory of [places] questions in a pointy-topped hexagon
/// [height] tall: from the top [mastered] then [correct], from the bottom
/// [wrong], the rest open, gray between.
///
/// Each zone's area matches its share of the questions, so one correct in
/// the narrow tip is not drawn as a sliver. A zone with at least one
/// question is at least [minZone] tall (or an even share of [height], if
/// that is less), the difference taken from the largest zone.
TerritoryZones territoryZones({
  required int places,
  int mastered = 0,
  required int correct,
  required int wrong,
  required double height,
  double minZone = 3,
}) {
  if (places <= 0) {
    return TerritoryZones(top: 0, bottom: height);
  }
  final List<int> counts = <int>[
    mastered,
    correct,
    places - mastered - correct - wrong,
    wrong,
  ];
  // The upper zones measured from the top tip, the red from the bottom one;
  // the gray is whatever lies between.
  final double upper = mastered + correct == 0
      ? 0
      : _fromTip((mastered + correct) / places, height);
  final List<double> zones = <double>[
    counts[0] == 0 ? 0 : _fromTip(mastered / places, height),
    0,
    0,
    counts[3] == 0 ? 0 : _fromTip(wrong / places, height),
  ];
  if (counts[1] > 0) {
    zones[1] = upper - zones[0];
  }
  if (counts[2] > 0) {
    zones[2] = height - upper - zones[3];
  } else {
    // No gray: the lowest filled zone takes up whatever rounding left.
    final int last = counts.lastIndexWhere((int count) => count > 0);
    if (last >= 0) {
      zones[last] = height - (zones.fold<double>(0, _sum) - zones[last]);
    }
  }
  final int filled = counts.where((int count) => count > 0).length;
  final double floor = math.min(minZone, height / math.max(1, filled));
  for (var i = 0; i < zones.length; i += 1) {
    if (counts[i] == 0 || zones[i] >= floor) {
      continue;
    }
    var largest = i == 0 ? 1 : 0;
    for (var j = 0; j < zones.length; j += 1) {
      if (j != i && zones[j] > zones[largest]) {
        largest = j;
      }
    }
    zones[largest] -= floor - zones[i];
    zones[i] = floor;
  }
  return TerritoryZones(
    mastered: zones[0],
    top: zones[0] + zones[1],
    bottom: zones[0] + zones[1] + zones[2],
  );
}

double _sum(double a, double b) => a + b;

/// How far from its tip a pointy-topped hexagon [height] tall encloses
/// [share] of its area. The tip's triangle, a quarter of the height, holds a
/// sixth of the area; the straight middle half holds two thirds.
double _fromTip(double share, double height) {
  if (share >= 1) {
    return height;
  }
  if (share <= 1 / 6) {
    return height * math.sqrt(3 * share / 8);
  }
  if (share <= 5 / 6) {
    return height * (3 * share / 4 + 1 / 8);
  }
  return height - height * math.sqrt(3 * (1 - share) / 8);
}

/// Where each territory of a row sits: pointy-topped hexagons as wide as
/// [widthPerHeight] of their [height], side by side from the start edge,
/// [gap] apart.
///
/// The gap is [preferredGap] where the width allows and narrows down to
/// [minGap] where it does not; narrower still, the row does not fit at this
/// height ([fit] returns null) and the strip steps down a size. Room for the
/// glow is kept at either end ([endRoom]), so a lit outline never runs past
/// the strip's edges.
@immutable
final class TerritoryRowLayout {
  const TerritoryRowLayout._({
    required this.count,
    required this.height,
    required this.gap,
  });

  /// The gap between two territories where there is room.
  static const double preferredGap = 6;

  /// The narrowest gap before the row steps down a size.
  static const double minGap = 3;

  /// The room kept before the first territory and after the last.
  static const double endRoom = 3;

  /// A hexagon's width per unit of its height.
  static final double widthPerHeight = math.sqrt(3) / 2;

  /// The narrowest width [count] territories [height] tall fit into.
  static double minWidth(int count, double height) =>
      _width(count, height, minGap);

  /// [count] territories [height] tall laid out in [width], or null when
  /// they do not fit even at [minGap].
  static TerritoryRowLayout? fit({
    required int count,
    required double width,
    required double height,
  }) {
    // A hair of tolerance, so the width [minWidth] names always fits.
    if (width + 1e-9 < minWidth(count, height)) {
      return null;
    }
    double gap = preferredGap;
    if (count > 1 && width < _width(count, height, preferredGap)) {
      gap = math.max(
        minGap,
        (width - 2 * endRoom - count * height * widthPerHeight) / (count - 1),
      );
    }
    return TerritoryRowLayout._(count: count, height: height, gap: gap);
  }

  static double _width(int count, double height, double gap) =>
      count * height * widthPerHeight +
      math.max(0, count - 1) * gap +
      2 * endRoom;

  /// The number of territories.
  final int count;

  /// Each territory's height: the row's.
  final double height;

  /// The gap between two territories.
  final double gap;

  /// Each territory's width.
  double get territoryWidth => height * widthPerHeight;

  /// The width the row takes, its end room included.
  double get width => _width(count, height, gap);

  /// The box of territory [index], counting from 0 at the start edge.
  Rect territory(int index) => Rect.fromLTWH(
    endRoom + index * (territoryWidth + gap),
    0,
    territoryWidth,
    height,
  );

  /// A pointy-topped hexagon filling [box]: a territory's shape.
  static Path hexagon(Rect box) {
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
}

/// The territories in one row from the start edge, each a pointy-topped
/// hexagon as tall as the row is given ([TerritoryRowLayout]).
///
/// From the top a territory's mastered questions in green, then its correct
/// ones in blue (in Drill mode and Level learning; on a board that shows no
/// mastery they are green), red from the bottom for its wrong ones, the
/// neutral gray between, each zone's area its share of the questions
/// ([territoryZones]); a 1 px line in the text colour wherever two filled
/// zones meet, a 1.5 px outline in the same colour, and a
/// subtle shading, light at the top and darker at the bottom. No text,
/// numbers or texture: it has to read at 28 px.
///
/// Each territory carries what it holds ([territoryTooltip]) as a tooltip,
/// shown on hover and on long press, each zone line with its swatch
/// ([territoryTooltipSpan]), and as its screen-reader label in plain text,
/// one item per territory. While the pointer is over a territory its
/// outline is drawn 2 px wide. Territories are never focusable, so Tab and
/// the rating keys go on working however the pointer rests.
///
/// It expects a width that fits its territories at its height (the strip's
/// size decision sees to that); narrower, it keeps the narrowest gap and
/// paints past its end.
///
/// The row draws one moment: the strip animates it by handing over where
/// each territory's boundaries started ([from]), how far they have come
/// ([progress]), and which territory lights up ([glow]).
class TerritoryRow extends StatelessWidget {
  /// Creates the row of [summary]'s territories.
  const TerritoryRow({
    super.key,
    required this.summary,
    this.from,
    this.progress = 1,
    this.glow,
  });

  /// The board, summed up.
  final TerritorySummary summary;

  /// Where each territory's boundaries started from, as fractions of its
  /// hexagon's height, on their way to [summary]'s; null, or a null entry,
  /// for territories that do not move.
  final List<TerritoryZones?>? from;

  /// How far, from 0 to 1, the boundaries have come from [from].
  final double progress;

  /// The territory whose outline lights up, if any.
  final TerritoryGlow? glow;

  /// Each territory's zones as the row draws them now, in a row [height]
  /// tall: measured down from the top of its hexagon inside the outline.
  List<TerritoryZones> zonesAt(double height) {
    final double inner = height - _outline;
    final List<TerritoryZones?>? start = from;
    return <TerritoryZones>[
      for (var i = 0; i < summary.territories.length; i += 1)
        _moved(
          start == null || i >= start.length ? null : start[i],
          territoryZones(
            places: summary.territories[i].places,
            mastered: summary.territories[i].mastered,
            correct: summary.territories[i].correct,
            wrong: summary.territories[i].wrong,
            height: inner,
          ),
          inner,
        ),
    ];
  }

  /// [zonesAt] as fractions of the hexagon's height inside the outline, the
  /// form [from] takes, so a new row can start where this one is now; null
  /// when the row is too short to draw any zones.
  List<TerritoryZones>? fractionsAt(double height) {
    final double inner = height - _outline;
    if (inner <= 0) {
      return null;
    }
    return <TerritoryZones>[
      for (final TerritoryZones zones in zonesAt(height))
        TerritoryZones(
          mastered: zones.mastered / inner,
          top: zones.top / inner,
          bottom: zones.bottom / inner,
        ),
    ];
  }

  /// [to], or on its way there from the fractions [start] of [inner].
  TerritoryZones _moved(
    TerritoryZones? start,
    TerritoryZones to,
    double inner,
  ) {
    if (start == null || progress >= 1) {
      return to;
    }
    double lerp(double a, double b) => a * inner + (b - a * inner) * progress;
    return TerritoryZones(
      mastered: lerp(start.mastered, to.mastered),
      top: lerp(start.top, to.top),
      bottom: lerp(start.bottom, to.bottom),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int count = summary.territories.length;
        final double height = constraints.maxHeight;
        final TerritoryRowLayout row =
            TerritoryRowLayout.fit(
              count: count,
              width: constraints.maxWidth,
              height: height,
            ) ??
            TerritoryRowLayout.fit(
              count: count,
              width: TerritoryRowLayout.minWidth(count, height),
              height: height,
            )!;
        final Widget picture = CustomPaint(
          size: Size(math.min(row.width, constraints.maxWidth), height),
          painter: _TerritoryRowPainter(
            territories: summary.territories,
            showsMastery: summary.showsMastery,
            zones: zonesAt(height),
            glow: glow,
            row: row,
            palette: LearnAnywhereGamePalette.of(theme),
            line: theme.colorScheme.onSurface,
          ),
        );
        final LearnAnywhereGamePalette palette = LearnAnywhereGamePalette.of(
          theme,
        );
        return _TerritoryTargets(
          row: row,
          labels: <String>[
            for (final TerritoryFigures figures in summary.territories)
              territoryTooltip(
                messages,
                figures,
                showsMastery: summary.showsMastery,
              ),
          ],
          tooltips: <InlineSpan>[
            for (final TerritoryFigures figures in summary.territories)
              territoryTooltipSpan(
                messages,
                figures,
                palette,
                showsMastery: summary.showsMastery,
              ),
          ],
          line: theme.colorScheme.onSurface,
          child: picture,
        );
      },
    );
  }
}

/// A zone of a territory's hexagon, in the picture's order from the top:
/// what its questions are.
enum TerritoryZoneKind {
  /// Mastered: green, in Drill mode and Level learning only.
  mastered(
    LearnAnywhereMessage.gameTerritoryMastered,
    LearnAnywhereMessage.gameTerritoryTallyMastered,
  ),

  /// Correct: blue beside the mastered green, green on a board that shows
  /// no mastery.
  correct(
    LearnAnywhereMessage.gameTerritoryCorrect,
    LearnAnywhereMessage.gameTerritoryTallyCorrect,
  ),

  /// Open: gray, the questions not asked yet included.
  open(
    LearnAnywhereMessage.gameTerritoryOpen,
    LearnAnywhereMessage.gameTerritoryTallyOpen,
  ),

  /// Wrong: red.
  wrong(
    LearnAnywhereMessage.gameTerritoryWrong,
    LearnAnywhereMessage.gameTerritoryTallyWrong,
  );

  const TerritoryZoneKind(this.countMessage, this.wordMessage);

  /// The zone's count in words, "{count} mastered".
  final LearnAnywhereMessage countMessage;

  /// The word after the tally's count, "mastered".
  final LearnAnywhereMessage wordMessage;

  /// The zone's colour in [palette], on a board that [showsMastery] or not.
  Color colourIn(
    LearnAnywhereGamePalette palette, {
    required bool showsMastery,
  }) => switch (this) {
    TerritoryZoneKind.mastered => palette.learner,
    TerritoryZoneKind.correct =>
      showsMastery ? palette.correct : palette.learner,
    TerritoryZoneKind.open => palette.neutral,
    TerritoryZoneKind.wrong => palette.opponent,
  };

  /// The zones in the picture's order with their counts: mastered (only on a
  /// board that [showsMastery]), correct, open and wrong.
  static List<(TerritoryZoneKind, int)> counted({
    required bool showsMastery,
    required int mastered,
    required int correct,
    required int open,
    required int wrong,
  }) => <(TerritoryZoneKind, int)>[
    if (showsMastery) (TerritoryZoneKind.mastered, mastered),
    (TerritoryZoneKind.correct, correct),
    (TerritoryZoneKind.open, open),
    (TerritoryZoneKind.wrong, wrong),
  ];
}

/// A small territory in [colour], outlined in [outline] like the row: what a
/// zone looks like, in the tally and the tooltips.
///
/// Without an [outline] it takes the ambient text colour, and without a
/// [height] the ambient font size, so inside a tooltip it matches the
/// tooltip's text.
class TerritorySwatch extends StatelessWidget {
  /// Creates a swatch in [colour].
  const TerritorySwatch({
    super.key,
    required this.colour,
    this.outline,
    this.height,
  });

  /// The zone's colour.
  final Color colour;

  /// The outline's colour; null for the ambient text colour.
  final Color? outline;

  /// The swatch's height; null for the ambient font size.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final TextStyle ambient = DefaultTextStyle.of(context).style;
    final double tall =
        height ??
        MediaQuery.textScalerOf(context).scale(
          ambient.fontSize ?? Theme.of(context).textTheme.bodyMedium!.fontSize!,
        );
    return CustomPaint(
      size: Size(tall * TerritoryRowLayout.widthPerHeight, tall),
      painter: _SwatchPainter(
        colour: colour,
        outline:
            outline ?? ambient.color ?? Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

final class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.colour, required this.outline});

  final Color colour;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = (Offset.zero & size).deflate(0.5);
    if (box.isEmpty) {
      return;
    }
    final Path hexagon = TerritoryRowLayout.hexagon(box);
    canvas
      ..drawPath(hexagon, Paint()..color = colour)
      ..drawPath(
        hexagon,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round
          ..color = outline,
      );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.colour != colour || old.outline != outline;
}

/// What territory [figures] holds: its number, its questions (free places
/// included), and how many of them are in each zone, in the picture's order:
/// mastered (only on a board that [showsMastery], Drill mode and Level
/// learning), correct, open and wrong. Six lines there, five elsewhere. The
/// territory's screen-reader label, and its tooltip's text
/// ([territoryTooltipSpan]).
String territoryTooltip(
  LearnAnywhereLocalizations messages,
  TerritoryFigures figures, {
  required bool showsMastery,
}) {
  return <String>[
    ..._tooltipHead(messages, figures),
    for (final (TerritoryZoneKind zone, int count) in _zonesOf(
      figures,
      showsMastery: showsMastery,
    ))
      messages.messageWithCount(zone.countMessage, count),
  ].join('\n');
}

/// The tooltip of territory [figures]: the lines of [territoryTooltip], each
/// zone line starting with a swatch in its zone's colour from [palette]
/// ([TerritorySwatch]), outlined in the tooltip's text colour. The swatches
/// add no text: read as plain text it is [territoryTooltip].
InlineSpan territoryTooltipSpan(
  LearnAnywhereLocalizations messages,
  TerritoryFigures figures,
  LearnAnywhereGamePalette palette, {
  required bool showsMastery,
}) {
  return TextSpan(
    children: <InlineSpan>[
      TextSpan(text: _tooltipHead(messages, figures).join('\n')),
      for (final (TerritoryZoneKind zone, int count) in _zonesOf(
        figures,
        showsMastery: showsMastery,
      )) ...<InlineSpan>[
        const TextSpan(text: '\n'),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 5),
            child: TerritorySwatch(
              colour: zone.colourIn(palette, showsMastery: showsMastery),
            ),
          ),
        ),
        TextSpan(text: messages.messageWithCount(zone.countMessage, count)),
      ],
    ],
  );
}

/// The tooltip's first two lines: the territory's number and its questions.
List<String> _tooltipHead(
  LearnAnywhereLocalizations messages,
  TerritoryFigures figures,
) => <String>[
  messages
      .message(LearnAnywhereMessage.gameTerritoryNumber)
      .replaceAll('{number}', '${figures.number}'),
  if (figures.places == 1)
    messages.message(LearnAnywhereMessage.gameTerritoryOneQuestion)
  else
    messages.messageWithCount(
      LearnAnywhereMessage.gameTerritoryQuestions,
      figures.places,
    ),
];

List<(TerritoryZoneKind, int)> _zonesOf(
  TerritoryFigures figures, {
  required bool showsMastery,
}) => TerritoryZoneKind.counted(
  showsMastery: showsMastery,
  mastered: figures.mastered,
  correct: figures.correct,
  open: figures.open,
  wrong: figures.wrong,
);

/// Lays a target over each territory of [row] for its tooltip, its
/// screen-reader label and the pointer, and draws the hovered territory's
/// outline over [child], the row's picture.
class _TerritoryTargets extends StatefulWidget {
  const _TerritoryTargets({
    required this.row,
    required this.labels,
    required this.tooltips,
    required this.line,
    required this.child,
  });

  final TerritoryRowLayout row;

  /// Each territory's screen-reader label.
  final List<String> labels;

  /// Each territory's tooltip, its label with swatches.
  final List<InlineSpan> tooltips;

  /// The colour of the hover outline (the text colour).
  final Color line;

  final Widget child;

  @override
  State<_TerritoryTargets> createState() => _TerritoryTargetsState();
}

class _TerritoryTargetsState extends State<_TerritoryTargets> {
  /// The territory under the pointer, if any.
  int? _hovered;

  void _hover(int? index) {
    if (_hovered != index) {
      setState(() => _hovered = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? hovered = _hovered;
    return Stack(
      // The picture may paint past its box (the glow, a row narrower than
      // it needs): nothing is cut off here.
      clipBehavior: Clip.none,
      children: <Widget>[
        widget.child,
        if (hovered != null && hovered < widget.labels.length)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _TerritoryHoverPainter(
                  box: widget.row.territory(hovered),
                  line: widget.line,
                ),
              ),
            ),
          ),
        for (var i = 0; i < widget.labels.length; i += 1)
          Positioned.fromRect(
            rect: widget.row.territory(i),
            child: Semantics(
              container: true,
              label: widget.labels[i],
              child: MouseRegion(
                onEnter: (_) => _hover(i),
                onExit: (_) {
                  if (_hovered == i) {
                    _hover(null);
                  }
                },
                child: Tooltip(
                  richMessage: widget.tooltips[i],
                  // The label above says it once.
                  excludeFromSemantics: true,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The width of the hovered territory's outline.
const double _hoverOutline = 2;

/// Draws the outline of the territory in [box] [_hoverOutline] wide in the
/// text colour, inside the box, over its usual outline.
final class _TerritoryHoverPainter extends CustomPainter {
  const _TerritoryHoverPainter({required this.box, required this.line});

  final Rect box;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect inside = box.deflate(_hoverOutline / 2);
    if (inside.isEmpty) {
      return;
    }
    canvas.drawPath(
      TerritoryRowLayout.hexagon(inside),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _hoverOutline
        ..strokeJoin = StrokeJoin.round
        ..color = line,
    );
  }

  @override
  bool shouldRepaint(_TerritoryHoverPainter old) =>
      old.box != box || old.line != line;
}

/// The width of a territory's outline.
const double _outline = 1.5;

/// How much wider a fully lit outline is ([TerritoryGlow]).
const double _glowGrowth = 2.5;

/// A territory's outline lit up for a rating: green for a correct, red for
/// a wrong, growing by up to 2.5 px with its [strength].
@immutable
final class TerritoryGlow {
  /// Creates the glow of [territory] for [rating] at [strength].
  const TerritoryGlow({
    required this.territory,
    required this.rating,
    required this.strength,
  });

  /// The territory's position in the row, counting from 0.
  final int territory;

  /// Correct lights it green, wrong red.
  final AttemptRating rating;

  /// From 0, unlit, to 1, fully lit.
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is TerritoryGlow &&
      other.territory == territory &&
      other.rating == rating &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(territory, rating, strength);

  @override
  String toString() =>
      'TerritoryGlow(territory: $territory, rating: $rating, '
      'strength: $strength)';
}

/// The width of the line between two zones.
const double _separator = 1;

final class _TerritoryRowPainter extends CustomPainter {
  const _TerritoryRowPainter({
    required this.territories,
    required this.showsMastery,
    required this.zones,
    required this.row,
    required this.palette,
    required this.line,
    this.glow,
  });

  /// The territory lit up, if any.
  final TerritoryGlow? glow;

  final List<TerritoryFigures> territories;

  /// Whether correct questions are drawn blue, beside the mastered green.
  final bool showsMastery;

  /// Each territory's zones, in the height of its hexagon inside the
  /// outline.
  final List<TerritoryZones> zones;

  final TerritoryRowLayout row;
  final LearnAnywhereGamePalette palette;

  /// The colour of the outlines and the lines between zones (the text
  /// colour).
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < territories.length; i += 1) {
      final TerritoryFigures figures = territories[i];
      // The outline stays inside the territory's box.
      final Rect box = row.territory(i).deflate(_outline / 2);
      if (box.isEmpty) {
        continue;
      }
      final Path hexagon = TerritoryRowLayout.hexagon(box);
      final TerritoryZones edges = _offset(zones[i], box.top);
      canvas
        ..save()
        ..clipPath(hexagon);
      _fill(canvas, box, figures, edges, palette, showsMastery: showsMastery);
      canvas.drawRect(
        box,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0x38FFFFFF),
              Color(0x00FFFFFF),
              Color(0x00000000),
              Color(0x29000000),
            ],
            stops: <double>[0, 0.45, 0.55, 1],
          ).createShader(box),
      );
      final Paint separator = Paint()
        ..color = line
        ..strokeWidth = _separator;
      // A line under every filled zone but the lowest: wherever two meet.
      final List<(int, double)> filled = <(int, double)>[
        (figures.mastered, edges.mastered),
        (figures.correct, edges.top),
        (figures.open, edges.bottom),
        (figures.wrong, box.bottom),
      ].where(((int, double) zone) => zone.$1 > 0).toList();
      for (var z = 0; z < filled.length - 1; z += 1) {
        final double y = filled[z].$2;
        canvas.drawLine(Offset(box.left, y), Offset(box.right, y), separator);
      }
      canvas
        ..restore()
        ..drawPath(
          hexagon,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _outline
            ..strokeJoin = StrokeJoin.round
            ..color = line,
        );
      _paintGlow(canvas, i, hexagon);
    }
  }

  /// Lights up the outline of territory [index], if it is the one glowing.
  void _paintGlow(Canvas canvas, int index, Path hexagon) {
    final TerritoryGlow? lit = glow;
    if (lit == null || lit.territory != index || lit.strength <= 0) {
      return;
    }
    final Color colour = lit.rating == AttemptRating.wrong
        ? palette.opponent
        : palette.learner;
    canvas.drawPath(
      hexagon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _outline + _glowGrowth * lit.strength
        ..strokeJoin = StrokeJoin.round
        ..color = colour.withValues(alpha: colour.a * lit.strength),
    );
  }

  @override
  bool shouldRepaint(_TerritoryRowPainter old) =>
      old.glow != glow ||
      old.showsMastery != showsMastery ||
      old.palette != palette ||
      old.line != line ||
      old.row.gap != row.gap ||
      old.row.height != row.height ||
      !listEquals(old.zones, zones) ||
      !_sameFigures(old.territories, territories);
}

/// [zones] moved down by [by], into the coordinates of a box.
TerritoryZones _offset(TerritoryZones zones, double by) => TerritoryZones(
  mastered: by + zones.mastered,
  top: by + zones.top,
  bottom: by + zones.bottom,
);

/// Fills [box], clipped to its hexagon, with the zones of [figures] at
/// [edges] (in the box's coordinates): green down to the mastered edge, then
/// the correct zone down to the top edge, blue on a board that [showsMastery]
/// and green otherwise, red up from the bottom edge, gray between. The gray
/// goes under the whole box first, so no seam of background shows where two
/// zones meet.
void _fill(
  Canvas canvas,
  Rect box,
  TerritoryFigures figures,
  TerritoryZones edges,
  LearnAnywhereGamePalette palette, {
  required bool showsMastery,
}) {
  Paint paint(TerritoryZoneKind zone) =>
      Paint()..color = zone.colourIn(palette, showsMastery: showsMastery);
  canvas.drawRect(box, paint(TerritoryZoneKind.open));
  if (figures.mastered > 0) {
    canvas.drawRect(
      Rect.fromLTRB(box.left, box.top, box.right, edges.mastered),
      paint(TerritoryZoneKind.mastered),
    );
  }
  if (figures.correct > 0) {
    canvas.drawRect(
      Rect.fromLTRB(box.left, edges.mastered, box.right, edges.top),
      paint(TerritoryZoneKind.correct),
    );
  }
  if (figures.wrong > 0) {
    canvas.drawRect(
      Rect.fromLTRB(box.left, edges.bottom, box.right, box.bottom),
      paint(TerritoryZoneKind.wrong),
    );
  }
}

bool _sameFigures(List<TerritoryFigures> a, List<TerritoryFigures> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i += 1) {
    if (a[i].places != b[i].places ||
        a[i].mastered != b[i].mastered ||
        a[i].correct != b[i].correct ||
        a[i].wrong != b[i].wrong) {
      return false;
    }
  }
  return true;
}

/// The board's territories in miniature, for the compact line: as tall as
/// [height], [gap] apart, filled like the row's but with no lines, outline
/// or shading, which would not read at this size.
class TerritoryMiniRow extends StatelessWidget {
  /// Creates the mini row of [summary]'s territories, [height] tall.
  const TerritoryMiniRow({
    super.key,
    required this.summary,
    required this.height,
  });

  /// The space between two mini territories.
  static const double gap = 2;

  /// The board, summed up.
  final TerritorySummary summary;

  /// Each mini territory's height.
  final double height;

  @override
  Widget build(BuildContext context) {
    final int count = summary.territories.length;
    final double width = height * TerritoryRowLayout.widthPerHeight;
    return CustomPaint(
      size: Size(count * width + math.max(0, count - 1) * gap, height),
      painter: _TerritoryMiniPainter(
        territories: summary.territories,
        showsMastery: summary.showsMastery,
        palette: LearnAnywhereGamePalette.of(Theme.of(context)),
      ),
    );
  }
}

final class _TerritoryMiniPainter extends CustomPainter {
  const _TerritoryMiniPainter({
    required this.territories,
    required this.showsMastery,
    required this.palette,
  });

  final List<TerritoryFigures> territories;
  final bool showsMastery;
  final LearnAnywhereGamePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final double height = size.height;
    final double width = height * TerritoryRowLayout.widthPerHeight;
    for (var i = 0; i < territories.length; i += 1) {
      final TerritoryFigures figures = territories[i];
      final Rect box = Rect.fromLTWH(
        i * (width + TerritoryMiniRow.gap),
        0,
        width,
        height,
      );
      final TerritoryZones zones = territoryZones(
        places: figures.places,
        mastered: figures.mastered,
        correct: figures.correct,
        wrong: figures.wrong,
        height: height,
      );
      canvas
        ..save()
        ..clipPath(TerritoryRowLayout.hexagon(box));
      _fill(canvas, box, figures, zones, palette, showsMastery: showsMastery);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TerritoryMiniPainter old) =>
      old.palette != palette ||
      old.showsMastery != showsMastery ||
      !_sameFigures(old.territories, territories);
}
