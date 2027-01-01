import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_host.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the dialogs of the whole application.
class const OverlayProvider({required final Widget child, super.key})
    extends StatefulWidget {
  static final stateKey = GlobalKey<OverlayProviderState>();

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
        child: buildOverlay(content: OverlayEntry(builder: _buildApplication)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    assert(_debugCheckTheme());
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

  /// The dialogs do not see the theme of `package:flutter/material.dart`.
  bool _debugCheckTheme() {
    if (context.findAncestorWidgetOfExactType<Theme>() != null) {
      return true;
    }

    context.visitAncestorElements((element) {
      // By the name, not to import the deprecated library.
      if (element.widget.runtimeType.toString() != 'MaterialApp') {
        return true;
      }

      FlutterError.reportError(
        FlutterErrorDetails(
          library: 'flutter_easy_dialogs',
          exception: FlutterError(
            'FlutterEasyDialogs does not see the theme of the application.\n'
            'The application uses package:flutter/material.dart, but '
            'flutter_easy_dialogs 6 uses package:material_ui.\n'
            'Migrate the application to material_ui, wrap FlutterEasyDialogs '
            'with a theme of material_ui or stay on flutter_easy_dialogs 5, '
            'see https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html',
          ),
        ),
      );

      return false;
    });

    return true;
  }

  void _dispatch(NavigationNotification notification) {
    // It could be removed in the same frame as a scope.
    if (!mounted) {
      return;
    }

    notification.dispatch(context);
  }
}
