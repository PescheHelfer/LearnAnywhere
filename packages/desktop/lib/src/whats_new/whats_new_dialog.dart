import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

import 'whats_new_notice.dart';

/// Shows [notice] as the **What's new** dialog: its title, its text, and the
/// buttons **Open the guide** and **Close**.
///
/// Resolves to true when the learner chose **Open the guide**; the caller
/// then opens the user guide at [WhatsNewNotice.chapterFileName], so the
/// guide is the same dialog as Help ▸ User guide and F1 open. **Close**, Esc
/// and a tap outside resolve to false. Showing the notice records nothing:
/// whether it counts as seen is the caller's business.
Future<bool> showWhatsNewDialog({
  required BuildContext context,
  required WhatsNewNotice notice,
}) async {
  final bool? openGuide = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => _WhatsNewDialog(notice: notice),
  );
  return openGuide ?? false;
}

final class _WhatsNewDialog extends StatelessWidget {
  const _WhatsNewDialog({required this.notice});

  final WhatsNewNotice notice;

  /// Width of the text at normal zoom. A short, readable line; it grows with
  /// the zoom level, and the dialog still keeps to a smaller window.
  static const double _textWidth = 440;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return AlertDialog(
      // The title scrolls with the text: in a small window at a large zoom
      // level the title and the buttons alone nearly fill the dialog, and the
      // buttons must stay in view.
      scrollable: true,
      title: Text(messages.message(notice.title)),
      content: SizedBox(
        width: LearnAnywhereZoom.scaleBox(context, _textWidth),
        child: Text.rich(_withBoldLabels(messages.message(notice.text))),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(messages.message(LearnAnywhereMessage.whatsNewOpenGuide)),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(messages.message(LearnAnywhereMessage.actionClose)),
        ),
      ],
    );
  }
}

/// Splits [text] at its `**` markers into plain and bold runs, so the labels
/// the notice names stand out the way the user guide shows them.
TextSpan _withBoldLabels(String text) {
  final List<String> runs = text.split('**');
  return TextSpan(
    children: <InlineSpan>[
      for (int i = 0; i < runs.length; i++)
        if (runs[i].isNotEmpty)
          TextSpan(
            text: runs[i],
            style: i.isOdd ? const TextStyle(fontWeight: FontWeight.bold) : null,
          ),
    ],
  );
}
