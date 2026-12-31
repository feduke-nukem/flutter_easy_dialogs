import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

void main() {
  test(
    'create all',
    () {
      expect(() => EasyDialogDismiss.animatedTap(), returnsNormally);
      expect(
        () => EasyDialogDismiss.tap(),
        returnsNormally,
      );
      expect(
        () => EasyDialogDismiss.swipe(),
        returnsNormally,
      );
      expect(
        () => EasyDialogDismiss.tapOutside(),
        returnsNormally,
      );
    },
  );
  testWidgets('show, tap, dismissed, animated tap', (widgetTester) async {
    await widgetTester.pumpWidget(
      app(),
    );
    const position = EasyDialogPosition.top;

    unawaited(
      easyOverlayState.controller.show(
        EasyDialog.positioned(
          decoration: EasyDialogDismiss.animatedTap(),
          content: Text(
            'BANNER',
            key: dialogKey,
            style: TextStyle(fontSize: 30),
          ),
          position: position,
        ),
      ),
    );
    await widgetTester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.byKey(dialogKey), findsOneWidget);

    final banner = find.byKey(dialogKey);

    final gesture = await widgetTester.press(banner);

    await gesture.up();

    await widgetTester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.byKey(dialogKey), findsNothing);
  });

  testWidgets('show, tap dismissible', (widgetTester) async {
    await widgetTester.pumpWidget(
      app(),
    );
    const position = EasyDialogPosition.top;

    unawaited(
      easyOverlayState.controller.show(
        PositionedDialog(
          autoHideDuration: null,
          decoration: EasyDialogDismiss.tap(),
          content: Text(
            'BANNER',
            key: dialogKey,
            style: TextStyle(fontSize: 30),
          ),
          position: position,
        ),
      ),
    );
    await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

    expect(find.byKey(dialogKey), findsOneWidget);

    final banner = find.byKey(dialogKey);

    await widgetTester.tap(banner);

    await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

    expect(find.byKey(dialogKey), findsNothing);
  });
  testWidgets('show, tap gesture dismissible, but did not dismiss',
      (widgetTester) async {
    await widgetTester.pumpWidget(
      app(),
    );
    const position = EasyDialogPosition.top;

    easyOverlayState.controller.show(
      EasyDialog.positioned(
        autoHideDuration: null,
        decoration: EasyDialogDismiss.tap(
          willDismiss: () => false,
        ),
        content: Text(
          'BANNER',
          key: dialogKey,
          style: TextStyle(fontSize: 30),
        ),
        position: position,
      ),
    );
    await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

    expect(find.byKey(dialogKey), findsOneWidget);

    final banner = find.byKey(dialogKey);

    await widgetTester.tap(banner);

    await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

    expect(find.byKey(dialogKey), findsOneWidget);
  });

  group('tap outside', () {
    Future<Future<Object?>> show(
      WidgetTester widgetTester, {
      EasyWillDismiss? willDismiss,
    }) async {
      await widgetTester.pumpWidget(app());
      final result = easyOverlayState.controller.show(
        const ColoredBox(
          key: dialogKey,
          color: Colors.red,
          child: SizedBox.square(dimension: 50.0),
        )
            .positioned(
              position: EasyDialogPosition.center,
              autoHideDuration: null,
            )
            .tapOutside(onDismissed: () => 1, willDismiss: willDismiss),
      );
      await widgetTester.pumpAndSettle();

      return result;
    }

    testWidgets('tap inside - not dismissed', (widgetTester) async {
      await show(widgetTester);

      await widgetTester.tap(find.byKey(dialogKey), warnIfMissed: false);
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsOneWidget);
    });

    testWidgets('tap outside - dismissed with result', (widgetTester) async {
      final result = await show(widgetTester);

      await widgetTester.tapAt(Offset.zero);
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsNothing);
      expect(await result, 1);
    });

    testWidgets('drag outside - not dismissed', (widgetTester) async {
      await show(widgetTester);

      await widgetTester.dragFrom(Offset.zero, const Offset(0.0, 100.0));
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsOneWidget);
    });

    testWidgets('tap outside, will dismiss false - not dismissed',
        (widgetTester) async {
      await show(widgetTester, willDismiss: () => false);

      await widgetTester.tapAt(Offset.zero);
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsOneWidget);
    });
  });

  group('swipe', () {
    testWidgets('show, tap, dismissed, horizontal swipe dismissible',
        (widgetTester) async {
      await widgetTester.pumpWidget(
        app(),
      );
      const position = EasyDialogPosition.top;

      unawaited(
        easyOverlayState.controller.show(
          EasyDialog.positioned(
            autoHideDuration: null,
            decoration: EasyDialogDismiss.swipe(),
            content: Text(
              'BANNER',
              key: dialogKey,
              style: TextStyle(fontSize: 30),
            ),
            position: position,
          ),
        ),
      );
      await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

      expect(find.byKey(dialogKey), findsOneWidget);

      final banner = find.byKey(dialogKey);

      await widgetTester.drag(banner, const Offset(500, 0));

      await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

      expect(find.byKey(dialogKey), findsNothing);
    });

    testWidgets('show, tap, dismissed, vertical swipe dismissible',
        (widgetTester) async {
      await widgetTester.pumpWidget(
        app(),
      );
      const position = EasyDialogPosition.top;

      unawaited(
        easyOverlayState.controller.show(
          EasyDialog.positioned(
            autoHideDuration: null,
            decoration: EasyDialogDismiss.swipe(
              direction: DismissDirection.vertical,
            ),
            content: Text(
              'BANNER',
              key: dialogKey,
              style: TextStyle(fontSize: 30),
            ),
            position: position,
          ),
        ),
      );
      await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

      expect(find.byKey(dialogKey), findsOneWidget);

      final banner = find.byKey(dialogKey);

      await widgetTester.drag(banner, const Offset(0, -500));

      await widgetTester.pumpAndSettle(_pumpAndSettleDuration);

      expect(find.byKey(dialogKey), findsNothing);
    });
  });

  for (final way in _ways) {
    group('user dismisses with ${way.name}', () {
      late List<String> log;
      setUp(() => log = []);

      Future<EasyDialog> show(
        WidgetTester widgetTester, {
        EasyWillDismiss? willDismiss,
        OnEasyDismissed? onDismissed,
      }) async {
        final dialog = way.createDialog(
          () {
            log.add('asked');

            return willDismiss?.call() ?? true;
          },
          () {
            log.add('dismissed');

            return onDismissed?.call();
          },
        );
        await widgetTester.pumpWidget(app());
        easyOverlayState.controller.show<Object>(dialog).then(
              (value) => log.add('result: $value'),
              onError: (Object error) => log.add('error: $error'),
            );
        await widgetTester.pumpAndSettle();

        return dialog;
      }

      testWidgets('asks, notifies and hides', (widgetTester) async {
        await show(widgetTester, onDismissed: () => 5);

        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();

        expect(log, ['asked', 'dismissed', 'result: 5']);
        expect(find.byKey(dialogKey), findsNothing);
      });

      testWidgets('asks again after a refusal', (widgetTester) async {
        var isAllowed = false;
        await show(widgetTester, willDismiss: () => isAllowed);

        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();
        expect(log, ['asked']);
        expect(find.byKey(dialogKey), findsOneWidget);

        isAllowed = true;
        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();
        expect(log, ['asked', 'asked', 'dismissed', 'result: null']);
        expect(find.byKey(dialogKey), findsNothing);
      });

      testWidgets('asks once until there is an answer', (widgetTester) async {
        final answer = Completer<bool>();
        await show(widgetTester, willDismiss: () => answer.future);

        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();
        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();
        expect(log, ['asked']);

        answer.complete(true);
        await widgetTester.pumpAndSettle();
        expect(log, ['asked', 'dismissed', 'result: null']);
      });

      testWidgets('ignores an answer after the removal', (widgetTester) async {
        final answer = Completer<bool>();
        final dialog = await show(
          widgetTester,
          willDismiss: () => answer.future,
        );

        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();
        easyOverlayState.controller.hide(id: dialog.id, result: 1);
        await widgetTester.pumpAndSettle();
        answer.complete(true);
        await widgetTester.pumpAndSettle();

        expect(log, ['asked', 'result: 1']);
        expect(widgetTester.takeException(), isNull);
      });

      testWidgets('hides if onDismissed fails', (widgetTester) async {
        await show(widgetTester, onDismissed: () => throw 'failed');

        await way.dismiss(widgetTester);
        await widgetTester.pumpAndSettle();

        expect(log, ['asked', 'dismissed', 'error: failed']);
        expect(find.byKey(dialogKey), findsNothing);
      });
    });
  }

  testWidgets('a dialog is dismissed only once', (widgetTester) async {
    var dismissed = 0;
    await widgetTester.pumpWidget(app());
    easyOverlayState.controller.show(
      _content.positioned(autoHideDuration: null).tap(
            onDismissed: () => dismissed++,
          ),
    );
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(dialogKey));
    await widgetTester.pump();
    await widgetTester.pump(const Duration(milliseconds: 50));
    await widgetTester.tap(find.byKey(dialogKey));
    await widgetTester.pumpAndSettle();

    expect(dismissed, 1);
  });

  testWidgets('a dialog could be dismissed instantly', (widgetTester) async {
    await widgetTester.pumpWidget(app());
    easyOverlayState.controller.show(
      _content.positioned(autoHideDuration: null).tap(instantly: true),
    );
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(dialogKey));
    await widgetTester.pump();

    expect(find.byKey(dialogKey), findsNothing);
  });

  testWidgets('back button does not hide a dialog without androidWillPop',
      (widgetTester) async {
    await widgetTester.pumpWidget(app());
    easyOverlayState.controller.show(_content.fullScreen());
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsOneWidget);
  });

  testWidgets('a dialog could be dismissed after willDismiss failed',
      (widgetTester) async {
    final dialog = _content.fullScreen(androidWillPop: () => true);
    await widgetTester.pumpWidget(app());
    easyOverlayState.controller.show(dialog);
    await widgetTester.pumpAndSettle();

    await expectLater(
      dialog.context.confirmDismiss(() => throw 'failed'),
      throwsA('failed'),
    );
    await widgetTester.pumpAndSettle();
    expect(find.byKey(dialogKey), findsOneWidget);

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();
    expect(find.byKey(dialogKey), findsNothing);
  });

  for (final isParent in [false, true]) {
    testWidgets(
        'swipe returns the dialog if willDismiss fails, '
        'it is of the parent: $isParent', (widgetTester) async {
      final errors = <Object>[];
      final places = <Rect>[];
      var asked = 0;
      Future<bool> ask() async {
        asked++;

        return asked == 1 ? throw 'failed' : true;
      }

      await runZonedGuarded(
        () async {
          final dialog = _positioned;
          await widgetTester.pumpWidget(app());
          easyOverlayState.controller.show(
            isParent
                ? dialog
                    .tap(willDismiss: ask)
                    .swipe(direction: DismissDirection.horizontal)
                : dialog.swipe(
                    direction: DismissDirection.horizontal,
                    willDismiss: ask,
                  ),
          );
          await widgetTester.pumpAndSettle();
          places.add(widgetTester.getRect(find.byKey(dialogKey)));

          await _swipe(widgetTester);
          await widgetTester.pumpAndSettle();
          places.add(widgetTester.getRect(find.byKey(dialogKey)));

          await _swipe(widgetTester);
          await widgetTester.pumpAndSettle();
        },
        (error, _) => errors.add(error),
      );

      expect(errors, ['failed']);
      expect(places.last, places.first);
      expect(find.byKey(dialogKey), findsNothing);
    });
  }

  testWidgets('swipe does not call onDismissed after the dialog is removed',
      (widgetTester) async {
    final log = <String>[];
    var isResizing = false;
    await widgetTester.pumpWidget(app());
    final dialog = _positioned.swipe(
      direction: DismissDirection.horizontal,
      resizeDuration: const Duration(milliseconds: 300),
      onResize: () => isResizing = true,
      onDismissed: () => log.add('dismissed'),
    );
    easyOverlayState.controller.show(dialog).then((value) {
      log.add('result: $value');
    });
    await widgetTester.pumpAndSettle();

    await _swipe(widgetTester);
    for (var i = 0; i < 100 && !isResizing; i++) {
      await widgetTester.pump(const Duration(milliseconds: 10));
    }
    expect(isResizing, isTrue);

    // The resize ends in the same frame that removes the dialog.
    easyOverlayState.controller.hide(id: dialog.id, instantly: true, result: 7);
    await widgetTester.pump(const Duration(seconds: 1));
    await widgetTester.pumpAndSettle();

    expect(log, ['result: 7']);
  });

  testWidgets('swipe does not hide the dialog that is shown again',
      (widgetTester) async {
    var isResizing = false;
    await widgetTester.pumpWidget(app());
    final dialog = const ColoredBox(
      key: dialogKey,
      color: Colors.red,
      child: SizedBox(height: 100.0, width: 100.0),
    ).positioned(
      autoHideDuration: null,
      decoration: EasyDialogDismiss.swipe(
        resizeDuration: const Duration(milliseconds: 300),
        onResize: () => isResizing = true,
      ),
    );
    final controller = easyOverlayState.controller;
    controller.show(dialog);
    await widgetTester.pumpAndSettle();
    await _swipe(widgetTester);

    for (var i = 0; i < 100 && !isResizing; i++) {
      await widgetTester.pump(const Duration(milliseconds: 10));
    }
    expect(isResizing, isTrue);

    // The resize ends in the same frame that replaces the dialog.
    controller.hide(id: dialog.id, instantly: true);
    controller.show(dialog);
    await widgetTester.pump(const Duration(seconds: 1));
    await widgetTester.pumpAndSettle();

    expect(dialog.isShown, isTrue);
    expect(find.byKey(dialogKey), findsOneWidget);
  });

  testWidgets('swipe takes willDismiss of the parent', (widgetTester) async {
    await widgetTester.pumpWidget(app());
    easyOverlayState.controller.show(
      _content
          .positioned(autoHideDuration: null)
          .tap(willDismiss: () => false)
          .swipe(),
    );
    await widgetTester.pumpAndSettle();
    final position = widgetTester.getCenter(find.byKey(dialogKey));

    await widgetTester.drag(find.byKey(dialogKey), const Offset(500.0, 0.0));
    await widgetTester.pumpAndSettle();

    expect(widgetTester.getCenter(find.byKey(dialogKey)), position);
  });
}

