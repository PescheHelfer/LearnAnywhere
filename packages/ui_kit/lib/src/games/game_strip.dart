import 'package:flutter/material.dart';

/// The band that shows a learning session's game, shell-agnostic.
///
/// It shows and decides nothing: each game hands it what to draw. For now
/// every strip is a **compact strip**, its one line of text; the picture
/// joins it later.
class GameStrip extends StatelessWidget {
  /// Creates a strip around [compactLine].
  const GameStrip({super.key, required this.compactLine});

  /// The game's state read out in one line.
  final Widget compactLine;

  @override
  Widget build(BuildContext context) {
    // surfaceContainer, never surfaceContainerLow: Dark Blue leaves the
    // latter at the seed's grey.
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Align(alignment: Alignment.centerLeft, child: compactLine),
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
