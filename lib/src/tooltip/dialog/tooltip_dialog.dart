import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../core/core.dart';

part 'easy_tooltip_target.dart';
part 'tooltip_follower.dart';

/// [EasyDialog] that is shown next to the [EasyTooltipTarget] with
/// the [targetId] and follows it (e.g. while scrolling).
///
/// The tooltip is kept within the screen: it is shifted along the target's
/// side, and its width is limited by the space next to the target. If it does
/// not fit above or below the target, but fits on the opposite side, it is
/// shown there.
///
/// The tooltip is hidden instantly when the target is unmounted.
final class TooltipDialog extends EasyDialog {
  static const defaultAlignment = Alignment.topCenter;
  static const defaultAnimationConfiguration =
      EasyDialogAnimationConfiguration.bounded(
    duration: Duration(milliseconds: 200),
    reverseDuration: Duration(milliseconds: 200),
  );

  /// Minimal distance from the tooltip to the screen edges
  /// (in addition to the safe area).
  static const screenMargin = EdgeInsets.all(8.0);

  // Shared between clones made by decorations, every show has its own.
  var _shared = _TooltipShared();

  /// [EasyTooltipTarget.id] of the target to show the tooltip at.
  final Object targetId;

  /// Where the tooltip is placed relative to the target.
  ///
  /// * [Alignment.topCenter] - above the target, centered.
  /// * [Alignment.topLeft] - above the target, left edges are aligned.
  /// * [Alignment.topRight] - above the target, right edges are aligned.
  /// * [Alignment.centerLeft] - to the left of the target, centered.
  /// * [Alignment.center] - over the target, centered.
  ///
  /// The same goes for the bottom and right ones.
  ///
  /// See [alignmentOf] for the side the tooltip is actually shown on.
  final Alignment alignment;

  /// Additional offset applied to the tooltip.
  ///
  /// It is mirrored vertically if the tooltip is shown on the opposite side.
  final Offset offset;

  /// Creates an instance of [TooltipDialog].
  ///
  /// If [id] is not provided, [targetId] is used.
  TooltipDialog({
    required super.content,
    required this.targetId,
    this.alignment = defaultAlignment,
    this.offset = Offset.zero,
    super.decoration,
    super.animationConfiguration = defaultAnimationConfiguration,
    super.autoHideDuration,
    Object? id,
  }) : super(id: id ?? targetId);

  /// The point of the tooltip that is attached to the [alignment] point of
  /// the target.
  Alignment get followerAnchor => _followerAnchorFor(alignment);

  static Alignment _followerAnchorFor(Alignment alignment) => alignment.y == 0.0
      ? Alignment(-alignment.x, 0.0)
      : Alignment(alignment.x, -alignment.y);

  Offset _offsetFor(Alignment alignment) =>
      alignment == this.alignment ? offset : Offset(offset.dx, -offset.dy);

  /// The [alignment] the tooltip is shown with. It is the opposite one if
  /// the tooltip fits only there.
  ///
  /// Shells use it to place an arrow (e.g. [TooltipShell.bubble]). They must be
  /// applied before the decorations that cover the whole screen: there is
  /// no side after them, so it is always the [alignment].
  Alignment alignmentOf(BuildContext context) =>
      TooltipPlacement._maybeOf(context)?.alignment ?? alignment;

  /// Offset the tooltip was shifted by to stay within the screen.
  ///
  /// Shells use it to keep pointing at the target
  /// (e.g. [TooltipShell.bubble] arrow).
  ///
  /// It is changed during layout, so use it only for painting, e.g. as `repaint`
  /// of a [CustomPainter]. [ValueListenableBuilder] throws.
  static ValueListenable<Offset> shiftOf(BuildContext context) =>
      TooltipPlacement._maybeOf(context)?.shift ?? const _ZeroShift();

  /// Makes [child] follow the target.
  ///
  /// Applied automatically on insert. Decorations that cover the whole screen
  /// (e.g. [EasyDialogAnimation.blurBackground]) call it on the dialog content
  /// themselves, so only the content follows the target.
  Widget follow(Widget child) {
    _shared.followApplied = true;

    return _TooltipFollower(dialog: this, child: child);
  }

  @override
  EasyOverlayBoxInsertion createInsert(Widget decorated) => super.createInsert(
        _TooltipScope(dialog: this, child: followOnce(decorated)),
      );

  @override
  void init() {
    // The previous one could belong to another dialog of the same template or
    // to the previous show.
    // Decorations are initialized next, they could already call [follow].
    _shared = _TooltipShared.ofShow(_shared);
    super.init();
  }

  @override
  EasyDialog clone() {
    return TooltipDialog(
      content: content,
      targetId: targetId,
      alignment: alignment,
      offset: offset,
      decoration: decoration,
      animationConfiguration: animationConfiguration,
      autoHideDuration: autoHideDuration,
      id: id,
    ).._shared = _shared;
  }
}

/// For the decorations of the package.
extension TooltipDecorations on TooltipDialog {
  /// [TooltipDialog.followerAnchor] of the side the tooltip is shown on.
  Alignment followerAnchorOf(BuildContext context) =>
      TooltipDialog._followerAnchorFor(alignmentOf(context));

  /// The same as [TooltipDialog.follow], but does nothing if a decoration has
  /// already called it.
  Widget followOnce(Widget child) =>
      _shared.followApplied ? child : follow(child);
}

class _TooltipShared {
  bool followApplied;

  /// Whether [TooltipDialog.follow] was called before the show, it is `null`
  /// until then.
  final bool? _followAppliedBefore;

  _TooltipShared()
      : followApplied = false,
        _followAppliedBefore = null;

  _TooltipShared._(this.followApplied) : _followAppliedBefore = followApplied;

  factory _TooltipShared.ofShow(_TooltipShared previous) => _TooltipShared._(
        previous._followAppliedBefore ?? previous.followApplied,
      );
}

/// Provides the dialog that is shown: [TooltipDialog.follow] can be called on
/// its template or on a clone made by decorations.
class _TooltipScope extends InheritedWidget {
  final TooltipDialog dialog;

  const _TooltipScope({required this.dialog, required super.child});

  static TooltipDialog of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_TooltipScope>()!.dialog;

  @override
  bool updateShouldNotify(_TooltipScope oldWidget) =>
      oldWidget.dialog != dialog;
}
