import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

/// Lets the learner pick a folder, starting at [current]; null when cancelled.
typedef ExampleFolderPicker = Future<String?> Function(String current);

/// Shows **Help ▸ Copy examples…**: the folder the examples will be copied
/// to, with a way to change it. Returns the chosen folder, or null when the
/// learner cancels.
Future<String?> showCopyExamplesDialog({
  required BuildContext context,
  required String initialDestination,
  required ExampleFolderPicker pickFolder,
}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) => _CopyExamplesDialog(
      initialDestination: initialDestination,
      pickFolder: pickFolder,
    ),
  );
}

final class _CopyExamplesDialog extends StatefulWidget {
  const _CopyExamplesDialog({
    required this.initialDestination,
    required this.pickFolder,
  });

  final String initialDestination;
  final ExampleFolderPicker pickFolder;

  @override
  State<_CopyExamplesDialog> createState() => _CopyExamplesDialogState();
}

final class _CopyExamplesDialogState extends State<_CopyExamplesDialog> {
  late String _destination = widget.initialDestination;

  Future<void> _change() async {
    final String? picked = await widget.pickFolder(_destination);
    if (picked != null && mounted) {
      setState(() => _destination = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return AlertDialog(
      title: Text(messages.message(LearnAnywhereMessage.copyExamplesTitle)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(messages.message(LearnAnywhereMessage.copyExamplesBody)),
          const SizedBox(height: 12),
          _FolderLine(
            key: const ValueKey<String>('copyExamplesDestination'),
            folder: _destination,
            onChange: _change,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
        ),
        FilledButton(
          key: const ValueKey<String>('copyExamplesCopy'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(_destination),
          child: Text(messages.message(LearnAnywhereMessage.copyExamplesCopy)),
        ),
      ],
    );
  }
}

/// What to do when the examples are already in the chosen folder.
enum ExampleConflictChoice {
  /// Write the bundled files over the existing ones.
  replace,

  /// Keep the existing files and open the deck as it is.
  openExisting,
}

/// Asks what to do with examples already in the folder; null cancels.
///
/// Replacing is never the default: the example deck stores the learner's
/// difficult-unit flags, and the bundled copy would wipe them.
Future<ExampleConflictChoice?> showExampleConflictDialog(BuildContext context) {
  final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
    context,
  );
  return showDialog<ExampleConflictChoice>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(
        messages.message(LearnAnywhereMessage.copyExamplesConflictTitle),
      ),
      content: Text(
        messages.message(LearnAnywhereMessage.copyExamplesConflictBody),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
        ),
        TextButton(
          key: const ValueKey<String>('copyExamplesReplace'),
          onPressed: () =>
              Navigator.of(context).pop(ExampleConflictChoice.replace),
          child: Text(
            messages.message(LearnAnywhereMessage.copyExamplesReplace),
          ),
        ),
        FilledButton(
          key: const ValueKey<String>('copyExamplesOpenExisting'),
          autofocus: true,
          onPressed: () =>
              Navigator.of(context).pop(ExampleConflictChoice.openExisting),
          child: Text(
            messages.message(LearnAnywhereMessage.copyExamplesOpenExisting),
          ),
        ),
      ],
    ),
  );
}

/// The learner's answer to the welcome dialog. Closing the dialog without
/// one is a null answer: ask again at the next start.
sealed class WelcomeAnswer {
  const WelcomeAnswer();
}

/// The learner accepted [folder] as their Start folder.
final class WelcomeAccepted extends WelcomeAnswer {
  /// Creates the answer.
  const WelcomeAccepted({required this.folder, required this.copyExamples});

  /// The folder to create and use as Start folder.
  final String folder;

  /// Whether to copy the examples into it and open the example deck.
  final bool copyExamples;
}

/// The learner asked never to be shown the welcome dialog again.
final class WelcomeDeclined extends WelcomeAnswer {
  /// Creates the answer.
  const WelcomeDeclined();
}

/// Shows the first-start welcome: the proposed Start folder, a way to change
/// it, and an offer to copy the examples.
Future<WelcomeAnswer?> showWelcomeDialog({
  required BuildContext context,
  required String proposedFolder,
  required ExampleFolderPicker pickFolder,
}) {
  return showDialog<WelcomeAnswer>(
    context: context,
    builder: (BuildContext context) =>
        _WelcomeDialog(proposedFolder: proposedFolder, pickFolder: pickFolder),
  );
}

final class _WelcomeDialog extends StatefulWidget {
  const _WelcomeDialog({required this.proposedFolder, required this.pickFolder});

  final String proposedFolder;
  final ExampleFolderPicker pickFolder;

  @override
  State<_WelcomeDialog> createState() => _WelcomeDialogState();
}

final class _WelcomeDialogState extends State<_WelcomeDialog> {
  late String _folder = widget.proposedFolder;
  bool _copyExamples = true;

  Future<void> _change() async {
    final String? picked = await widget.pickFolder(_folder);
    if (picked != null && mounted) {
      setState(() => _folder = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    return AlertDialog(
      title: Text(messages.message(LearnAnywhereMessage.welcomeTitle)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(messages.message(LearnAnywhereMessage.welcomeBody)),
          const SizedBox(height: 12),
          _FolderLine(
            key: const ValueKey<String>('welcomeFolder'),
            folder: _folder,
            onChange: _change,
          ),
          const SizedBox(height: 8),
          Text(
            messages.message(LearnAnywhereMessage.welcomeHint),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            key: const ValueKey<String>('welcomeCopyExamples'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _copyExamples,
            onChanged: (bool? value) =>
                setState(() => _copyExamples = value ?? false),
            title: Text(
              messages.message(LearnAnywhereMessage.welcomeCopyExamples),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('welcomeDontAskAgain'),
          onPressed: () => Navigator.of(context).pop(const WelcomeDeclined()),
          child: Text(
            messages.message(LearnAnywhereMessage.welcomeDontAskAgain),
          ),
        ),
        FilledButton(
          key: const ValueKey<String>('welcomeOk'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(
            WelcomeAccepted(folder: _folder, copyExamples: _copyExamples),
          ),
          child: Text(messages.message(LearnAnywhereMessage.actionOk)),
        ),
      ],
    );
  }
}

/// A folder path with a **Change…** button beside it.
final class _FolderLine extends StatelessWidget {
  const _FolderLine({super.key, required this.folder, required this.onChange});

  final String folder;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    return Row(
      children: <Widget>[
        Expanded(
          child: SelectableText(
            folder,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: onChange,
          child: Text(messages.message(LearnAnywhereMessage.copyExamplesChange)),
        ),
      ],
    );
  }
}
