import 'package:flutter/widgets.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';

/// Shows the dialogs of its [controller] above the application or a part of it.
abstract class OverlayHostState<T extends StatefulWidget> extends State<T>
    implements IEasyOverlay {
  final _overlayKey = GlobalKey<OverlayState>();

  EasyDialogsController get controller;

  /// There is a single one for all the hosts of the application.
  AndroidBackHandler get backHandler;

  /// The [content] is what the dialogs are shown above.
  @protected
  Widget buildOverlay({required OverlayEntry content}) => OverlayHostScope(
    controller: controller,
    backHandler: backHandler,
    child: Overlay(key: _overlayKey, initialEntries: [content]),
  );

  @override
  void insert(OverlayEntry entry) => _overlayKey.currentState!.insert(entry);
}

/// Provides the closest host to its subtree, the dialogs included.
class const OverlayHostScope({
  required final EasyDialogsController controller,
  required final AndroidBackHandler backHandler,
  required super.child,
  super.key,
}) extends InheritedWidget {
  static OverlayHostScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<OverlayHostScope>();

  @override
  bool updateShouldNotify(OverlayHostScope oldWidget) =>
      oldWidget.controller != controller;
}
