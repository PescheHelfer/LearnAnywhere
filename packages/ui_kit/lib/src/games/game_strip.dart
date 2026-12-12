import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/learn_anywhere_zoom.dart';

/// The numbers that decide how tall a game's picture is drawn, and when the
/// strip gives it up for its one line of text.
///
/// Parameters rather than constants, so each shell passes its own: [desktop]
/// holds the desktop's.
@immutable
final class GameStripSizing {
  /// Creates a sizing.
  const GameStripSizing({
    required this.share,
    required this.minPicture,
    required this.maxPicture,
    required this.narrowWidth,
  });

  /// The desktop's numbers: 5 % of the session view, 24 to 40 px, compact
  /// under 400 px wide.
  static const GameStripSizing desktop = GameStripSizing(
    share: 0.05,
    minPicture: 24,
    maxPicture: 40,
    narrowWidth: 400,
  );

  /// The share of the session view's height the picture takes.
  final double share;

  /// The smallest picture still drawn; a smaller one makes the strip compact.
  final double minPicture;

  /// The tallest the picture gets, however tall the view.
  final double maxPicture;

  /// The strip width, at 100 % zoom, below which the strip is compact. A
  /// layout breakpoint, so it grows with the zoom (ADR-0002); the picture
  /// itself does not.
  final double narrowWidth;

  /// The picture's height in a session view [viewHeight] tall, strip
  /// included, or null when it would be under [minPicture]. Gradual, never
  /// snapped to steps, and never scaled by the zoom.
  double? pictureHeight(double viewHeight) {
    final double height = math.min(viewHeight * share, maxPicture);
    return height < minPicture ? null : height;
  }
}

/// The band that shows a learning session's game, shell-agnostic.
///
/// It shows and decides nothing: each game hands it what to draw. With room
/// it draws the game's [picture] with the [readout] beneath it; in a short
/// or narrow session view it is a **compact strip**, its one [compactLine].
class GameStrip extends StatelessWidget {
  /// Creates a strip for a session view [viewHeight] tall.
  const GameStrip({
    super.key,
    required this.picture,
    required this.readout,
    required this.compactLine,
    required this.viewHeight,
    this.sizing = GameStripSizing.desktop,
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

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 4,
  );

  @override
  Widget build(BuildContext context) {
    // surfaceContainer, never surfaceContainerLow: Dark Blue leaves the
    // latter at the seed's grey.
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool narrow =
              constraints.maxWidth <
              LearnAnywhereZoom.scaleBox(context, sizing.narrowWidth);
          final double? height = narrow
              ? null
              : sizing.pictureHeight(viewHeight);
          if (height == null) {
            return Padding(
              padding: _padding,
              child: Align(
                alignment: Alignment.centerLeft,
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
      ),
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
