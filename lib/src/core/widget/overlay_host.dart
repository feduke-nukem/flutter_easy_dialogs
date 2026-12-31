import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';

/// Shows the dialogs of its [controller] above the application or a part of it.
abstract class OverlayHostState<T extends StatefulWidget> extends State<T>
    implements IEasyOverlay {
  final _overlayKey = GlobalKey<OverlayState>();
  @visibleForTesting
  final box = EasyDialogsOverlayBox();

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
  void insertDialog(EasyOverlayBoxInsertion insertion) =>
      _overlayKey.currentState!.insert(insertion(box));

  @override
  void removeDialog(EasyOverlayBoxRemoval removal) => (removal(box))?.remove();
}

/// Provides the closest host to its subtree, the dialogs included.
class OverlayHostScope extends InheritedWidget {
  final EasyDialogsController controller;
  final AndroidBackHandler backHandler;

  const OverlayHostScope({
    required this.controller,
    required this.backHandler,
    required super.child,
    super.key,
  });

  static OverlayHostScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<OverlayHostScope>();

  @override
  bool updateShouldNotify(OverlayHostScope oldWidget) =>
      oldWidget.controller != controller;
}
