import 'package:flutter/material.dart';

import '../theme/learn_anywhere_zoom.dart';

/// The learner's **picture size**: how tall the game's picture is drawn. A
/// ceiling: a session view too short for it steps down to a smaller size,
/// and below the smallest the strip is compact. The compact strip, asked
/// for, overrides it.
enum GamePictureSize {
  /// 28 px: the default.
  small(GameStripSizing.small),

  /// 40 px.
  medium(GameStripSizing.medium),

  /// 56 px.
  large(GameStripSizing.large);

  const GamePictureSize(this.sizing);

  /// The numbers this size draws the picture with.
  final GameStripSizing sizing;
}

/// The numbers that decide how tall a game's picture is drawn, and when the
/// strip gives it up for its one line of text.
///
/// Fixed heights in steps, never a share of the view: a picture shrinking
/// with the window saved only a few pixels, while the line beneath it and
/// the strip's padding stayed. A step down frees 12 to 16 px at once.
///
/// Parameters rather than constants, so each shell passes its own: [small],
/// [medium] and [large] are the desktop's, one per [GamePictureSize].
@immutable
final class GameStripSizing {
  /// Creates a sizing.
  const GameStripSizing({
    required this.height,
    required this.minViewHeight,
    required this.narrowWidth,
    this.smaller,
  });

  /// 28 px, in a session view of 560 px or more.
  static const GameStripSizing small = GameStripSizing(
    height: 28,
    minViewHeight: 560,
    narrowWidth: 280,
  );

  /// 40 px, in a session view of 680 px or more; else as [small].
  static const GameStripSizing medium = GameStripSizing(
    height: 40,
    minViewHeight: 680,
    narrowWidth: 280,
    smaller: small,
  );

  /// 56 px, in a session view of 840 px or more; else as [medium].
  static const GameStripSizing large = GameStripSizing(
    height: 56,
    minViewHeight: 840,
    narrowWidth: 280,
    smaller: medium,
  );

  /// The picture's height. Never scaled by the zoom.
  final double height;

  /// The shortest session view, strip included, this size is drawn in: the
  /// whole strip stays within about a tenth of it.
  final double minViewHeight;

  /// The strip width, at 100 % zoom, below which the strip is compact. A
  /// layout breakpoint, so it grows with the zoom (ADR-0002); the picture
  /// itself does not. Above it, a narrowing strip narrows the picture first.
  final double narrowWidth;

  /// The size to step down to in a view shorter than [minViewHeight], or
  /// null when the strip turns compact instead.
  final GameStripSizing? smaller;

  /// The picture's height in a strip [width] wide, in a session view
  /// [viewHeight] tall (strip included), or null when the strip is compact:
  /// because it is told to be, too narrow, or too short. In a view shorter
  /// than [minViewHeight] it is the largest [smaller] size the view is tall
  /// enough for.
  ///
  /// A picture that needs a certain width at each height says so with
  /// [minPictureWidth]: the largest size the view is tall enough for and
  /// the strip wide enough for wins, so a narrowing strip steps the picture
  /// down a size before it turns compact. Without it, every size shows down
  /// to [narrowWidth] at the zoom in [context], and the picture narrows
  /// itself to fit.
  double? pictureHeightIn(
    BuildContext context, {
    required double width,
    required double viewHeight,
    bool compact = false,
    double Function(double height)? minPictureWidth,
  }) {
    if (compact) {
      return null;
    }
    final double Function(double height) minWidth =
        minPictureWidth ??
        (double _) => LearnAnywhereZoom.scaleBox(context, narrowWidth);
    for (GameStripSizing? size = this; size != null; size = size.smaller) {
      if (viewHeight >= size.minViewHeight && width >= minWidth(size.height)) {
        return size.height;
      }
    }
    return null;
  }
}

/// The strip that shows a learning session's game, shell-agnostic.
///
/// It shows and decides nothing: each game hands it what to draw. With room
/// it draws the game's [picture] with the [readout] beneath it; in a short
/// or narrow session view, or whenever it is told to be [compact], it is a
/// **compact strip**, its one [compactLine].
///
/// It paints no background of its own and keeps no side margins: it sits on
/// the session's background, and the shell lines it up with the card's edges.
/// A band in the chrome's colour merged with the menu bar above it.
class GameStrip extends StatelessWidget {
  /// Creates a strip for a session view [viewHeight] tall.
  const GameStrip({
    super.key,
    required this.picture,
    required this.readout,
    required this.compactLine,
    required this.viewHeight,
    this.sizing = GameStripSizing.small,
    this.compact = false,
    this.minPictureWidth,
  });

  /// The game's picture, drawn into whatever height [sizing] gives it.
  final Widget picture;

  /// The line under the picture.
  final Widget readout;

  /// The game's state read out in one line, for the compact strip.
  final Widget compactLine;

  /// The height of the session view the strip sits in, the strip included.
  final double viewHeight;

  /// How the picture's height follows [viewHeight].
  final GameStripSizing sizing;

  /// Whether to show the compact strip however much room there is: the
  /// learner's own choice, for less picture.
  final bool compact;

  /// The width the picture needs at each height, when it cannot narrow
  /// itself into any strip wider than [GameStripSizing.narrowWidth]; see
  /// [GameStripSizing.pictureHeightIn].
  final double Function(double height)? minPictureWidth;

  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 4);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double? height = sizing.pictureHeightIn(
          context,
          width: constraints.maxWidth,
          viewHeight: viewHeight,
          compact: compact,
          minPictureWidth: minPictureWidth,
        );
        if (height == null) {
          return Padding(
            padding: _padding,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: compactLine,
            ),
          );
        }
        return Padding(
          padding: _padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Repainting the picture never repaints the card, nor the
              // other way round.
              SizedBox(
                height: height,
                child: RepaintBoundary(child: picture),
              ),
              const SizedBox(height: 2),
              readout,
            ],
          ),
        );
      },
    );
  }
}

/// The text style of every game's readout: the theme's (zoom-scaled) label
/// style in the normal foreground colour.
TextStyle gameReadoutStyle(BuildContext context) {
  final ThemeData theme = Theme.of(context);
  return theme.textTheme.labelMedium!.copyWith(
    color: theme.colorScheme.onSurface,
  );
}

/// The width [text] in [style] takes on one line, at the text scaling of
/// [context]: what a readout measures to choose its long or short form.
double gameReadoutWidth(BuildContext context, String text, TextStyle style) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}
