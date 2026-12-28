import 'package:learn_anywhere_core/core.dart';

/// A **What's new** notice: the few noteworthy changes of the release that
/// introduced it, and the user guide chapter that tells more.
///
/// The program holds exactly one, [currentWhatsNewNotice]. A release that
/// brings a new notice replaces it, title, text, chapter and label together;
/// a release that brings none leaves it alone. There is no list of past
/// notices.
final class WhatsNewNotice {
  /// Creates a notice.
  const WhatsNewNotice({
    required this.label,
    required this.title,
    required this.text,
    required this.chapterFileName,
  });

  /// The version that introduced the notice, e.g. `1.6.0`, written by hand.
  ///
  /// Never derived from the build's version: a version bump alone must not
  /// make an old notice look new. Labels are only ever compared for equality,
  /// never ordered as versions.
  final String label;

  /// The notice's title in the message catalogues.
  final LearnAnywhereMessage title;

  /// The notice's text in the message catalogues.
  final LearnAnywhereMessage text;

  /// Base file name of the user guide chapter **Open the guide** opens, e.g.
  /// `16-games.md`. It opens at the chapter's top.
  final String chapterFileName;
}

/// The program's one built-in What's new notice.
///
/// Whether a release brings a new one is the developer's decision at every
/// desktop release.
const WhatsNewNotice currentWhatsNewNotice = WhatsNewNotice(
  label: '1.6.0',
  title: LearnAnywhereMessage.whatsNewTitle,
  text: LearnAnywhereMessage.whatsNewText,
  chapterFileName: '16-games.md',
);
