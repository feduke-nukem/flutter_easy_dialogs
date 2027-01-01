import 'dart:math' as math;

import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart';

part 'bubble.dart';

/// An [EasyDialogDecoration] specific to the [TooltipDialog].
abstract base class const TooltipShell()
    extends EasyDialogDecoration<TooltipDialog> {
  /// @nodoc
  this;

  /// Bubble with an arrow pointing to the target.
  ///
  /// The arrow side is derived from [TooltipDialog.alignmentOf].
  const factory TooltipShell.bubble({
    Color? backgroundColor,
    EdgeInsets padding,
    BorderRadius borderRadius,
    BorderSide side,
    double arrowLength,
    double arrowBaseWidth,
    List<BoxShadow> shadows,
    TextStyle? textStyle,
  }) = _Bubble;
}
