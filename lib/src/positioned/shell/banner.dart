part of 'positioned_shell.dart';

/// Dialog banner.
final class const _Banner({
  /// Background color.
  ///
  /// Use [ThemeData.primaryColor] if null.
  final Color? backgroundColor,

  /// Padding.
  final EdgeInsets padding = const EdgeInsets.all(10.0),

  /// Margin.
  final EdgeInsets margin = EdgeInsets.zero,

  /// Border radius.
  final BorderRadius borderRadius = BorderRadius.zero,
}) extends PositionedShell {
  /// Creates an instance of [_Banner].
  this;

  @override
  Widget call(PositionedDialog dialog) {
    return Builder(
      builder: (context) {
        return Padding(
          padding: margin,
          child: ClipRRect(
            borderRadius: borderRadius,
            child: ColoredBox(
              color: backgroundColor ?? Theme.of(context).primaryColor,
              child: SafeArea(
                top: dialog.position == EasyDialogPosition.top,
                bottom: dialog.position == EasyDialogPosition.bottom,
                child: Padding(
                  padding: padding,
                  child: SizedBox(
                    width: double.infinity,
                    child: dialog.content,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
