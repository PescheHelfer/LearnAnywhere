import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/learn_anywhere_tokens.dart';
import '../theme/learn_anywhere_zoom.dart';

/// One column of a [PinnedHeaderTable].
@immutable
final class PinnedHeaderColumn {
  /// Describes a column headed [label], [width] wide before zoom.
  const PinnedHeaderColumn({
    required this.label,
    required this.width,
    this.numeric = false,
    this.onSort,
    this.sortAscending,
  });

  /// The heading text; empty for a column that needs none, such as a column
  /// of checkboxes.
  final String label;

  /// The width of the column's cells at the normal zoom level, without the
  /// gap between columns.
  ///
  /// The table grows it with the zoom level through
  /// [LearnAnywhereZoom.scaleBox], and widens it further if the heading needs
  /// more room, so a heading never clips, whatever the language or zoom. A
  /// cell's text that is still too wide ends in an ellipsis.
  final double width;

  /// Whether the column holds numbers: heading and cells align to the end.
  final bool numeric;

  /// Called with the direction to sort in when the heading is tapped; null
  /// for a column that cannot be sorted.
  ///
  /// The table decides the direction as a data table does: a tap on the
  /// column already sorted flips its direction, a tap on any other column
  /// asks for ascending.
  final ValueChanged<bool>? onSort;

  /// The direction this column is sorted in, or null when the table is not
  /// sorted by it. The heading shows an arrow pointing that way.
  final bool? sortAscending;
}

/// A table whose header stays put while its rows scroll beneath it.
///
/// It fills the height its parent gives it, so it belongs under an
/// [Expanded] or a fixed height, never in an unbounded scroll view. Only the
/// rows scroll vertically, with a visible scrollbar; when the columns are
/// wider than the room available, header and rows scroll sideways together
/// under a second visible scrollbar. Rows are built only as they come into
/// view, so a list of thousands opens as quickly as one of ten.
///
/// The look follows the program's data tables: a heading row and data rows
/// 36 pixels high at the normal zoom, the small gap between columns, a
/// divider under every row and the selected-row tint.
final class PinnedHeaderTable extends StatefulWidget {
  /// Creates a table of [rowCount] rows whose cells [cellBuilder] builds.
  const PinnedHeaderTable({
    required this.columns,
    required this.rowCount,
    required this.cellBuilder,
    this.isRowSelected,
    super.key,
  });

  /// The columns, left to right.
  final List<PinnedHeaderColumn> columns;

  /// How many rows the table holds.
  final int rowCount;

  /// Builds the cell in a row and column, both counted from zero. Called
  /// only for rows in view.
  final Widget Function(BuildContext context, int row, int column) cellBuilder;

  /// Whether a row is selected and drawn with the selection tint; null when
  /// no row ever is.
  final bool Function(int row)? isRowSelected;

  /// The height, at the zoom level in force, of the header and [rows] rows,
  /// with the room kept below the last row for the horizontal scrollbar:
  /// what a caller reserves for a table it still wants to be useful.
  static double heightFor(BuildContext context, int rows) =>
      _rowExtent(context) * (rows + 1) + _scrollbarGutter;

  /// The [PinnedHeaderColumn.width] that fits the widest of [texts] in a
  /// data cell at the zoom level in force: for a column that must show its
  /// content whole, such as a file path.
  ///
  /// Measured in the cells' own style and given back unzoomed, since the
  /// table grows every column's width with the zoom level itself.
  static double widthForText(BuildContext context, Iterable<String> texts) {
    final TextStyle style = _dataStyle(Theme.of(context));
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final TextDirection textDirection = Directionality.of(context);
    double widest = 0;
    for (final String text in texts.toSet()) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width.ceilToDouble());
      painter.dispose();
    }
    return widest / math.max(1, LearnAnywhereZoom.factorOf(context));
  }

  /// The style of the text in a data cell.
  static TextStyle _dataStyle(ThemeData theme) =>
      theme.dataTableTheme.dataTextStyle ?? theme.textTheme.bodyMedium!;

  /// Room left after the last column, so the vertical scrollbar's thumb does
  /// not sit on the last column's text, and below the last row, so it can be
  /// scrolled clear of the horizontal scrollbar.
  static const double _scrollbarGutter = LearnAnywhereTokens.gapMedium;

  /// The height of the heading row and of every data row.
  static double _rowExtent(BuildContext context) =>
      LearnAnywhereZoom.scaleBox(context, 36);

  @override
  State<PinnedHeaderTable> createState() => _PinnedHeaderTableState();
}

