import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart';

part 'banner.dart';

/// An [EasyDialogDecoration] specific to the [PositionedDialog].
abstract base class const PositionedShell()
    extends EasyDialogDecoration<PositionedDialog> {
  /// @nodoc
  this;

  /// Provide some sort of shape to the dialog.
  const factory PositionedShell.banner({
    Color? backgroundColor,
    EdgeInsets padding,
    EdgeInsets margin,
    BorderRadius borderRadius,
  }) = _Banner;
}
