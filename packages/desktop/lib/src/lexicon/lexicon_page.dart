import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:learn_anywhere_core/core.dart';
import 'package:learn_anywhere_ui_kit/learn_anywhere_ui_kit.dart';

import '../file_operations/desktop_file_service.dart';
import '../widgets/difficult_pill_and_indicator.dart';
import 'lexicon_category_selection.dart';

/// Asks the learner for a folder and returns its path, or null on cancel.
typedef PickSearchFolder = Future<String?> Function();

/// Reads every `.vok` deck beneath [folder] (recursively), keyed by source
/// path.
///
/// Throws a [FileOperationException] carrying
/// [LearnAnywhereMessage.errorSearchDirectoryMissing] when [folder] no longer
/// exists; the page answers that by asking for another folder.
typedef ReadSearchFolder =
    Future<Map<String, LearningDeck>> Function(String folder);

/// What the lexicon searches.
enum LexiconSource {
  /// The deck that is open.
  currentDeck,

  /// Every deck beneath the search folder.
  folder,
}

/// Desktop Lexicon search page.
final class LexiconPage extends StatefulWidget {
  /// Creates a Lexicon page.
  const LexiconPage({
    required this.deck,
    required this.textOptions,
    required this.onPickSearchFolder,
    required this.onReadSearchFolder,
    required this.initialSource,
    required this.initialSearchFolder,
    required this.initialMaskIds,
    required this.initialCategories,
    required this.onSourceChanged,
    required this.onSearchFolderChanged,
    required this.onMaskIdsChanged,
    required this.onCategoriesChanged,
    required this.onLoadFoundDeck,
    required this.onClose,
    this.maxResults = maxSearchResults,
    super.key,
  });

  /// Current in-memory deck.
  final LearningDeck deck;

  /// Search normalization options.
  final TextMatchOptions textOptions;

  /// Asks for a search folder: on the first switch to [LexiconSource.folder],
  /// on *Change folder...*, and when the search folder has gone missing.
  final PickSearchFolder onPickSearchFolder;

  /// Reads the search folder's decks, afresh for every folder search, and
  /// for the *Mask* list whenever the folder comes into view or changes.
  final ReadSearchFolder onReadSearchFolder;

  /// The source selected when the page opens. [LexiconSource.folder] without
  /// an [initialSearchFolder] opens on [LexiconSource.currentDeck].
  final LexiconSource initialSource;

  /// The search folder when the page opens, or null when none was chosen.
  final String? initialSearchFolder;

  /// The mask IDs a folder search is narrowed to when the page opens; empty
  /// for any mask.
  final Set<String> initialMaskIds;

  /// The categories a search is narrowed to when the page opens, with the
  /// mask they belong to. They apply only while the mask in view is that one:
  /// the open deck's for [LexiconSource.currentDeck], the single ticked mask
  /// for [LexiconSource.folder].
  final LexiconCategorySelection initialCategories;

  /// Told whenever the learner selects another source, so it can be kept.
  final ValueChanged<LexiconSource> onSourceChanged;

  /// Told whenever the search folder changes, so it can be kept.
  final ValueChanged<String> onSearchFolderChanged;

  /// Told whenever the ticked masks change, so they can be kept: by the
  /// learner, by a folder read that no longer finds a ticked mask, and by a
  /// change of search folder, which goes back to any mask (empty).
  final ValueChanged<Set<String>> onMaskIdsChanged;

  /// Told whenever the learner ticks categories, so they can be kept with the
  /// mask in view. Nothing else changes them: another mask in view only leaves
  /// them out of view.
  final ValueChanged<LexiconCategorySelection> onCategoriesChanged;

  /// Replaces the in-memory deck with found units.
  final ValueChanged<LearningDeck> onLoadFoundDeck;

  /// Called when the user closes this page.
  final VoidCallback onClose;

  /// How many hits this screen is willing to show.
  ///
  /// The cap is the screen's policy rather than the engine's, and keeps a
  /// careless search of a large folder readable; the engine enforces
  /// whatever it is told.
  /// Tests lower it to reach the truncated result line without 2000 units.
  final int maxResults;

  @override
  State<LexiconPage> createState() => _LexiconPageState();
}

