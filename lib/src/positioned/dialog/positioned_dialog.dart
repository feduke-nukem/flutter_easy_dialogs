import 'package:flutter/material.dart';

import '../../core/core.dart';

/// [EasyDialog] that is shown at a specific [EasyDialogPosition].
final class PositionedDialog({
  required super.content,

  /// The position where the dialog will be shown.
  final EasyDialogPosition position = defaultPosition,
  super.decoration,
  super.animationConfiguration = defaultAnimationConfiguration,
  super.autoHideDuration = defaultAutoHideDuration,
  Object? id,
}) extends EasyDialog {
  static const defaultPosition = EasyDialogPosition.top;
  static const defaultAnimationConfiguration =
      const EasyDialogAnimationConfiguration.bounded(
        duration: Duration(milliseconds: 500),
        reverseDuration: Duration(milliseconds: 500),
      );
  static const defaultAutoHideDuration = Duration(seconds: 3);

  static EasyDialogPosition? maybeOf(BuildContext context) =>
      _PositionedDialogScope.maybeOf(context)?.position;

  /// Creates an instance of [PositionedDialog].
  this : super(id: id ?? position);

  @override
  EasyOverlayBoxInsertion createInsert(Widget decorated) {
    return super.createInsert(
      _PositionedDialogScope(
        child: Align(alignment: position.alignment, child: decorated),
        position: position,
      ),
    );
  }

  @override
  EasyDialog clone() {
    return PositionedDialog(
      content: content,
      position: position,
      decoration: decoration,
      animationConfiguration: animationConfiguration,
      autoHideDuration: autoHideDuration,
      id: id,
    );
  }
}

/// Enum that represents the position of the dialog.
enum EasyDialogPosition(final AlignmentGeometry alignment) {
  top(Alignment.topCenter),
  bottom(Alignment.bottomCenter),
  center(Alignment.center),
}

class const _PositionedDialogScope({
  required super.child,
  required final EasyDialogPosition position,
}) extends InheritedWidget {
  static _PositionedDialogScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_PositionedDialogScope>();
  }

  @override
  bool updateShouldNotify(_PositionedDialogScope oldWidget) {
    return oldWidget.position != position;
  }
}
