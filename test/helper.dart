import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_provider.dart';
import 'package:flutter_easy_dialogs/src/tooltip/tooltip.dart';
import 'package:flutter_test/flutter_test.dart';

final _key = GlobalKey<OverlayProviderState>();

OverlayProviderState get easyOverlayState => _key.currentState!;

const dialogKey = ValueKey('dialog');
const testCurve = Curves.linear;

Widget app({Widget? child, ThemeData? theme}) => MaterialApp(
      theme: theme,
      builder: (context, child) => TooltipTargetsScope(
        child: createHost(child: child ?? const SizedBox()),
      ),
      home: child != null ? Builder(builder: (context) => child) : null,
    );

Widget createHost({required Widget child}) =>
    OverlayProvider(key: _key, child: child);

AnimationController createTestController() => AnimationController(
      vsync: const TestVSync(),
    );

Future<void> showAndHide(
  WidgetTester widgetTester,
  EasyDialog dialog, {
  Duration pumpAndSettleDuration = const Duration(seconds: 3),
}) async {
  await widgetTester.pumpWidget(
    app(),
  );

  easyOverlayState.controller.show(dialog);

  await widgetTester.pumpAndSettle(pumpAndSettleDuration);

  expect(find.byKey(dialogKey), findsOneWidget);

  easyOverlayState.controller.hide(id: dialog.id);

  await widgetTester.pumpAndSettle(pumpAndSettleDuration);

  expect(find.byKey(dialogKey), findsNothing);
}

/// Sends the message from the platform and returns the reply.
Future<Object?> sendFromPlatform(
  WidgetTester widgetTester,
  MethodChannel channel,
  MethodCall call,
) async {
  Object? reply;
  widgetTester.binding.defaultBinaryMessenger
      .handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(call),
        (data) => reply = channel.codec.decodeEnvelope(data!),
      )
      .ignore();
  await widgetTester.pump();

  return reply;
}

Future<Object?> pressBack(WidgetTester widgetTester) => sendFromPlatform(
      widgetTester,
      SystemChannels.navigation,
      const MethodCall('popRoute'),
    );

/// Android 14 sends the button as a gesture without a touch.
Future<void> pressBackAsGesture(WidgetTester widgetTester) async {
  await sendFromPlatform(
    widgetTester,
    SystemChannels.backGesture,
    const MethodCall('startBackGesture', {'progress': 0.0, 'swipeEdge': 0}),
  );
  await commitGesture(widgetTester);
}

Future<void> startGesture(WidgetTester widgetTester) => sendFromPlatform(
      widgetTester,
      SystemChannels.backGesture,
      const MethodCall('startBackGesture', _touch),
    );

Future<void> updateGesture(WidgetTester widgetTester) => sendFromPlatform(
      widgetTester,
      SystemChannels.backGesture,
      const MethodCall('updateBackGestureProgress', _touch),
    );

Future<void> commitGesture(WidgetTester widgetTester) => sendFromPlatform(
      widgetTester,
      SystemChannels.backGesture,
      const MethodCall('commitBackGesture'),
    );

Future<void> cancelGesture(WidgetTester widgetTester) => sendFromPlatform(
      widgetTester,
      SystemChannels.backGesture,
      const MethodCall('cancelBackGesture'),
    );

const _touch = {
  'touchOffset': [5.0, 300.0],
  'progress': 0.3,
  'swipeEdge': 0,
};