final class _LexiconPageState extends State<LexiconPage> {
  final TextEditingController _queryController = TextEditingController();

  /// The categories ticked last, with the mask they belong to.
  late LexiconCategorySelection _categories;

  /// The mask whose categories the *Category* field offers: the open deck's
  /// for a current-deck search; for a folder search the single ticked mask
  /// among the masks the folder was last read for ([_folderCategoryMaskIn]).
  _CategoryMask? _categoryMask() {
    if (_source == LexiconSource.currentDeck) {
      return (
        maskId: widget.deck.mask.maskId,
        categories: widget.deck.mask.categories,
      );
    }
    return _folderCategoryMaskIn(_maskChoices);
  }

  /// The single ticked mask among [choices], with its categories merged across
  /// the revisions found. Null when no mask or several are ticked, since a
  /// category id means something only within one mask, or when [choices]
  /// lack it.
  _CategoryMask? _folderCategoryMaskIn(List<FolderMaskChoice> choices) {
    if (_maskIds.length != 1) {
      return null;
    }
    for (final FolderMaskChoice choice in choices) {
      if (choice.maskId == _maskIds.single) {
        return (maskId: choice.maskId, categories: choice.categories);
      }
    }
    return null;
  }

  /// The categories a search is narrowed to: those ticked for [mask] that it
  /// still has; empty for any category.
  Set<int> _categoryIdsFor(_CategoryMask? mask) => mask == null
      ? const <int>{}
      : _categories.appliedTo(
          mask.maskId,
          mask.categories.map((CategoryDefinition c) => c.id),
        );

  late LexiconSource _source;
  late String? _searchFolder;

  /// The masks a folder search is narrowed to; empty for any mask.
  late Set<String> _maskIds;

  /// The masks found in the search folder at its last successful read.
  List<FolderMaskChoice> _maskChoices = const <FolderMaskChoice>[];

  /// Counts the reads of the search folder begun, for the mask list or for a
  /// search. Reads can overlap, and only the one begun last may set the
  /// list: an older one could bring back a deck since deleted.
  int _folderReads = 0;

  /// Whether the next search keeps only units carrying a difficulty flag.
  bool _difficultOnly = false;
  bool _loadFoundUnits = false;
  List<SearchResult> _results = const <SearchResult>[];

  /// Whether the last search had more hits than [LexiconPage.maxResults].
  bool _isTruncated = false;

  /// Decks read during the last folder search, keyed by source path. Empty
  /// for a current-deck search (results then resolve against the open deck).
  Map<String, LearningDeck> _fileDecks = const <String, LearningDeck>{};

