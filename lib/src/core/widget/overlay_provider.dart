import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_host.dart';

/// Shows the dialogs of the whole application.
class OverlayProvider extends StatefulWidget {
  static final stateKey = GlobalKey<OverlayProviderState>();

  final Widget child;

  const OverlayProvider({
    required this.child,
    super.key,
  });

  @override
  State<OverlayProvider> createState() => OverlayProviderState();
}

class OverlayProviderState extends OverlayHostState<OverlayProvider>
    with TickerProviderStateMixin {
  @override
  late final controller = EasyDialogsController(this);

  @override
  late final AndroidBackHandler backHandler;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      onNotification: backHandler.onNotification,
      child: Material(
        child: buildOverlay(
          content: EasyDialogsOverlayEntry(builder: _buildApplication),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    backHandler = AndroidBackHandler(
      controller: controller,
      dispatch: _dispatch,
    )..register(context);
  }

  @override
  void dispose() {
    // super requires the tickers of the dialogs to be stopped.
    controller.dispose();
    backHandler.dispose();
    super.dispose();
  }

  Widget _buildApplication(BuildContext context) =>
      NotificationListener<NavigationNotification>(
        onNotification: backHandler.onApplicationNotification,
        child: widget.child,
      );

  void _dispatch(NavigationNotification notification) {
    // It could be removed in the same frame as a scope.
    if (!mounted) {
      return;
    }

    notification.dispatch(context);
  }
}
