import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// What the games dialog hands back: its two switches.
typedef GamesSettings = ({bool animate, bool compact});

/// Options ▸ Games: whether games animate and whether the game strip is
/// always compact, starting from [animate] and [compact].
///
/// Completes with the learner's choice on OK, or null on Cancel.
Future<GamesSettings?> showGamesSettingsDialog(
  BuildContext context, {
  required bool animate,
  required bool compact,
}) {
  return showDialog<GamesSettings>(
    context: context,
    builder: (BuildContext context) =>
        _GamesSettingsDialog(animate: animate, compact: compact),
  );
}

final class _GamesSettingsDialog extends StatefulWidget {
  const _GamesSettingsDialog({required this.animate, required this.compact});

  final bool animate;
  final bool compact;

  @override
  State<_GamesSettingsDialog> createState() => _GamesSettingsDialogState();
}

final class _GamesSettingsDialogState extends State<_GamesSettingsDialog> {
  late bool _animate = widget.animate;
  late bool _compact = widget.compact;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return AlertDialog(
      title: Text(messages.message(LearnAnywhereMessage.gamesSettingsTitle)),
      content: SizedBox(
        width: LearnAnywhereZoom.scaleBox(context, 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SwitchListTile(
              autofocus: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                messages.message(LearnAnywhereMessage.gamesSettingsAnimate),
              ),
              value: _animate,
              onChanged: (bool value) => setState(() => _animate = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                messages.message(LearnAnywhereMessage.gamesSettingsCompact),
              ),
              value: _compact,
              onChanged: (bool value) => setState(() => _compact = value),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(
            context,
          ).pop((animate: _animate, compact: _compact)),
          child: Text(messages.message(LearnAnywhereMessage.actionOk)),
        ),
      ],
    );
  }
}
