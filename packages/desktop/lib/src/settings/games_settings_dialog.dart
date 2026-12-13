import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// What the games dialog hands back: its two switches and the picture size.
typedef GamesSettings = ({bool animate, bool compact, GamePictureSize size});

/// Options ▸ Games: whether games animate, whether the game strip is always
/// compact, and how tall its picture may grow, starting from [animate],
/// [compact] and [size].
///
/// Completes with the learner's choice on OK, or null on Cancel.
Future<GamesSettings?> showGamesSettingsDialog(
  BuildContext context, {
  required bool animate,
  required bool compact,
  required GamePictureSize size,
}) {
  return showDialog<GamesSettings>(
    context: context,
    builder: (BuildContext context) =>
        _GamesSettingsDialog(animate: animate, compact: compact, size: size),
  );
}

final class _GamesSettingsDialog extends StatefulWidget {
  const _GamesSettingsDialog({
    required this.animate,
    required this.compact,
    required this.size,
  });

  final bool animate;
  final bool compact;
  final GamePictureSize size;

  @override
  State<_GamesSettingsDialog> createState() => _GamesSettingsDialogState();
}

final class _GamesSettingsDialogState extends State<_GamesSettingsDialog> {
  late bool _animate = widget.animate;
  late bool _compact = widget.compact;
  late GamePictureSize _size = widget.size;

  static LearnAnywhereMessage _sizeLabel(GamePictureSize size) =>
      switch (size) {
        GamePictureSize.small => LearnAnywhereMessage.gamesSettingsPictureSmall,
        GamePictureSize.medium =>
          LearnAnywhereMessage.gamesSettingsPictureMedium,
        GamePictureSize.large => LearnAnywhereMessage.gamesSettingsPictureLarge,
      };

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
            const SizedBox(height: LearnAnywhereTokens.gapMedium),
            // The compact strip draws no picture, so its size has nothing to
            // say while the switch above is on; the choice is kept for later.
            DropdownButtonFormField<GamePictureSize>(
              key: const Key('gamesPictureSize'),
              initialValue: _size,
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                border: const OutlineInputBorder(),
                labelText: messages.message(
                  LearnAnywhereMessage.gamesSettingsPictureSize,
                ),
              ),
              items: <DropdownMenuItem<GamePictureSize>>[
                for (final GamePictureSize size in GamePictureSize.values)
                  DropdownMenuItem<GamePictureSize>(
                    value: size,
                    child: Text(messages.message(_sizeLabel(size))),
                  ),
              ],
              onChanged: _compact
                  ? null
                  : (GamePictureSize? value) {
                      if (value != null) {
                        setState(() => _size = value);
                      }
                    },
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
          ).pop((animate: _animate, compact: _compact, size: _size)),
          child: Text(messages.message(LearnAnywhereMessage.actionOk)),
        ),
      ],
    );
  }
}