final class _PinnedHeaderTableState extends State<PinnedHeaderTable> {
  final ScrollController _horizontal = ScrollController();
  final ScrollController _vertical = ScrollController();

  static const double _scrollbarGutter = PinnedHeaderTable._scrollbarGutter;

  static const double _sortArrowSize = 16;
  static const double _sortArrowGap = 2;

  @override
  void didUpdateWidget(covariant PinnedHeaderTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new sort is a new list: show its top, not whatever rows now sit
    // where the old order was scrolled to. The header stays in reach while
    // scrolled, so a sort is often asked for far down the list.
    if (_sortOf(oldWidget) != _sortOf(widget) && _vertical.hasClients) {
      _vertical.jumpTo(0);
    }
  }

  /// Which column [table] is sorted by, and in which direction.
  static (int, bool?) _sortOf(PinnedHeaderTable table) {
    final int column = table.columns.indexWhere(
      (PinnedHeaderColumn column) => column.sortAscending != null,
    );
    return (column, column < 0 ? null : table.columns[column].sortAscending);
  }

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  /// The gap before and after the content of column [index]: a full small
  /// gap at the table's outer edges, half of one either side of the line
  /// between two columns.
  EdgeInsetsDirectional _cellPadding(int index) => EdgeInsetsDirectional.only(
    start: index == 0
        ? LearnAnywhereTokens.gapSmall
        : LearnAnywhereTokens.gapSmall / 2,
    end: index == widget.columns.length - 1
        ? LearnAnywhereTokens.gapSmall
        : LearnAnywhereTokens.gapSmall / 2,
  );

  /// Each column's content width at the zoom level in force: its own width
  /// grown with the zoom, or its heading's, whichever is wider.
  List<double> _contentWidths(BuildContext context, TextStyle headingStyle) {
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final TextDirection textDirection = Directionality.of(context);
    return <double>[
      for (final PinnedHeaderColumn column in widget.columns)
        math.max(
          LearnAnywhereZoom.scaleBox(context, column.width),
          _headingWidth(column, headingStyle, textScaler, textDirection),
        ),
    ];
  }

