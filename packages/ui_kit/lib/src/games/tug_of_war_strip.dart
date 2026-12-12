import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';

import '../i18n/learn_anywhere_localizations.dart';
import '../theme/learn_anywhere_zoom.dart';
import 'game_strip.dart';

/// The game strip of Tug of War: draws whatever [state] it is handed, and
/// reads nothing back (ADR-0009).
class TugOfWarStrip extends StatelessWidget {
  /// Creates the strip for [state].
  const TugOfWarStrip({super.key, required this.state, this.shortBelow = 420});

  /// The game as it stands.
  final TugOfWarState state;

  /// The strip width, at 100 % zoom, below which the readout takes its short
  /// form. A breakpoint, so it grows with the zoom (ADR-0002).
  final double shortBelow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => GameStrip(
        compactLine: TugOfWarReadout(
          state: state,
          short:
              constraints.maxWidth <
              LearnAnywhereZoom.scaleBox(context, shortBelow),
        ),
      ),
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
        return Row(
          children: <Widget>[
            Flexible(
              child: Text(
                round(LearnAnywhereMessage.gameTugOfWarRoundShort),
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            score(Icons.emoji_events, state.won, won),
            score(Icons.close, state.lost, lost),
            // The Material font has no equals sign; its two bars read as one.
            score(Icons.drag_handle, state.drawn, drawn),
          ],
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