  @override
  void initState() {
    super.initState();
    _searchFolder = widget.initialSearchFolder;
    _source = _searchFolder == null
        ? LexiconSource.currentDeck
        : widget.initialSource;
    _maskIds = Set<String>.unmodifiable(widget.initialMaskIds);
    _categories = widget.initialCategories;
    if (_source == LexiconSource.folder) {
      unawaited(_readMaskList());
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final _CategoryMask? categoryMask = _categoryMask();
    // The search controls above, the hits in between taking the height that
    // is left, the buttons below: only the hits scroll, so the header and
    // the actions stay in reach however many there are. Only when not even
    // two rows would show (large zoom in a small window) does the page
    // scroll as one instead.
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(LearnAnywhereTokens.gapLarge),
        child: FillOrScrollLayout(
          minBodyHeight: PinnedHeaderTable.heightFor(context, 2),
          above: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                messages.message(LearnAnywhereMessage.lexiconTitle),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: LearnAnywhereTokens.gapMedium),
              Wrap(
                spacing: LearnAnywhereTokens.gapMedium,
                runSpacing: LearnAnywhereTokens.gapSmall,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SegmentedButton<LexiconSource>(
                    segments: <ButtonSegment<LexiconSource>>[
                      ButtonSegment<LexiconSource>(
                        value: LexiconSource.currentDeck,
                        label: Text(
                          messages.message(
                            LearnAnywhereMessage.lexiconSourceCurrentDeck,
                          ),
                        ),
                      ),
                      ButtonSegment<LexiconSource>(
                        value: LexiconSource.folder,
                        label: Text(
                          messages.message(
                            LearnAnywhereMessage.lexiconSourceFolder,
                          ),
                        ),
                      ),
                    ],
                    selected: <LexiconSource>{_source},
                    onSelectionChanged: (Set<LexiconSource> value) {
                      _selectSource(value.single);
                    },
                  ),
                  if (_source == LexiconSource.folder) ...<Widget>[
                    Text(
                      '${messages.message(LearnAnywhereMessage.lexiconSearchFolder)}: '
                      '$_searchFolder',
                    ),
                    OutlinedButton.icon(
                      onPressed: _changeSearchFolder,
                      icon: const Icon(Icons.folder_open),
                      label: Text(
                        messages.message(
                          LearnAnywhereMessage.lexiconChangeFolder,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: LearnAnywhereTokens.gapMedium),
              Wrap(
                spacing: LearnAnywhereTokens.gapMedium,
                runSpacing: LearnAnywhereTokens.gapMedium,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: <Widget>[
                  SizedBox(
                    width: LearnAnywhereZoom.scaleBox(context, 280),
                    child: TextField(
                      controller: _queryController,
                      decoration: InputDecoration(
                        labelText: messages.message(
                          LearnAnywhereMessage.lexiconSearchText,
                        ),
                      ),
                      onSubmitted: (_) => _search(),
                    ),
                  ),
                  if (_source == LexiconSource.folder)
                    SizedBox(
                      width: LearnAnywhereZoom.scaleBox(context, 240),
                      child: _TickListField<String>(
                        key: const ValueKey<String>('lexiconMaskSelector'),
                        label: messages.message(
                          LearnAnywhereMessage.lexiconMaskScope,
                        ),
                        anyLabel: messages.message(
                          LearnAnywhereMessage.lexiconAnyMask,
                        ),
                        countLabel: messages.message(
                          LearnAnywhereMessage.lexiconMaskCount,
                        ),
                        choices: <(String, String)>[
                          for (final FolderMaskChoice choice in _maskChoices)
                            (choice.maskId, choice.label),
                        ],
                        selected: _maskIds,
                        onChanged: _setMaskIds,
                      ),
                    ),
                  SizedBox(
                    width: LearnAnywhereZoom.scaleBox(context, 240),
                    child: _TickListField<int>(
                      key: const ValueKey<String>('lexiconCategorySelector'),
                      label: messages.message(
                        LearnAnywhereMessage.lexiconCategoryScope,
                      ),
                      anyLabel: messages.message(
                        LearnAnywhereMessage.lexiconAnyCategory,
                      ),
                      countLabel: messages.message(
                        LearnAnywhereMessage.lexiconCategoryCount,
                      ),
                      choices: <(int, String)>[
                        for (final CategoryDefinition category
                            in categoryMask?.categories ??
                                const <CategoryDefinition>[])
                          (category.id, category.name),
                      ],
                      selected: _categoryIdsFor(categoryMask),
                      enabled: categoryMask != null,
                      onChanged: _setCategoryIds,
                    ),
                  ),
                  // Like the category or the mask, it narrows the next search
                  // rather than the hits already shown.
                  FilterChip(
                    avatar: const Icon(Icons.flag),
                    label: Text(
                      messages.message(
                        LearnAnywhereMessage.statisticsDifficultOnly,
                      ),
                    ),
                    selected: _difficultOnly,
                    onSelected: (bool selected) {
                      setState(() => _difficultOnly = selected);
                    },
                  ),
                  SegmentedButton<bool>(
                    segments: <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        label: Text(
                          messages.message(
                            LearnAnywhereMessage.lexiconDisplayOnly,
                          ),
                        ),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        label: Text(
                          messages.message(
                            LearnAnywhereMessage.lexiconLoadFoundUnits,
                          ),
                        ),
                      ),
                    ],
                    selected: <bool>{_loadFoundUnits},
                    onSelectionChanged: (Set<bool> value) {
                      setState(() => _loadFoundUnits = value.single);
                    },
                  ),
                ],
              ),
              const SizedBox(height: LearnAnywhereTokens.gapMedium),
              Text(
                _resultCountLine(messages),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          body: _results.isEmpty
              ? Align(
                  alignment: AlignmentDirectional.topStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: LearnAnywhereTokens.gapMedium,
                    ),
                    child: Text(
                      messages.message(LearnAnywhereMessage.lexiconNoResults),
                    ),
                  ),
                )
              : _ResultTable(
                  deck: widget.deck,
                  results: _results,
                  fileDecks: _fileDecks,
                ),
          below: Wrap(
            spacing: LearnAnywhereTokens.gapSmall,
            runSpacing: LearnAnywhereTokens.gapSmall,
            children: <Widget>[
              FilledButton.icon(
                onPressed: _search,
                icon: const Icon(Icons.search),
                label: Text(
                  messages.message(LearnAnywhereMessage.lexiconSearch),
                ),
              ),
              if (_loadFoundUnits && _results.isNotEmpty)
                FilledButton.icon(
                  onPressed: _confirmLoadFoundUnits,
                  icon: const Icon(Icons.download),
                  label: Text(
                    messages.message(LearnAnywhereMessage.lexiconLoadResults),
                  ),
                ),
              FilledButton.tonalIcon(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close),
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(messages.message(LearnAnywhereMessage.actionCancel)),
                    Text('Esc', style: LearnAnywhereTokens.keyHint(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The line above the result table: the hit count, or — when the cap cut the
  /// set short — a wording that says hits were left out, which a plain count
  /// could not distinguish from a complete set of exactly the cap's size.
  String _resultCountLine(LearnAnywhereLocalizations messages) {
    if (_isTruncated) {
      return messages
          .message(LearnAnywhereMessage.lexiconResultsTruncated)
          .replaceAll('{count}', '${_results.length}');
    }
    return '${messages.message(LearnAnywhereMessage.lexiconResults)}: '
        '${_results.length}';
  }

  /// Selects [source]. The first switch to [LexiconSource.folder] asks for
  /// the search folder; cancelling that leaves [LexiconSource.currentDeck]
  /// selected, so the toggle never claims a folder there is none of.
  Future<void> _selectSource(LexiconSource source) async {
    if (source == LexiconSource.folder) {
      if (_searchFolder == null) {
        final String? folder = await widget.onPickSearchFolder();
        if (folder == null || !mounted) {
          return;
        }
        _setSearchFolder(folder);
      } else {
        unawaited(_readMaskList());
      }
    }
    setState(() => _source = source);
    widget.onSourceChanged(source);
  }

  /// Asks for another search folder. Like the first choice, it searches
  /// nothing: the learner may want to type the search text first.
  Future<void> _changeSearchFolder() async {
    final String? folder = await widget.onPickSearchFolder();
    if (folder == null || !mounted) {
      return;
    }
    _setSearchFolder(folder);
  }

  /// Makes [folder] the search folder and reads its mask list. A different
  /// folder goes back to any mask: the masks ticked were found in the old one.
  void _setSearchFolder(String folder) {
    final bool changed = folder != _searchFolder;
    setState(() {
      _searchFolder = folder;
      if (changed) {
        _maskChoices = const <FolderMaskChoice>[];
      }
    });
    widget.onSearchFolderChanged(folder);
    if (changed) {
      _setMaskIds(const <String>{});
    }
    unawaited(_readMaskList());
  }

  /// Ticks exactly [maskIds] (empty for any mask) and reports a change.
  void _setMaskIds(Set<String> maskIds) {
    if (setEquals(maskIds, _maskIds)) {
      return;
    }
    final Set<String> kept = Set<String>.unmodifiable(maskIds);
    setState(() => _maskIds = kept);
    widget.onMaskIdsChanged(kept);
  }

  /// Ticks exactly [ids] (empty for any category) within the mask in view,
  /// and reports it.
  void _setCategoryIds(Set<int> ids) {
    final _CategoryMask? mask = _categoryMask();
    if (mask == null) {
      return;
    }
    final LexiconCategorySelection ticked = LexiconCategorySelection(
      maskId: mask.maskId,
      categoryIds: Set<int>.unmodifiable(ids),
    );
    setState(() => _categories = ticked);
    widget.onCategoriesChanged(ticked);
  }

  /// Reads the search folder for its mask list. A failed read changes
  /// nothing and says nothing: only a search reports a missing folder.
  Future<void> _readMaskList() async {
    final String? folder = _searchFolder;
    if (folder == null) {
      return;
    }
    final int read = ++_folderReads;
    final Map<String, LearningDeck> decks;
    try {
      decks = await widget.onReadSearchFolder(folder);
    } on Object {
      return;
    }
    // A change of folder begins a read of its own, so this check also turns
    // away a read of the folder before.
    if (mounted && read == _folderReads) {
      _listMasks(folderMaskChoices(decksBySource: decks, searchFolder: folder));
    }
  }

  /// Lists [choices] and unticks any ticked mask no longer among them.
  void _listMasks(List<FolderMaskChoice> choices) {
    setState(() => _maskChoices = choices);
    final Set<String> found = <String>{
      for (final FolderMaskChoice choice in choices) choice.maskId,
    };
    _setMaskIds(_maskIds.intersection(found));
  }

  /// Searches whichever source is selected.
  Future<void> _search() async {
    final String? folder = _searchFolder;
    if (_source == LexiconSource.folder && folder != null) {
      await _searchFolderDecks(folder);
    } else {
      _searchCurrentDeck();
    }
  }

  void _searchCurrentDeck() {
    final SearchOutcome outcome = searchDeck(
      deck: widget.deck,
      query: _queryController.text,
      options: widget.textOptions,
      categoryIds: _nullIfEmpty(_categoryIdsFor(_categoryMask())),
      difficultOnly: _difficultOnly,
      maxResults: widget.maxResults,
    );
    setState(() {
      _results = outcome.results;
      _isTruncated = outcome.isTruncated;
      _fileDecks = const <String, LearningDeck>{};
    });
  }

  /// Reads [folder] afresh and searches its decks.
  ///
  /// When [folder] no longer exists the learner is told so and asked for
  /// another. A folder picked then becomes the search folder but, like any
  /// choice of folder, is not searched; cancelling keeps the old search folder.
  /// Either way nothing is searched until the learner searches again.
  Future<void> _searchFolderDecks(String folder) async {
    final int read = ++_folderReads;
    final Map<String, LearningDeck> decks;
    try {
      decks = await widget.onReadSearchFolder(folder);
    } on FileOperationException catch (error) {
      if (!mounted) {
        return;
      }
      _showError(error);
      if (error.messageId == LearnAnywhereMessage.errorSearchDirectoryMissing) {
        await _changeSearchFolder();
      }
      return;
    } on Object catch (error) {
      if (mounted) {
        _showError(error);
      }
      return;
    }
    // A search that finishes after the folder changed searched the old one.
    if (!mounted || folder != _searchFolder) {
      return;
    }
    final List<FolderMaskChoice> choices = folderMaskChoices(
      decksBySource: decks,
      searchFolder: folder,
    );
    // Unless a later read is under way, this one refreshes the mask list too,
    // and a ticked mask gone from the folder no longer narrows the search.
    if (read == _folderReads) {
      _listMasks(choices);
    }
    // The categories ticked apply as far as the decks just read still have
    // them, whichever read lists the masks.
    final Set<int> categoryIds = _categoryIdsFor(
      _folderCategoryMaskIn(choices),
    );
    final SearchOutcome outcome = searchDeckFiles(
      decksBySource: decks,
      query: _queryController.text,
      options: widget.textOptions,
      maskIds: _nullIfEmpty(_maskIds),
      // Only ever for one mask: [_folderCategoryMaskIn] offers none otherwise.
      categoryIds: _nullIfEmpty(categoryIds),
      difficultOnly: _difficultOnly,
      maxResults: widget.maxResults,
    );
    setState(() {
      _fileDecks = decks;
      _results = outcome.results;
      _isTruncated = outcome.isTruncated;
    });
  }

  /// Shows [error] in a snack bar, in the UI language when it carries a
  /// catalogue id.
  void _showError(Object error) {
    final String text = error is FileOperationException
        ? error.localized(LearnAnywhereLocalizations.of(context).message)
        : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _confirmLoadFoundUnits() async {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(messages.message(LearnAnywhereMessage.confirmTitle)),
          content: Text(
            messages.message(LearnAnywhereMessage.lexiconLoadWarning),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.message(LearnAnywhereMessage.actionCancel)),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                messages.message(LearnAnywhereMessage.actionContinue),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }
    try {
      widget.onLoadFoundDeck(_deckFromResults());
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            messages.message(LearnAnywhereMessage.lexiconLoadedResults),
          ),
        ),
      );
    } on _LexiconLoadException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(messages.message(error.messageId))),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  /// Builds an in-memory deck from the current search hits.
  ///
  /// Current-deck hits resolve against the in-memory deck; folder hits
  /// resolve against their own source deck ([_fileDecks]). All hits must
  /// describe the SAME mask (equal [LearningMask.maskId]); the newest revision
  /// among them ([newestMask]) is the reference, whatever order the folder
  /// walk met the decks in. Each hit's unit is re-keyed onto the reference mask
  /// via [applyMaskToDeck], but only when that is lossless (per
  /// [checkMaskCompatibility]). A different maskId, or a lossy conversion, is
  /// refused with a localized [_LexiconLoadException].
  LearningDeck _deckFromResults() {
    if (_results.isEmpty) {
      return LearningDeck(
        mask: widget.deck.mask,
        units: const <LearningUnit>[],
      );
    }
    final List<LearningDeck> sourceDecks = <LearningDeck>[
      for (final SearchResult result in _results) _sourceDeckFor(result),
    ];
    final String maskId = sourceDecks.first.mask.maskId;
    if (sourceDecks.any((LearningDeck deck) => deck.mask.maskId != maskId)) {
      throw const _LexiconLoadException(
        LearnAnywhereMessage.lexiconLoadMaskMismatch,
      );
    }
    final LearningMask reference = newestMask(
      sourceDecks.map((LearningDeck deck) => deck.mask),
    );
    final List<LearningUnit> units = <LearningUnit>[];
    for (var i = 0; i < _results.length; i += 1) {
      final LearningDeck sourceDeck = sourceDecks[i];
      final LearningUnit unit = sourceDeck.units[_results[i].unitIndex - 1];
      final MaskCompatibilityResult compat = checkMaskCompatibility(
        oldMask: sourceDeck.mask,
        newMask: reference,
        units: <LearningUnit>[unit],
      );
      if (!compat.isCompatible) {
        throw const _LexiconLoadException(
          LearnAnywhereMessage.lexiconLoadWouldLoseData,
        );
      }
      final LearningDeck converted = applyMaskToDeck(
        LearningDeck(mask: sourceDeck.mask, units: <LearningUnit>[unit]),
        reference,
      );
      if (converted.units.isNotEmpty) {
        units.add(converted.units.first);
      }
    }
    return LearningDeck(
      mask: reference,
      units: List<LearningUnit>.unmodifiable(units),
    );
  }

  /// Resolves the deck a [result] came from: its folder-search source deck,
  /// or the in-memory deck for a current-deck hit.
  LearningDeck _sourceDeckFor(SearchResult result) {
    final String? source = result.sourceFile;
    if (source == null) {
      return widget.deck;
    }
    final LearningDeck? deck = _fileDecks[source];
    if (deck == null) {
      throw StateError('Missing source deck for search result.');
    }
    return deck;
  }
}

/// A form field that narrows a search to some of its [choices]: it shows
/// [anyLabel], the one ticked choice's name, or how many are ticked, and
/// opens a list to tick them in. The *Category* and *Mask* fields both use it.
///
/// [anyLabel] comes first and is ticked exactly when no choice is. Ticking a
/// choice unticks it; ticking it, or unticking the last ticked choice, goes
/// back to any. The list stays open while the learner ticks.
///
/// The summary is painted in the text field's own style, so it matches the
/// *Search text* beside it rather than the smaller default body text.
///
/// While not [enabled] it cannot be opened, and shows [anyLabel] greyed out.
final class _TickListField<T> extends StatelessWidget {
  const _TickListField({
    required this.label,
    required this.anyLabel,
    required this.countLabel,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final String label;
  final String anyLabel;

  /// The summary for several ticked; `{count}` is how many.
  final String countLabel;

  /// Each choice's id and name, in the order listed.
  final List<(T, String)> choices;

  /// The ticked ids; empty for any.
  final Set<T> selected;

  final ValueChanged<Set<T>> onChanged;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? summaryStyle = enabled
        ? theme.textTheme.bodyLarge
        : theme.textTheme.bodyLarge?.copyWith(
            // Material's disabled text, as a disabled TextField paints it.
            color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
          );
    return MenuAnchor(
      menuChildren: <Widget>[
        CheckboxMenuButton(
          value: selected.isEmpty,
          closeOnActivate: false,
          onChanged: (_) => onChanged(<T>{}),
          child: Text(anyLabel),
        ),
        for (final (T id, String name) in choices)
          CheckboxMenuButton(
            value: selected.contains(id),
            closeOnActivate: false,
            onChanged: (bool? ticked) => onChanged(
              ticked ?? false
                  ? <T>{...selected, id}
                  : selected.difference(<T>{id}),
            ),
            child: Text(name),
          ),
      ],
      builder: (BuildContext context, MenuController controller, _) {
        return InkWell(
          onTap: enabled
              ? () => controller.isOpen ? controller.close() : controller.open()
              : null,
          child: InputDecorator(
            isFocused: enabled && controller.isOpen,
            decoration: InputDecoration(
              labelText: label,
              enabled: enabled,
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: Text(
              enabled ? _summary() : anyLabel,
              style: summaryStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  String _summary() {
    if (selected.isEmpty) {
      return anyLabel;
    }
    if (selected.length == 1) {
      for (final (T id, String name) in choices) {
        if (id == selected.single) {
          return name;
        }
      }
    }
    // Several ticked, or one not (yet) among the choices: a count is all
    // that can be said.
    return countLabel.replaceAll('{count}', '${selected.length}');
  }
}

/// A mask whose categories the lexicon's *Category* field offers.
typedef _CategoryMask = ({String maskId, List<CategoryDefinition> categories});

/// [ids], or null for none: a search's "any" when nothing is ticked.
Set<T>? _nullIfEmpty<T>(Set<T> ids) => ids.isEmpty ? null : ids;

/// A localizable failure while loading found Lexicon units into memory.
final class _LexiconLoadException implements Exception {
  const _LexiconLoadException(this.messageId);

  /// Catalog id of the user-facing message.
  final LearnAnywhereMessage messageId;
}

/// Renders search hits in the unit list's style: Unit / Difficult /
/// Question / Answer / Matched fields (plus Source file for a folder search),
/// each row carrying a full-unit hover tooltip. The header stays put while
/// the rows scroll beneath it, and only the rows in view are built.
final class _ResultTable extends StatelessWidget {
  const _ResultTable({
    required this.deck,
    required this.results,
    required this.fileDecks,
  });

  final LearningDeck deck;
  final List<SearchResult> results;

  /// Decks read for a folder search, keyed by source path. Used to
  /// resolve each hit's unit and category against its OWN deck (indices and
  /// category ids are only meaningful within one deck), falling back to the
  /// in-memory deck for a current-deck search.
  final Map<String, LearningDeck> fileDecks;

  @override
  Widget build(BuildContext context) {
    final LearnAnywhereLocalizations messages = LearnAnywhereLocalizations.of(
      context,
    );
    final List<_ResultRow> rows = <_ResultRow>[
      for (final SearchResult result in results)
        _ResultRow(result, _sourceDeck(result)),
    ];
    final bool showSource = results.any(
      (SearchResult result) => result.sourceFile != null,
    );
    PinnedHeaderColumn column(LearnAnywhereMessage label, double width) =>
        PinnedHeaderColumn(label: messages.message(label), width: width);
    // Each column with the cell it shows for a row. Widths are content
    // widths at the normal zoom; the table grows them with the zoom level
    // and widens any whose heading needs more room. Question and Answer are
    // cut off at 30 characters (see _truncate), as in the unit list. Matched
    // fields and Source file fit their longest entry, so neither is cut off,
    // as nothing was when the table sized itself to its content.
    final List<(PinnedHeaderColumn, Widget Function(_ResultRow))> columns =
        <(PinnedHeaderColumn, Widget Function(_ResultRow))>[
          (
            column(LearnAnywhereMessage.statisticsUnit, 48),
            (_ResultRow row) =>
                _tip(row.tooltip, Text(row.result.unitIndex.toString())),
          ),
          (
            column(LearnAnywhereMessage.statisticsDifficult, 40),
            // Not wrapped in the unit tooltip: the indicator names its flags
            // on hover itself.
            (_ResultRow row) => DifficultFlagIndicator(
              unit: row.unit,
              directions: QueryDirection.values.toSet(),
            ),
          ),
          (
            column(LearnAnywhereMessage.statisticsQuestion, 260),
            (_ResultRow row) => _tip(row.tooltip, Text(row.question)),
          ),
          (
            column(LearnAnywhereMessage.statisticsAnswer, 260),
            (_ResultRow row) => _tip(row.tooltip, Text(row.answer)),
          ),
          (
            column(
              LearnAnywhereMessage.lexiconMatchedFields,
              PinnedHeaderTable.widthForText(
                context,
                rows.map((_ResultRow row) => row.matchedFields),
              ),
            ),
            (_ResultRow row) => _tip(row.tooltip, Text(row.matchedFields)),
          ),
          if (showSource)
            (
              column(
                LearnAnywhereMessage.lexiconSourceFile,
                PinnedHeaderTable.widthForText(
                  context,
                  rows.map((_ResultRow row) => row.sourceFile),
                ),
              ),
              (_ResultRow row) => _tip(row.tooltip, Text(row.sourceFile)),
            ),
        ];
    return PinnedHeaderTable(
      columns: <PinnedHeaderColumn>[
        for (final (PinnedHeaderColumn column, _) in columns) column,
      ],
      rowCount: rows.length,
      cellBuilder: (BuildContext context, int row, int column) =>
          columns[column].$2(rows[row]),
    );
  }

  LearningDeck _sourceDeck(SearchResult result) {
    final String? source = result.sourceFile;
    return (source == null ? null : fileDecks[source]) ?? deck;
  }
}

/// One hit as its row shows it, resolved against the deck it came from.
final class _ResultRow {
  _ResultRow(this.result, LearningDeck source)
    : unit = source.units[result.unitIndex - 1] {
    final CategoryDefinition category = source.categoryForUnit(unit);
    tooltip = _fieldsTooltip(unit, category);
    question = _fieldPreview(unit, category, FieldRole.question);
    answer = _fieldPreview(unit, category, FieldRole.answer);
  }

  final SearchResult result;
  final LearningUnit unit;

  /// Every named field of the unit, shown on hover.
  late final String tooltip;
  late final String question;
  late final String answer;

  String get matchedFields => result.matchedFieldNames.join(', ');
  String get sourceFile => result.sourceFile ?? '';
}

/// Wraps a table cell's content in a [Tooltip] showing the full unit listing.
Widget _tip(String tooltip, Widget child) {
  return Tooltip(message: tooltip, child: child);
}

/// Returns the truncated plain text of the first [role] field in direction 1.
String _fieldPreview(
  LearningUnit unit,
  CategoryDefinition category,
  FieldRole role,
) {
  final List<FieldDefinition> fields = category.fieldsForRole(
    QueryDirection.direction1,
    role,
  );
  if (fields.isEmpty) {
    return '';
  }
  return _truncate(unit.valueForFieldId(fields.first.id).plainText);
}

/// Builds a "field name: value" listing of all named (non-hidden) fields.
String _fieldsTooltip(LearningUnit unit, CategoryDefinition category) {
  final List<String> lines = <String>[
    for (final FieldDefinition field in category.fields)
      if (!field.isHidden)
        '${field.name}: ${unit.valueForFieldId(field.id).plainText}',
  ];
  return lines.join('\n');
}

/// Truncates [text] to roughly [max] characters, appending an ellipsis.
String _truncate(String text, [int max = 30]) {
  final String collapsed = text.replaceAll('\n', ' ').trim();
  if (collapsed.length <= max) {
    return collapsed;
  }
  return '${collapsed.substring(0, max)}…';
}
