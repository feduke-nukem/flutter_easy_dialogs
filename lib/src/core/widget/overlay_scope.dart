import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_host.dart';

/// Shows the dialogs of a page or a widget inside of the application.
class OverlayScope extends StatefulWidget {
  final Widget child;

  /// The one of the application, it is not disposed with the scope.
  final EasyDialogsController? controller;

  const OverlayScope({required this.child, this.controller, super.key});

  @override
  State<OverlayScope> createState() => _OverlayScopeState();
}

class _OverlayScopeState extends OverlayHostState<OverlayScope> {
  late final _defaultController = EasyDialogsController();

  /// It is `null` if another scope has taken the [controller].
  AndroidBackScope? _backScope;

  @override
  EasyDialogsController get controller =>
      widget.controller ?? _defaultController;

  @override
  late final AndroidBackHandler backHandler;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: buildOverlay(
          content: OverlayEntry(
            // Without it the scope could not be used in an unbounded space.
            canSizeOverlay: true,
            builder: (_) => widget.child,
          ),
        ),
      );

  @override
  void initState() {
    super.initState();
    final application = OverlayHostScope.maybeOf(context);

    if (application == null) {
      throw FlutterError(
        'FlutterEasyDialogs.scope must be used below FlutterEasyDialogs, '
        'e.g. MaterialApp(builder: FlutterEasyDialogs.builder())',
      );
    }

    backHandler = application.backHandler;
    _attach();
  }

  @override
  void didUpdateWidget(OverlayScope oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller == widget.controller) {
      return;
    }

    _detach();
    _attach();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    backHandler.refresh();
  }

  @override
  void dispose() {
    _detach();
    _defaultController.dispose();
    super.dispose();
  }

  /// It ignores [TickerMode], otherwise a dialog of a covered page or of a
  /// hidden tab is not hidden until the user returns to it.
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);

  void _attach() {
    _releaseController();
    controller.attach(this);
    final backScope = AndroidBackScope(
      controller: controller,
      isReachable: _isReachable,
    );
    backHandler.addScope(backScope);
    _backScope = backScope;
  }

  void _detach() {
    final backScope = _backScope;

    if (backScope == null) {
      return;
    }

    _backScope = null;
    backHandler.removeScope(backScope);
    backScope.controller.detach();
  }

  /// A scope with another key is created before the previous one is disposed.
  void _releaseController() {
    final previous = controller.host;

    if (previous is! _OverlayScopeState) {
      assert(previous == null, 'The controller is used by the application');

      return;
    }

    previous._detach();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isShared = previous.mounted && previous._backScope == null;
      assert(
        !isShared,
        'EasyDialogsController is used by several FlutterEasyDialogs.scope',
      );
    });
  }

  bool _isReachable() {
    var route = ModalRoute.of(context);

    while (route != null) {
      if (!route.isCurrent) {
        return false;
      }

      route = ModalRoute.of(route.navigator!.context);
    }

    // The first one is `false` in a hidden tab of an [IndexedStack], the second
    // one is `false` in a hidden tab of a [CupertinoTabScaffold].
    // The minimum version of Flutter does not have `TickerMode.valuesOf`.
    // ignore: deprecated_member_use
    final isInVisibleTab = Visibility.of(context) && TickerMode.of(context);

    return isInVisibleTab;
  }
}
