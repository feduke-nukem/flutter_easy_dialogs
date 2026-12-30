import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

void main() {
  /// Whether Android has to send the back events to Flutter.
  final sent = <bool>[];
  late BuildContext root;

  Future<void> pumpApp(WidgetTester widgetTester) async {
    widgetTester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          sent.add(call.arguments as bool);
        }

        return null;
      },
    );
    await widgetTester.pumpWidget(
      app(
        child: Builder(
          builder: (context) {
            root = context;

            return const SizedBox();
          },
        ),
      ),
    );
    await widgetTester.pumpAndSettle();
  }

  void resume(WidgetTester widgetTester) => widgetTester.binding
      .handleAppLifecycleStateChanged(AppLifecycleState.resumed);

  Future<void> openPage(WidgetTester widgetTester) async {
    Navigator.of(root).push<void>(
      MaterialPageRoute(builder: (_) => const SizedBox()),
    );
    await widgetTester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester widgetTester, {
    Widget content = const SizedBox(),
  }) async {
    easyOverlayState.controller.show(EasyDialog.fullScreen(content: content));
    await widgetTester.pumpAndSettle();
  }

  Future<void> hide(WidgetTester widgetTester) async {
    easyOverlayState.controller.hide(id: FullScreenDialog.defaultId);
    await widgetTester.pumpAndSettle();
  }

  setUp(sent.clear);

  testWidgets('back is sent to Flutter while a dialog is shown',
      (widgetTester) async {
    resume(widgetTester);
    await pumpApp(widgetTester);
    sent.clear();

    await show(widgetTester);
    expect(sent, [true]);

    await hide(widgetTester);
    expect(sent, [true, false]);
  });

  testWidgets('the application is restored as it is after the dialog',
      (widgetTester) async {
    resume(widgetTester);
    await pumpApp(widgetTester);
    await openPage(widgetTester);
    await show(widgetTester);
    sent.clear();

    Navigator.of(root).pop();
    await widgetTester.pumpAndSettle();
    expect(sent, isEmpty);

    await hide(widgetTester);
    expect(sent, [false]);
  });

  testWidgets('a navigator inside of the dialog does not affect it',
      (widgetTester) async {
    resume(widgetTester);
    await pumpApp(widgetTester);
    await openPage(widgetTester);
    sent.clear();

    await show(
      widgetTester,
      content: HeroControllerScope.none(
        child: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => const SizedBox(),
          ),
        ),
      ),
    );
    expect(sent, [true]);

    await hide(widgetTester);
    expect(sent, [true, true]);
  });

  testWidgets('other dialogs do not affect it', (widgetTester) async {
    resume(widgetTester);
    await pumpApp(widgetTester);
    sent.clear();

    easyOverlayState.controller.show(
      EasyDialog.positioned(content: const SizedBox(), autoHideDuration: null),
    );
    await widgetTester.pumpAndSettle();
    expect(sent, isEmpty);

    await openPage(widgetTester);
    expect(sent, [true]);
  });

  testWidgets('it is sent again when the application is resumed',
      (widgetTester) async {
    await pumpApp(widgetTester);
    // The application is not started yet.
    await show(widgetTester);
    expect(sent, isEmpty);

    resume(widgetTester);
    await widgetTester.idle();
    expect(sent, [true]);

    await hide(widgetTester);
    sent.clear();
    widgetTester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await widgetTester.idle();
    expect(sent, isEmpty);
  });

  testWidgets('the application is restored when the dialogs are removed',
      (widgetTester) async {
    resume(widgetTester);
    await pumpApp(widgetTester);
    await show(widgetTester);
    sent.clear();

    await widgetTester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(sent, contains(false));
    expect(sent, isNot(contains(true)));
  });
}
