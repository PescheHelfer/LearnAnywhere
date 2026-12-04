import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/learn_anywhere_tokens.dart';

/// Controls above, a body that fills the height left between them, and
/// controls below, all staying put while the body scrolls on its own: the
/// layout of a long list with fixed filters and fixed buttons.
///
/// When the room left for the body drops below [minBodyHeight] (large zoom
/// in a small window), the three scroll together as one page instead, and
/// it never overflows. The body then takes the window's height less the
/// controls below, but never less than [minBodyHeight], so scrolling to the
/// end shows the whole body with the controls beneath it, and only the
/// controls above have scrolled away.
///
/// [above] and [below] take their natural height at the full width; [body]
/// is given exactly the height it gets, so it belongs to a widget that fills
/// whatever it is given, such as the pinned-header table.
final class FillOrScrollLayout extends StatelessWidget {
  /// Lays out [above], [body] and [below] top to bottom.
  const FillOrScrollLayout({
    required this.above,
    required this.body,
    required this.below,
    required this.minBodyHeight,
    this.gap = LearnAnywhereTokens.gapMedium,
    super.key,
  });

  /// The controls above the body.
  final Widget above;

  /// The part that fills the remaining height.
  final Widget body;

  /// The controls below the body.
  final Widget below;

  /// The least height the body is still useful at; below it the page
  /// scrolls as one rather than squeeze the body further.
  final double minBodyHeight;

  /// The space between the body and the controls on either side.
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        assert(
          constraints.hasBoundedHeight,
          'FillOrScrollLayout fills the height its parent gives it, so it '
          'needs a bounded one.',
        );
        return SingleChildScrollView(
          child: _FillOrScroll(
            viewportHeight: constraints.maxHeight,
            minBodyHeight: minBodyHeight,
            gap: gap,
            children: <Widget>[above, body, below],
          ),
        );
      },
    );
  }
}

final class _FillOrScroll extends MultiChildRenderObjectWidget {
  const _FillOrScroll({
    required this.viewportHeight,
    required this.minBodyHeight,
    required this.gap,
    required super.children,
  });

  final double viewportHeight;
  final double minBodyHeight;
  final double gap;

  @override
  _RenderFillOrScroll createRenderObject(BuildContext context) =>
      _RenderFillOrScroll(
        viewportHeight: viewportHeight,
        minBodyHeight: minBodyHeight,
        gap: gap,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFillOrScroll renderObject,
  ) {
    renderObject
      ..viewportHeight = viewportHeight
      ..minBodyHeight = minBodyHeight
      ..gap = gap;
  }
}

final class _FillOrScrollParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays out its three children (above, body, below) as a column whose body
/// gets the viewport's height less the others; the column is then exactly
/// the viewport's height. When that would leave the body less than
/// [minBodyHeight], the column grows taller and is scrolled by the enclosing
/// scroll view, the body getting the viewport's height less only what is
/// below it (and at least [minBodyHeight]).
final class _RenderFillOrScroll extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FillOrScrollParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FillOrScrollParentData> {
  _RenderFillOrScroll({
    required double viewportHeight,
    required double minBodyHeight,
    required double gap,
  }) : _viewportHeight = viewportHeight,
       _minBodyHeight = minBodyHeight,
       _gap = gap;

  double _viewportHeight;
  set viewportHeight(double value) {
    if (value != _viewportHeight) {
      _viewportHeight = value;
      markNeedsLayout();
    }
  }

  double _minBodyHeight;
  set minBodyHeight(double value) {
    if (value != _minBodyHeight) {
      _minBodyHeight = value;
      markNeedsLayout();
    }
  }

  double _gap;
  set gap(double value) {
    if (value != _gap) {
      _gap = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FillOrScrollParentData) {
      child.parentData = _FillOrScrollParentData();
    }
  }

  @override
  void performLayout() {
    assert(childCount == 3, 'above, body and below');
    final double width = constraints.maxWidth;
    final RenderBox above = firstChild!;
    final RenderBox body = childAfter(above)!;
    final RenderBox below = childAfter(body)!;
    final BoxConstraints natural = BoxConstraints(maxWidth: width);
    above.layout(natural, parentUsesSize: true);
    below.layout(natural, parentUsesSize: true);
    final double fixed = above.size.height + below.size.height + 2 * _gap;
    final bool fits = _viewportHeight - fixed >= _minBodyHeight;
    final double bodyHeight = fits
        ? _viewportHeight - fixed
        : math.max(_viewportHeight - below.size.height - _gap, _minBodyHeight);
    body.layout(
      BoxConstraints.tightFor(width: width, height: bodyHeight),
      parentUsesSize: true,
    );
    (above.parentData! as _FillOrScrollParentData).offset = Offset.zero;
    (body.parentData! as _FillOrScrollParentData).offset = Offset(
      0,
      above.size.height + _gap,
    );
    (below.parentData! as _FillOrScrollParentData).offset = Offset(
      0,
      above.size.height + _gap + bodyHeight + _gap,
    );
    // Exactly the viewport's height when it fits, so rounding can never
    // leave the enclosing scroll view a sliver to scroll.
    size = constraints.constrain(
      Size(width, fits ? _viewportHeight : fixed + bodyHeight),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