const _pumpAndSettleDuration = Duration(seconds: 3);

const _content = ColoredBox(
  key: dialogKey,
  color: Colors.red,
  child: SizedBox.square(dimension: 50.0),
);

typedef _DismissWay = ({
  String name,
  EasyDialog Function(EasyWillDismiss, OnEasyDismissed) createDialog,
  Future<void> Function(WidgetTester) dismiss,
});

final _positioned = _content.positioned(
  position: EasyDialogPosition.center,
  autoHideDuration: null,
);

final _ways = <_DismissWay>[
  (
    name: 'tap',
    createDialog: (willDismiss, onDismissed) =>
        _positioned.tap(willDismiss: willDismiss, onDismissed: onDismissed),
    dismiss: _tap,
  ),
  (
    name: 'animated tap',
    createDialog: (willDismiss, onDismissed) => _positioned.animatedTap(
          willDismiss: willDismiss,
          onDismissed: onDismissed,
        ),
    dismiss: _tap,
  ),
  (
    name: 'tap outside',
    createDialog: (willDismiss, onDismissed) => _positioned.tapOutside(
          willDismiss: willDismiss,
          onDismissed: onDismissed,
        ),
    dismiss: (widgetTester) => widgetTester.tapAt(Offset.zero),
  ),
  (
    name: 'swipe',
    createDialog: (willDismiss, onDismissed) =>
        _positioned.swipe(willDismiss: willDismiss, onDismissed: onDismissed),
    dismiss: (widgetTester) => widgetTester.drag(
          find.byKey(dialogKey),
          const Offset(500.0, 0.0),
          warnIfMissed: false,
        ),
  ),
  (
    name: 'back button',
    createDialog: (willDismiss, onDismissed) => _content
        .fullScreen(androidWillPop: willDismiss)
        .tap(onDismissed: onDismissed),
    dismiss: pressBack,
  ),
];

Future<void> _swipe(WidgetTester widgetTester) => widgetTester.fling(
      find.byKey(dialogKey),
      const Offset(500.0, 0.0),
      2000.0,
    );

Future<void> _tap(WidgetTester widgetTester) =>
    widgetTester.tap(find.byKey(dialogKey));
