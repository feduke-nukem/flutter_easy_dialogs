import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';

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

class OverlayProviderState extends State<OverlayProvider>
    with TickerProviderStateMixin
    implements IEasyOverlay {
  late final EasyDialogsController controller;
  late final AndroidBackHandler _backHandler;
  final _overlayKey = GlobalKey<OverlayState>();
  @visibleForTesting
  final box = EasyDialogsOverlayBox();

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      onNotification: _backHandler.onNotification,
      child: Material(
        child: Overlay(
          key: _overlayKey,
          initialEntries: [EasyDialogsOverlayEntry(builder: _buildApplication)],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    controller = EasyDialogsController(this);
    _backHandler = AndroidBackHandler(
      controller: controller,
      dispatch: (notification) => notification.dispatch(context),
    )..register(context);
  }

  @override
  void dispose() {
    // super requires the tickers of the dialogs to be stopped.
    controller.dispose();
    _backHandler.dispose();
    super.dispose();
  }

  Widget _buildApplication(BuildContext context) =>
      NotificationListener<NavigationNotification>(
        onNotification: _backHandler.onApplicationNotification,
        child: widget.child,
      );

  @override
  void insertDialog(EasyOverlayBoxInsertion insertion) =>
      _overlayKey.currentState!.insert(insertion(box));

  @override
  void removeDialog(EasyOverlayBoxRemoval removal) => (removal(box))?.remove();
}