  double _headingWidth(
    PinnedHeaderColumn column,
    TextStyle style,
    TextScaler textScaler,
    TextDirection textDirection,
  ) {
    if (column.label.isEmpty) {
      return 0;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: column.label, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final double label = painter.width.ceilToDouble();
    painter.dispose();
    // A sortable heading keeps room for its arrow whether or not it is the
    // sorted one, so no column changes width when the sort moves.
    return column.onSort == null
        ? label
        : label + _sortArrowGap + _sortArrowSize;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle headingStyle =
        theme.dataTableTheme.headingTextStyle ?? theme.textTheme.titleSmall!;
    final TextStyle dataStyle = PinnedHeaderTable._dataStyle(theme);
    final double extent = PinnedHeaderTable._rowExtent(context);
    final List<double> contentWidths = _contentWidths(context, headingStyle);
    final List<double> cellWidths = <double>[
      for (var index = 0; index < contentWidths.length; index += 1)
        contentWidths[index] + _cellPadding(index).horizontal,
    ];
    final double tableWidth =
        cellWidths.fold<double>(0, (double sum, double w) => sum + w) +
        _scrollbarGutter;
    final BorderSide divider = Divider.createBorderSide(context);
    final Color selectedTint = theme.colorScheme.primary.withValues(
      alpha: 0.08,
    );

    Widget cell(int index, Widget child) {
      return SizedBox(
        width: cellWidths[index],
        height: extent,
        child: Padding(
          padding: _cellPadding(index),
          child: Align(
            alignment: widget.columns[index].numeric
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: child,
          ),
        ),
      );
    }

    final Widget header = DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: divider)),
      child: DefaultTextStyle.merge(
        style: headingStyle,
        maxLines: 1,
        softWrap: false,
        child: Row(
          children: <Widget>[
            for (var index = 0; index < widget.columns.length; index += 1)
              _heading(index, cell),
            const SizedBox(width: _scrollbarGutter),
          ],
        ),
      ),
    );

    Widget row(BuildContext context, int rowIndex) {
      final bool selected = widget.isRowSelected?.call(rowIndex) ?? false;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? selectedTint : null,
          border: Border(bottom: divider),
        ),
        child: Row(
          children: <Widget>[
            for (var index = 0; index < widget.columns.length; index += 1)
              cell(index, widget.cellBuilder(context, rowIndex, index)),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        assert(
          constraints.hasBoundedHeight,
          'PinnedHeaderTable fills the height its parent gives it, so it '
          'needs a bounded one: put it under an Expanded or a fixed height.',
        );
        // As narrow as the columns when they fit, so the vertical scrollbar
        // sits at the table's edge rather than the far side of the window.
        final double width = math.min(tableWidth, constraints.maxWidth);
        final MediaQueryData media = MediaQuery.of(context);
        return Align(
          alignment: AlignmentDirectional.topStart,
          child: SizedBox(
            width: width,
            // The scrollbars are drawn here explicitly, so the platform's
            // automatic ones would only double them up.
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: false),
              // The vertical scrollbar is outside the sideways scroll view,
              // so it stays in sight however far the table is scrolled
              // sideways; its track starts below the header, which is what
              // the inherited padding sets.
              child: MediaQuery(
                data: media.copyWith(padding: EdgeInsets.only(top: extent)),
                child: Scrollbar(
                  controller: _vertical,
                  thumbVisibility: true,
                  // The rows' notifications arrive through the sideways
                  // scroll view, one level down.
                  notificationPredicate: (ScrollNotification notification) =>
                      notification.depth == 1 &&
                      notification.metrics.axis == Axis.vertical,
                  child: MediaQuery(
                    data: media.copyWith(padding: EdgeInsets.zero),
                    child: Scrollbar(
                      controller: _horizontal,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _horizontal,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: tableWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              header,
                              Expanded(
                                child: DefaultTextStyle.merge(
                                  style: dataStyle,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  child: ListView.builder(
                                    controller: _vertical,
                                    padding: const EdgeInsets.only(
                                      bottom: _scrollbarGutter,
                                    ),
                                    itemExtent: extent,
                                    itemCount: widget.rowCount,
                                    itemBuilder: row,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The heading of column [index]: its label, the sort arrow when the
  /// table is sorted by it, and a tap target when it can be sorted.
  Widget _heading(int index, Widget Function(int, Widget) cell) {
    final PinnedHeaderColumn column = widget.columns[index];
    final bool? ascending = column.sortAscending;
    final Widget label = Text(column.label);
    final Widget content = column.onSort == null || ascending == null
        ? label
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // A numeric column keeps its label flush with the numbers
              // beneath it, so its arrow goes in front.
              if (column.numeric) ...<Widget>[
                _arrow(ascending),
                const SizedBox(width: _sortArrowGap),
              ],
              label,
              if (!column.numeric) ...<Widget>[
                const SizedBox(width: _sortArrowGap),
                _arrow(ascending),
              ],
            ],
          );
    final ValueChanged<bool>? onSort = column.onSort;
    if (onSort == null) {
      return cell(index, content);
    }
    return InkWell(
      onTap: () => onSort(ascending == null || !ascending),
      child: cell(index, content),
    );
  }

  Widget _arrow(bool ascending) => Icon(
    ascending ? Icons.arrow_upward : Icons.arrow_downward,
    size: _sortArrowSize,
  );
}
