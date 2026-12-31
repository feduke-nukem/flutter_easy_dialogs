part of 'full_screen_shell.dart';

final class const _ModalBanner({
  final EdgeInsets padding = const EdgeInsets.all(60.0),
  final EdgeInsets margin = const EdgeInsets.symmetric(horizontal: 15.0),
  final BoxDecoration? boxDecoration,
}) extends FullScreenShell {
  @override
  Widget call(FullScreenDialog dialog) {
    return Center(
      child: Container(
        padding: padding,
        decoration: boxDecoration,
        margin: margin,
        child: dialog.content,
      ),
    );
  }
}
