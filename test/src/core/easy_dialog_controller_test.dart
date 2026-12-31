import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

final class _CallbackDecoration extends EasyDialogDecoration<EasyDialog> {
  final ValueChanged<String> onCall;

  const _CallbackDecoration(this.onCall);

  @override
  Widget call(EasyDialog dialog) {
    onCall('call');

    return dialog.content;
  }

  @override
  void init() => onCall('init');

  @override
  void onShow() => onCall('onShow');

  @override
  void onHidden() => onCall('onHidden');

  @override
  void dispose() => onCall('dispose');
}

class _FailingOverlay implements IEasyOverlay {
  @override
  Ticker createTicker(TickerCallback onTick) => throw 'failed';

  @override
  void insertDialog(EasyOverlayBoxInsertion insertion) {}

  @override
  void removeDialog(EasyOverlayBoxRemoval removal) {}
}

void main() {
  group('easy dialog controller', () {
    testWidgets('show different dialogs. entries correctly reflect', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(app());

      final controller = easyOverlayState.controller;

      controller.show(
        EasyDialog.positioned(content: Container(), autoHideDuration: null),
      );
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));
      controller.show(
        EasyDialog.positioned(
          content: Container(),
          position: EasyDialogPosition.bottom,
          autoHideDuration: null,
        ),
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(
        controller.entries.values.every(
          (element) => element.dialog is PositionedDialog,
        ),
        isTrue,
      );
      expect(controller.entries.length, equals(2));

      controller.show(
        EasyDialog.fullScreen(
          content: Container(),
          decoration: FullScreenShell.modalBanner(),
        ),
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(controller.entries.length, equals(3));
      expect(controller.entries.values.last.dialog, isA<FullScreenDialog>());
    });

    testWidgets('show different and hide where type', (widgetTester) async {
      await widgetTester.pumpWidget(app());

      final controller = easyOverlayState.controller;

      controller.show(
        EasyDialog.positioned(content: Container(), autoHideDuration: null),
      );
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));
      controller.show(
        EasyDialog.positioned(
          content: Container(),
          position: EasyDialogPosition.bottom,
          autoHideDuration: null,
        ),
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      controller.show(FullScreenDialog(content: Container()));

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      controller.hideWhere<PositionedDialog>((_) => true);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(controller.entries.length, equals(1));
      expect(controller.entries.values.first.dialog, isA<FullScreenDialog>());
    });

    testWidgets('show different and hide where', (widgetTester) async {
      await widgetTester.pumpWidget(app());

      final controller = easyOverlayState.controller;

      controller.show(
        EasyDialog.positioned(content: Container(), autoHideDuration: null),
      );
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));
      controller.show(
        EasyDialog.positioned(
          content: Container(),
          position: EasyDialogPosition.bottom,
          autoHideDuration: null,
        ),
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      controller.show(EasyDialog.fullScreen(content: Container()));

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      controller.hideWhere<PositionedDialog>(
        (element) => element.position == EasyDialogPosition.bottom,
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(controller.entries.length, equals(2));
      expect(controller.entries.values.first.dialog, isA<PositionedDialog>());
      expect(
        (controller.entries.values.first.dialog as PositionedDialog).position,
        EasyDialogPosition.top,
      );
      expect(controller.entries.values.last.dialog, isA<FullScreenDialog>());
    });

    testWidgets('show three positions and hide two of them', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(app());

      final controller = easyOverlayState.controller;
      final topDialog = EasyDialog.positioned(
        content: Container(),
        autoHideDuration: null,
      );

      expect(() => controller.hide(id: topDialog.id), throwsAssertionError);
      expect(controller.isShown(id: topDialog.id), isFalse);
      expect(() => controller.get(topDialog.id), throwsA(isA<FlutterError>()));

      controller.show(topDialog);
      final bottomDialog = EasyDialog.positioned(
        content: Container(),
        position: EasyDialogPosition.bottom,
        autoHideDuration: null,
      );
      controller.show(bottomDialog);

      final centerDialog = EasyDialog.positioned(
        content: Container(),
        position: EasyDialogPosition.center,
        autoHideDuration: null,
      );
      controller.show(centerDialog);
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(controller.isShown(id: topDialog.id), isTrue);
      expect(() => controller.get(topDialog.id), returnsNormally);

      controller.hideWhere<PositionedDialog>(
        (element) =>
            element.position == EasyDialogPosition.bottom ||
            element.position == EasyDialogPosition.center,
      );

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(topDialog.state, EasyDialogLifecycleState.shown);
      expect(bottomDialog.state, EasyDialogLifecycleState.disposed);
      expect(centerDialog.state, EasyDialogLifecycleState.disposed);
    });

    testWidgets(
      'show dialog with decoration and get decoration of exact type ',
      (widgetTester) async {
        await widgetTester.pumpWidget(app());

        final controller = easyOverlayState.controller;
        final dialog = EasyDialog.positioned(
          content: Container(),
          autoHideDuration: null,
          decoration: EasyDialogDismiss.tap().chained(_TestDecoration()),
        );

        controller.show(dialog);

        await widgetTester.pumpAndSettle(const Duration(seconds: 3));

        expect(
          dialog.context.getDecorationOfExactType<EasyDialogDismiss>(),
          isA<EasyDialogDismiss>(),
        );

        expect(
          EasyDialogDecoration.of<_TestDecoration>(dialog.context),
          isNotNull,
        );
      },
    );

    testWidgets('show dialog and dismiss with result', (widgetTester) async {
      await widgetTester.pumpWidget(app());

      int? result;
      final controller = easyOverlayState.controller;
      final dialog = EasyDialog.positioned(
        content: Container(
          height: 300.0,
          width: double.infinity,
          color: Colors.red,
          key: dialogKey,
        ),
        autoHideDuration: null,
        decoration: EasyDialogDismiss.tap(onDismissed: () => 0),
      );

      controller.show<int>(dialog).then((value) => result = value);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      final content = find.byKey(dialogKey);

      await widgetTester.tap(content);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(result, isNotNull);
      expect(result, equals(0));
    });

    testWidgets('show dialog that is shown => assertion error', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(app());

      final controller = easyOverlayState.controller;
      final dialog = EasyDialog.positioned(
        content: Container(),
        autoHideDuration: null,
      );

      controller.show(dialog);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(() => controller.show(dialog), throwsA(isA<AssertionError>()));
    });

    testWidgets('show multiple dismiss and find parent for child', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(app());

      int? result;
      final controller = easyOverlayState.controller;
      final parent = EasyDialogDismiss<PositionedDialog>.tap(
        onDismissed: () => 0,
      );
      final child = EasyDialogDismiss<PositionedDialog>.swipe();
      final decoration = PositionedShell.banner().combined([
        parent,
        EasyDialogAnimation<PositionedDialog>.fade().chained(
          EasyDialogAnimation.fade(),
        ),
        EasyDialogDecoration.builder(
          (context, dialog) =>
              Padding(padding: EdgeInsets.all(10), child: dialog.content),
        ),
        _TestDecoration(),
        child,
      ]);

      final dialog = EasyDialog.positioned(
        content: Container(
          height: 300.0,
          width: double.infinity,
          color: Colors.red,
          key: dialogKey,
        ),
        autoHideDuration: null,
        decoration: decoration,
      );

      controller.show<int>(dialog).then((value) => result = value);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      final foundParent = dialog.context
          .getParentDecorationOfType<EasyDialogDismiss>(child);

      expect(foundParent, isA<EasyDialogDismiss>());

      final content = find.byKey(dialogKey);

      expect(
        EasyDialogDecoration.maybeOf<_TestDecoration>(dialog.context),
        isNotNull,
      );

      await widgetTester.drag(content, const Offset(500, 0));

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      // derived from parent (tap) dismiss callback to child (swipe)
      // even if the callback wasn't passed to the child directly.
      expect(result, isNotNull);
      expect(result, equals(0));
    });
    testWidgets('show and hide via extension', (widgetTester) async {
      await widgetTester.pumpWidget(
        MaterialApp(builder: FlutterEasyDialogs.builder()),
      );

      int? result;

      final dialog = EasyDialog.positioned(
        content: Container(
          height: 300.0,
          width: double.infinity,
          color: Colors.red,
          key: dialogKey,
        ),
        autoHideDuration: null,
      )..show<int>().then((value) => result = value);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      final content = find.byKey(dialogKey);

      expect(content, findsOneWidget);
      expect(dialog.state, EasyDialogLifecycleState.shown);
      dialog.hide(result: 0);

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(result, isNotNull);
      expect(result, equals(0));
    });
    testWidgets('show dialog and use vsync of context', (widgetTester) async {
      await widgetTester.pumpWidget(
        MaterialApp(builder: FlutterEasyDialogs.builder()),
      );

      final dialog = EasyDialog.positioned(
        content: Container(),
        autoHideDuration: null,
        decoration: EasyDialogDecoration.none(),
      )..show();

      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(
        () => AnimationController(vsync: dialog.context.vsync),
        returnsNormally,
      );
    });
    testWidgets(
      'show dialog with decoration builder and all callbacks fire correctly',
      (widgetTester) async {
        await widgetTester.pumpWidget(
          MaterialApp(builder: FlutterEasyDialogs.builder()),
        );

        bool didInit = false;
        bool didShow = false;
        bool didShowed = false;
        bool didHide = false;
        bool didHided = false;
        bool didDispose = false;

        final dialog = EasyDialog.positioned(
          content: Container(),
          autoHideDuration: null,
          decoration: EasyDialogDecoration.builder(
            onDispose: () => didDispose = true,
            onInit: () => didInit = true,
            onShow: () => didShow = true,
            onShown: () => didShowed = true,
            onHide: () => didHide = true,
            onHidden: () => didHided = true,
            (context, dialog) => SizedBox(child: dialog.content),
          ),
        )..show();

        await widgetTester.pumpAndSettle(const Duration(seconds: 3));
        dialog.hide();
        await widgetTester.pumpAndSettle(const Duration(seconds: 3));

        expect(didInit, isTrue);
        expect(didShow, isTrue);
        expect(didShowed, isTrue);
        expect(didHide, isTrue);
        expect(didHided, isTrue);
        expect(didDispose, isTrue);
      },
    );

    testWidgets(
      'show the dialog with the same identity, previous hid => new shown',
      (widgetTester) async {
        await widgetTester.pumpWidget(app());
        const firsKey = Key('first');
        const secondKey = Key('second');

        final controller = easyOverlayState.controller;

        controller.show(
          EasyDialog.positioned(
            id: 'id',
            content: Container(
              color: Colors.red,
              height: 300,
              width: 300,
              key: firsKey,
            ),
            autoHideDuration: null,
            decoration: EasyDialogDecoration.none(),
          ),
        );

        await widgetTester.pumpAndSettle(const Duration(seconds: 3));

        expect(find.byKey(firsKey), findsOneWidget);

        controller.show(
          EasyDialog.positioned(
            id: 'id',
            content: Container(
              color: Colors.black12,
              height: 300,
              width: 300,
              key: secondKey,
            ),
            autoHideDuration: null,
            decoration: EasyDialogDecoration.none(),
          ),
        );
        await widgetTester.pumpAndSettle(const Duration(seconds: 3));

        expect(find.byKey(firsKey), findsNothing);
        expect(find.byKey(secondKey), findsOneWidget);
        expect(controller.entries.length, 1);
      },
    );

    Future<void> showAndHideWithAllExtensions(
      EasyDialog Function(Widget content) dialogBuilder,
      WidgetTester widgetTester,
    ) async {
      await widgetTester.pumpWidget(
        MaterialApp(builder: FlutterEasyDialogs.builder()),
      );
      const firsKey = Key('first');

      final dialog =
          dialogBuilder(
                Container(
                  color: Colors.red,
                  height: 300,
                  width: 300,
                  key: firsKey,
                ),
              )
              .fade()
              .expansion()
              .animatedTap()
              .draggable()
              .fadeBackground()
              .blurBackground()
              .tap()
              .swipe()
              .slideHorizontal()
              .slideVertical()
              .bounce();

      dialog.show();
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.byKey(firsKey), findsOneWidget);

      dialog.hide();
      await widgetTester.pumpAndSettle(const Duration(seconds: 3));
    }

    testWidgets('show the positioned dialog with all extensions', (
      widgetTester,
    ) async {
      await showAndHideWithAllExtensions(
        (content) => content.positioned(autoHideDuration: null),
        widgetTester,
      );
    });
    testWidgets('show the positioned dialog with all extensions', (
      widgetTester,
    ) async {
      await showAndHideWithAllExtensions(
        (content) => content.fullScreen(),
        widgetTester,
      );
    });
  });

  testWidgets('a draggable dialog is shown inside of an AlertDialog', (
    widgetTester,
  ) async {
    const key = ValueKey('content');
    await widgetTester.pumpWidget(app());

    easyOverlayState.controller.show(
      const SizedBox.square(key: key, dimension: 20.0)
          .positioned(autoHideDuration: null)
          .draggable()
          .decorate(const _AlertDecoration()),
    );
    await widgetTester.pumpAndSettle();

    expect(find.byKey(key), findsOneWidget);
  });

  group('hiding always completes', () {
    const id = EasyDialogPosition.top;

    EasyDialogsController controller() => easyOverlayState.controller;

    EasyDialog createDialog(
      String text, {
      Object dialogId = id,
      Duration? autoHideDuration,
      EasyDialogAnimationConfiguration animationConfiguration =
          PositionedDialog.defaultAnimationConfiguration,
      EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
    }) => EasyDialog.positioned(
      id: dialogId,
      content: Text(text),
      autoHideDuration: autoHideDuration,
      animationConfiguration: animationConfiguration,
      decoration: decoration,
    );

    /// Shows the dialog and records how the future is completed.
    void show<T extends Object?>(
      EasyDialog dialog,
      String name,
      List<String> log,
    ) => controller()
        .show<T>(dialog)
        .then(
          (value) {
            log.add('$name: $value');
          },
          onError: (Object error) {
            log.add('$name: ${error is TypeError ? 'TypeError' : error}');
          },
        );

    void hide(
      String name,
      List<String> log, {
      Object? result,
      bool instantly = false,
    }) => controller().hide(id: id, result: result, instantly: instantly).then((
      _,
    ) {
      log.add(name);
    });

    /// Less than the duration of the hiding.
    const partially = Duration(milliseconds: 50);

    for (final instantly in [false, true]) {
      testWidgets('hide twice, the second is instantly: $instantly', (
        widgetTester,
      ) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        // The test fails if the timer is still pending in the end.
        show<int>(
          createDialog('a', autoHideDuration: const Duration(minutes: 1)),
          'show',
          log,
        );
        await widgetTester.pumpAndSettle();

        hide('first', log);
        await widgetTester.pump();
        await widgetTester.pump(partially);
        hide('second', log, instantly: instantly);
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['show: null', 'first', 'second']));
        expect(find.text('a'), findsNothing);
      });
    }

    for (final results in [
      [5, 6],
      [5, null],
      [null, 5],
    ]) {
      testWidgets('hide with the results $results', (widgetTester) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'show', log);
        await widgetTester.pumpAndSettle();

        for (final result in results) {
          hide('hide', log, result: result);
          await widgetTester.pump();
          await widgetTester.pump(partially);
        }
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['show: 5', 'hide', 'hide']));
      });
    }

    testWidgets('auto hide', (widgetTester) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<void>(
        createDialog('a', autoHideDuration: const Duration(seconds: 3)),
        'a',
        log,
      );
      await widgetTester.pumpAndSettle();
      await widgetTester.pump(const Duration(milliseconds: 2500));
      expect(find.text('a'), findsOneWidget);
      expect(log, isEmpty);

      await widgetTester.pump(const Duration(milliseconds: 500));
      await widgetTester.pumpAndSettle();
      expect(find.text('a'), findsNothing);
      expect(log, ['a: null']);
    });

    testWidgets('replace right before the auto hide', (widgetTester) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<void>(
        createDialog('old', autoHideDuration: const Duration(seconds: 3)),
        'old',
        log,
      );
      await widgetTester.pump();
      // The entrance is completed here, so the timer starts.
      await widgetTester.pump(const Duration(seconds: 1));
      await widgetTester.pump(const Duration(milliseconds: 2900));

      show<void>(createDialog('new'), 'new', log);
      await widgetTester.pump();
      await widgetTester.pump(const Duration(milliseconds: 150));
      await widgetTester.pumpAndSettle();

      expect(log, ['old: null']);
      expect(find.text('old'), findsNothing);
      expect(find.text('new'), findsOneWidget);
    });

    for (final isSettled in [false, true]) {
      testWidgets('replace several times in a row, is settled: $isSettled', (
        widgetTester,
      ) async {
        final log = <String>[];
        final b = createDialog('b');
        await widgetTester.pumpWidget(app());

        show<int>(createDialog('a'), 'a', log);

        if (isSettled) {
          await widgetTester.pumpAndSettle();
        }

        show<int>(b, 'b', log);
        show<int>(createDialog('c'), 'c', log);
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['a: null', 'b: null']));
        expect(find.text('a'), findsNothing);
        expect(find.text('c'), findsOneWidget);
      });
    }

    testWidgets('replace with the same instance twice', (widgetTester) async {
      final log = <String>[];
      final b = createDialog('b');
      await widgetTester.pumpWidget(app());
      show<int>(createDialog('a'), 'a', log);
      await widgetTester.pumpAndSettle();

      show<int>(b, 'first', log);
      show<int>(b, 'last', log);
      await widgetTester.pumpAndSettle();
      expect(log, unorderedEquals(['a: null', 'first: null']));

      hide('hide', log, result: 5);
      await widgetTester.pumpAndSettle();
      expect(log.skip(2), unorderedEquals(['last: 5', 'hide']));
    });

    for (final isHiding in [false, true]) {
      testWidgets('hide the dialog that is waiting, '
          'the previous one was already hiding: $isHiding', (
        widgetTester,
      ) async {
        final log = <String>[];
        final b = createDialog('b');
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'a', log);
        await widgetTester.pumpAndSettle();

        if (isHiding) {
          hide('hide a', log);
        }

        await widgetTester.pump();
        await widgetTester.pump(partially);
        show<int>(b, 'b', log);
        await widgetTester.pump(partially);
        // The result is for the dialog that is displayed, not for the waiting one.
        hide('hide b', log, result: 5);
        hide('hide again', log, result: 6);
        await widgetTester.pumpAndSettle();

        expect(
          log,
          unorderedEquals([
            'a: 5',
            if (isHiding) 'hide a',
            'b: null',
            'hide b',
            'hide again',
          ]),
        );
        expect(b.state, EasyDialogLifecycleState.created);
        expect(find.byType(Text), findsNothing);

        // The id is free.
        show<int>(createDialog('c'), 'c', log);
        await widgetTester.pumpAndSettle();
        expect(find.text('c'), findsOneWidget);
      });
    }

    testWidgets('hideWhere takes the dialogs that are waiting into account', (
      widgetTester,
    ) async {
      final log = <String>[];
      final a = createDialog('a');
      final b = createDialog('b');
      final c = createDialog('c');
      await widgetTester.pumpWidget(app());
      show<int>(a, 'a', log);
      await widgetTester.pumpAndSettle();

      show<int>(b, 'b', log);
      await widgetTester.pump();
      await widgetTester.pump(partially);
      controller()
          .hideWhere<EasyDialog>(
            (dialog) =>
                dialog.context
                        .getDecorationOfExactType<
                          EasyDialogDismiss<EasyDialog>
                        >() ==
                    null &&
                identical(dialog, b),
            instantly: true,
          )
          .then((_) {
            log.add('hide b');
          });
      await widgetTester.pump();
      // It does not match, so its animation goes on.
      expect(find.text('a'), findsOneWidget);
      await widgetTester.pumpAndSettle();
      expect(log, unorderedEquals(['a: null', 'b: null', 'hide b']));
      expect(find.byType(Text), findsNothing);

      // Only the previous one matches, so the new one has to appear.
      log.clear();
      show<int>(c, 'c', log);
      await widgetTester.pumpAndSettle();
      show<int>(createDialog('d'), 'd', log);
      controller().hideWhere((dialog) => identical(dialog, c));
      await widgetTester.pumpAndSettle();
      expect(log, ['c: null']);
      expect(find.text('d'), findsOneWidget);
    });

    testWidgets('state is updated before the callbacks', (widgetTester) async {
      final states = <EasyDialogLifecycleState>[];
      late final EasyDialog dialog;
      void addState() => states.add(dialog.state);
      dialog = createDialog(
        'a',
        decoration: EasyDialogDecoration.builder(
          (_, dialog) => dialog.content,
          onInit: addState,
          onShow: addState,
          onShown: addState,
          onHide: addState,
          onHidden: addState,
          onDispose: addState,
        ),
      );
      await widgetTester.pumpWidget(app());

      easyOverlayState.controller.show(dialog);
      await widgetTester.pumpAndSettle();
      easyOverlayState.controller.hide(id: dialog.id);
      await widgetTester.pumpAndSettle();

      expect(states, [
        EasyDialogLifecycleState.initialized,
        EasyDialogLifecycleState.showing,
        EasyDialogLifecycleState.shown,
        EasyDialogLifecycleState.hiding,
        EasyDialogLifecycleState.hidden,
        EasyDialogLifecycleState.disposed,
      ]);
    });

    testWidgets('is shown in onHidden, but not in onDispose', (
      widgetTester,
    ) async {
      final log = <String>[];
      bool isShown() => easyOverlayState.controller.isShown(id: 'a');
      await widgetTester.pumpWidget(app());
      easyOverlayState.controller.show(
        createDialog(
          'a',
          dialogId: 'a',
          decoration: EasyDialogDecoration.builder(
            (_, dialog) => dialog.content,
            onHidden: () => log.add('onHidden: ${isShown()}'),
            onDispose: () => log.add('onDispose: ${isShown()}'),
          ),
        ),
      );
      await widgetTester.pumpAndSettle();

      easyOverlayState.controller.hide(id: 'a');
      await widgetTester.pumpAndSettle();

      expect(log, ['onHidden: true', 'onDispose: false']);
    });

    testWidgets('a dialog shown from onDispose replaces the waiting one', (
      widgetTester,
    ) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          decoration: EasyDialogDecoration.builder(
            (_, dialog) => dialog.content,
            onDispose: () => show<int>(createDialog('c'), 'c', log),
          ),
        ),
        'a',
        log,
      );
      await widgetTester.pumpAndSettle();
      show<int>(createDialog('b'), 'b', log);
      await widgetTester.pumpAndSettle();

      expect(log, unorderedEquals(['a: null', 'b: null']));
      expect(find.text('b'), findsNothing);
      expect(find.text('c'), findsOneWidget);
    });

    testWidgets('the last of two dialogs shown from onDispose is displayed', (
      widgetTester,
    ) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          decoration: EasyDialogDecoration.builder(
            (_, dialog) => dialog.content,
            onDispose: () {
              // It has something to reverse, so the next one waits for it.
              show<int>(
                createDialog(
                  'b',
                  animationConfiguration:
                      const EasyDialogAnimationConfiguration.bounded(
                        startValue: 0.5,
                      ),
                ),
                'b',
                log,
              );
              show<int>(createDialog('c'), 'c', log);
            },
          ),
        ),
        'a',
        log,
      );
      await widgetTester.pumpAndSettle();
      hide('hide', log);
      await widgetTester.pumpAndSettle();

      expect(log, unorderedEquals(['a: null', 'hide', 'b: null']));
      expect(find.text('b'), findsNothing);
      expect(find.text('c'), findsOneWidget);
    });

    testWidgets('dismiss of the previous dialog does not cancel the new one', (
      widgetTester,
    ) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          decoration: EasyDialogDismiss.tap(onDismissed: () => 5),
        ),
        'a',
        log,
      );
      await widgetTester.pumpAndSettle();

      show<int>(createDialog('b'), 'b', log);
      await widgetTester.pump();
      await widgetTester.pump(partially);
      await widgetTester.tap(find.text('a'));
      await widgetTester.pumpAndSettle();

      expect(log, ['a: 5']);
      expect(find.text('b'), findsOneWidget);
    });

    testWidgets('another dialog as an id', (widgetTester) async {
      final log = <String>[];
      final dialogId = createDialog('id', dialogId: 'unknown');
      await widgetTester.pumpWidget(app());

      show<int>(createDialog('a', dialogId: dialogId), 'a', log);
      await widgetTester.pumpAndSettle();
      show<int>(createDialog('b', dialogId: dialogId), 'b', log);
      await widgetTester.pumpAndSettle();

      expect(log, ['a: null']);
      expect(find.text('b'), findsOneWidget);
    });

    for (final callback in ['onShown', 'onHidden', 'onDispose']) {
      testWidgets('$callback throws', (widgetTester) async {
        final log = <String>[];
        void fail() => throw callback;
        await widgetTester.pumpWidget(app());
        show<int>(
          createDialog(
            'a',
            autoHideDuration: const Duration(seconds: 1),
            decoration: EasyDialogDecoration.builder(
              (_, dialog) => dialog.content,
              onShown: callback == 'onShown' ? fail : null,
              onHidden: callback == 'onHidden' ? fail : null,
              onDispose: callback == 'onDispose' ? fail : null,
            ),
          ),
          'show',
          log,
        );
        await widgetTester.pumpAndSettle();
        await widgetTester.pump(const Duration(seconds: 1));
        await widgetTester.pumpAndSettle();

        expect(widgetTester.takeException(), callback);
        expect(log, ['show: null']);
        expect(find.text('a'), findsNothing);
      });
    }

    testWidgets('auto hide of a hidden dialog when its controller is reused', (
      widgetTester,
    ) async {
      final log = <String>[];
      final animationController = createTestController()
        ..duration = const Duration(milliseconds: 300);
      final configuration = EasyDialogAnimationConfiguration.withController(
        animationController,
        willForward: true,
        willReverse: true,
      );
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          autoHideDuration: const Duration(seconds: 5),
          animationConfiguration: configuration,
        ),
        'a',
        log,
      );
      await widgetTester.pumpAndSettle();
      hide('hide', log);
      await widgetTester.pumpAndSettle();

      show<int>(
        createDialog('b', animationConfiguration: configuration),
        'b',
        log,
      );
      await widgetTester.pumpAndSettle();
      await widgetTester.pump(const Duration(seconds: 6));

      expect(log, unorderedEquals(['a: null', 'hide']));
      expect(find.text('b'), findsOneWidget);
      animationController.dispose();
    });

    testWidgets('the next dialog reuses the controller of the hidden one', (
      widgetTester,
    ) async {
      final log = <String>[];
      final animationController = createTestController()
        ..duration = const Duration(milliseconds: 300);
      final configuration = EasyDialogAnimationConfiguration.withController(
        animationController,
        willForward: true,
        willReverse: true,
      );
      final a = createDialog('a', animationConfiguration: configuration);
      await widgetTester.pumpWidget(app());
      show<int>(a, 'a', log);
      await widgetTester.pumpAndSettle();

      show<int>(
        createDialog('b', animationConfiguration: configuration),
        'b',
        log,
      );
      a.context.hideDialog(instantly: true);
      await widgetTester.pumpAndSettle();

      expect(log, ['a: null']);
      expect(find.text('b'), findsOneWidget);
      animationController.dispose();
    });

    group('the last dialog that uses the controller disposes it', () {
      late AnimationController animationController;

      setUp(
        () =>
            animationController = createTestController()
              ..duration = const Duration(milliseconds: 300),
      );

      EasyDialog createShared(
        String text, {
        required bool willDispose,
        VoidCallback? onDispose,
      }) => createDialog(
        text,
        decoration: EasyDialogDecoration.builder(
          (_, dialog) => dialog.content,
          onDispose: onDispose,
        ),
        animationConfiguration: EasyDialogAnimationConfiguration.withController(
          animationController,
          willForward: true,
          willReverse: true,
          willDispose: willDispose,
        ),
      );

      final isDisposed = predicate<AnimationController>(
        (controller) => controller.toString().contains('DISPOSED'),
        'is disposed',
      );

      testWidgets('it is displayed, the other one is cancelled', (
        widgetTester,
      ) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createShared('a', willDispose: false), 'a', log);
        await widgetTester.pumpAndSettle();

        show<int>(createShared('b', willDispose: true), 'b', log);
        await widgetTester.pump();
        await widgetTester.pump(partially);
        hide('hide', log);
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['a: null', 'b: null', 'hide']));
        expect(find.text('a'), findsNothing);
        expect(animationController, isNot(isDisposed));
        animationController.dispose();
      });

      testWidgets('it is the next request of the same dialog', (
        widgetTester,
      ) async {
        final log = <String>[];
        final dialog = createShared('b', willDispose: true);
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'a', log);
        await widgetTester.pumpAndSettle();

        show<int>(dialog, 'first', log);
        show<int>(dialog, 'second', log);
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['a: null', 'first: null']));
        expect(find.text('b'), findsOneWidget);

        hide('hide', log);
        await widgetTester.pumpAndSettle();
        expect(find.text('b'), findsNothing);
        expect(animationController, isDisposed);
      });

      testWidgets('it replaces the other one', (widgetTester) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createShared('a', willDispose: true), 'a', log);
        await widgetTester.pumpAndSettle();
        show<int>(createShared('b', willDispose: true), 'b', log);
        await widgetTester.pumpAndSettle();
        expect(log, ['a: null']);
        expect(find.text('b'), findsOneWidget);

        hide('hide', log);
        await widgetTester.pumpAndSettle();
        expect(find.text('b'), findsNothing);
        expect(animationController, isDisposed);
      });

      for (final isReplaced in [false, true]) {
        testWidgets('the other one is cancelled from its onDispose, '
            'is replaced: $isReplaced', (widgetTester) async {
          final log = <String>[];
          final waiting = createShared('b', willDispose: true);
          await widgetTester.pumpWidget(app());
          show<int>(
            createShared(
              'a',
              willDispose: true,
              onDispose: () => isReplaced
                  ? show<int>(createDialog('c'), 'c', log)
                  : waiting.context.hideDialog(),
            ),
            'a',
            log,
          );
          await widgetTester.pumpAndSettle();
          show<int>(waiting, 'b', log);
          await widgetTester.pumpAndSettle();

          expect(log, unorderedEquals(['a: null', 'b: null']));
          expect(find.text('b'), findsNothing);
          expect(find.text('c'), isReplaced ? findsOneWidget : findsNothing);
          expect(animationController, isDisposed);
        });
      }

      testWidgets('it is the only one and is cancelled', (widgetTester) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'a', log);
        await widgetTester.pumpAndSettle();
        show<int>(createShared('b', willDispose: true), 'b', log);
        show<int>(createDialog('c'), 'c', log);
        await widgetTester.pumpAndSettle();

        expect(find.text('c'), findsOneWidget);
        expect(animationController, isDisposed);
      });
    });

    for (final isAutoHidden in [false, true]) {
      testWidgets(
        'the application has stopped the hiding, auto hide: $isAutoHidden',
        (widgetTester) async {
          final log = <String>[];
          final animationController = createTestController()
            ..duration = const Duration(milliseconds: 300);
          await widgetTester.pumpWidget(app());
          show<int>(
            createDialog(
              'a',
              autoHideDuration: isAutoHidden
                  ? const Duration(seconds: 1)
                  : null,
              animationConfiguration:
                  EasyDialogAnimationConfiguration.withController(
                    animationController,
                    willForward: true,
                    willReverse: true,
                  ),
            ),
            'show',
            log,
          );
          await widgetTester.pumpAndSettle();
          animationController
            ..reverse()
            ..value = 0.6;

          if (!isAutoHidden) {
            hide('hide', log);
          }

          await widgetTester.pump(const Duration(seconds: 1));
          await widgetTester.pumpAndSettle();

          expect(log, contains('show: null'));
          expect(find.text('a'), findsNothing);
          animationController.dispose();
        },
      );
    }

    testWidgets('the application finishes the animation itself', (
      widgetTester,
    ) async {
      final log = <String>[];
      final animationController = createTestController()..value = 1;
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          animationConfiguration:
              EasyDialogAnimationConfiguration.withController(
                animationController,
              ),
        ),
        'show',
        log,
      );
      await widgetTester.pumpAndSettle();
      hide('hide', log, result: 5);
      await widgetTester.pumpAndSettle();
      expect(log, isEmpty);
      expect(find.text('a'), findsOneWidget);

      animationController.value = 0;
      await widgetTester.pumpAndSettle();
      expect(log, unorderedEquals(['show: 5', 'hide']));
      expect(find.text('a'), findsNothing);
      animationController.dispose();
    });

    for (final instantly in [false, true]) {
      for (final callback in ['init', 'call']) {
        testWidgets('hide from $callback, instantly: $instantly', (
          widgetTester,
        ) async {
          final log = <String>[];
          final callbacks = <String>[];
          await widgetTester.pumpWidget(app());
          show<int>(
            createDialog(
              'a',
              animationConfiguration:
                  const EasyDialogAnimationConfiguration.bounded(
                    startValue: 0.5,
                  ),
              decoration: _CallbackDecoration((name) {
                callbacks.add(name);

                if (name != callback) {
                  return;
                }

                hide('hide', log, result: 5, instantly: instantly);
              }),
            ),
            'show',
            log,
          );
          await widgetTester.pumpAndSettle();

          expect(log, unorderedEquals(['show: 5', 'hide']));
          expect(callbacks, [
            'init',
            if (callback == 'call') 'call',
            'onHidden',
            'dispose',
          ]);
          expect(find.text('a'), findsNothing);
          expect(controller().isShown(id: id), isFalse);
        });
      }
    }

    testWidgets('auto hide if a decoration finishes the animation itself', (
      widgetTester,
    ) async {
      final log = <String>[];
      final animationController = createTestController()
        ..duration = const Duration(milliseconds: 300);
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          autoHideDuration: const Duration(seconds: 1),
          animationConfiguration:
              EasyDialogAnimationConfiguration.withController(
                animationController,
                willReverse: true,
              ),
          decoration: _CallbackDecoration((callback) {
            if (callback != 'call') {
              return;
            }

            animationController.value = 1;
          }),
        ),
        'show',
        log,
      );
      await widgetTester.pumpAndSettle();
      expect(find.text('a'), findsOneWidget);

      await widgetTester.pump(const Duration(seconds: 1));
      await widgetTester.pumpAndSettle();
      expect(find.text('a'), findsNothing);
      expect(log, ['show: null']);
      animationController.dispose();
    });

    testWidgets('onInit hides the dialog and fails', (widgetTester) async {
      final log = <String>[];
      await widgetTester.pumpWidget(app());
      show<int>(
        createDialog(
          'a',
          decoration: EasyDialogDecoration.builder(
            (_, dialog) => dialog.content,
            onInit: () {
              hide('hide', log);

              throw 'failed';
            },
          ),
        ),
        'show',
        log,
      );
      await widgetTester.pumpAndSettle();

      expect(find.text('a'), findsNothing);
      expect(log, unorderedEquals(['show: failed', 'hide']));
    });

    testWidgets('hide with a result from onHidden', (widgetTester) async {
      final log = <String>[];
      late final EasyDialog dialog;
      dialog = createDialog(
        'a',
        decoration: EasyDialogDecoration.builder(
          (_, dialog) => dialog.content,
          onHidden: () => dialog.context.hideDialog(result: 5),
        ),
      );
      await widgetTester.pumpWidget(app());
      show<int>(dialog, 'show', log);
      await widgetTester.pumpAndSettle();
      hide('hide', log);
      await widgetTester.pumpAndSettle();

      expect(log, unorderedEquals(['show: 5', 'hide']));
    });

    test('the animation could not be created', () async {
      final controller = EasyDialogsController(_FailingOverlay());
      addTearDown(controller.dispose);

      await expectLater(controller.show(createDialog('a')), throwsA('failed'));
      expect(controller.isShown(id: id), isFalse);
    });

    testWidgets(
      'the last one is displayed if it is shown during a replacement',
      (widgetTester) async {
        final log = <String>[];
        final callbacks = <String>[];
        var isReplacing = false;
        await widgetTester.pumpWidget(
          MaterialApp(
            onNavigationNotification: (notification) {
              if (notification.canHandlePop || !isReplacing) {
                return true;
              }

              isReplacing = false;
              show<int>(createDialog('c'), 'c', log);

              return true;
            },
            builder: (_, __) => createHost(child: const SizedBox()),
          ),
        );
        show<int>(
          EasyDialog.fullScreen(id: id, content: const Text('a')),
          'a',
          log,
        );
        await widgetTester.pumpAndSettle();
        isReplacing = true;
        show<int>(
          createDialog('b', decoration: _CallbackDecoration(callbacks.add)),
          'b',
          log,
        );
        await widgetTester.pumpAndSettle();

        expect(isReplacing, isFalse);
        expect(callbacks.first, 'init');
        expect(callbacks.last, 'dispose');
        expect(log, unorderedEquals(['a: null', 'b: null']));
        expect(find.text('b'), findsNothing);
        expect(find.text('c'), findsOneWidget);

        hide('hide', log);
        await widgetTester.pumpAndSettle();
        expect(find.text('c'), findsNothing);
      },
    );

    group('a dialog that waits for the id', () {
      final callbacks = <String>[];

      setUp(callbacks.clear);

      Future<(EasyDialog, List<String>)> pumpWaiting(
        WidgetTester widgetTester,
      ) async {
        final log = <String>[];
        final waiting = createDialog(
          'b',
          decoration: _CallbackDecoration(callbacks.add),
        );
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'a', log);
        await widgetTester.pumpAndSettle();
        show<int>(waiting, 'b', log);
        await widgetTester.pump(partially);

        return (waiting, log);
      }

      testWidgets('has an animation that is not started yet', (
        widgetTester,
      ) async {
        final (waiting, log) = await pumpWaiting(widgetTester);
        expect(waiting.context.animation.isDismissed, isTrue);

        controller().hideWhere<EasyDialog>(
          (e) => e.context.animation.isDismissed,
        );
        await widgetTester.pumpAndSettle();
        expect(log, unorderedEquals(['a: null', 'b: null']));
        expect(find.text('b'), findsNothing);
      });

      for (final isHostRemoved in [false, true]) {
        testWidgets(
          'is not created if all are removed, the host too: $isHostRemoved',
          (widgetTester) async {
            final (_, log) = await pumpWaiting(widgetTester);

            if (!isHostRemoved) {
              controller().hideWhere<EasyDialog>((_) => true, instantly: true);
            }

            await widgetTester.pumpWidget(
              isHostRemoved ? const SizedBox() : app(),
            );
            await widgetTester.pumpAndSettle();

            expect(callbacks, isEmpty);
            expect(log, unorderedEquals(['a: null', 'b: null']));
          },
        );
      }

      testWidgets('is hidden with its own context', (widgetTester) async {
        final (waiting, log) = await pumpWaiting(widgetTester);
        waiting.context.hideDialog(result: 5);
        await widgetTester.pumpAndSettle();

        expect(log, unorderedEquals(['a: null', 'b: 5']));
        expect(find.text('a'), findsNothing);
        expect(find.text('b'), findsNothing);
        expect(controller().isShown(id: id), isFalse);
      });
    });

    group('async result', () {
      testWidgets('its type is wider than the type of show', (
        widgetTester,
      ) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(
          createDialog(
            'a',
            decoration: EasyDialogDismiss.tap(
              onDismissed: () async => 5 as Object?,
            ),
          ),
          'show',
          log,
        );
        await widgetTester.pumpAndSettle();

        await widgetTester.tap(find.text('a'));
        await widgetTester.pumpAndSettle();

        expect(find.text('a'), findsNothing);
        expect(log, ['show: 5']);
      });

      testWidgets('only show waits for it, hide and the next dialog do not', (
        widgetTester,
      ) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'a', log);
        await widgetTester.pumpAndSettle();

        hide(
          'hide a',
          log,
          result: Future.delayed(const Duration(seconds: 5), () => 5),
        );
        show<int>(createDialog('b'), 'b', log);
        await widgetTester.pumpAndSettle();
        expect(log, ['hide a']);
        expect(find.text('b'), findsOneWidget);

        await widgetTester.pump(const Duration(seconds: 5));
        expect(log, ['hide a', 'a: 5']);
      });

      testWidgets('onDismissed waits for hide of its own dialog', (
        widgetTester,
      ) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(
          createDialog(
            'a',
            decoration: EasyDialogDismiss.tap(
              onDismissed: () async {
                await controller().hide(id: id);

                return 5;
              },
            ),
          ),
          'show',
          log,
        );
        await widgetTester.pumpAndSettle();

        await widgetTester.tap(find.text('a'));
        await widgetTester.pumpAndSettle();

        expect(find.text('a'), findsNothing);
        expect(log, ['show: 5']);
      });

      final emptyAnswers = <String, OnEasyDismissed>{
        'null': () => null,
        'async null': () async => null,
        'late null': () => Future.delayed(const Duration(seconds: 5)),
      };

      for (final MapEntry(key: name, value: onDismissed)
          in emptyAnswers.entries) {
        testWidgets('onDismissed returns $name, the result of hide is taken', (
          widgetTester,
        ) async {
          final log = <String>[];
          await widgetTester.pumpWidget(app());
          show<int>(
            createDialog(
              'a',
              decoration: EasyDialogDismiss.tap(onDismissed: onDismissed),
            ),
            'show',
            log,
          );
          await widgetTester.pumpAndSettle();

          await widgetTester.tap(find.text('a'));
          await widgetTester.pump();
          await widgetTester.pump(partially);
          hide('hide', log, result: 42);
          await widgetTester.pumpAndSettle();
          await widgetTester.pump(const Duration(seconds: 5));

          expect(log, unorderedEquals(['show: 42', 'hide']));
        });
      }

      for (final delay in [Duration.zero, const Duration(seconds: 5)]) {
        testWidgets('it fails after $delay', (widgetTester) async {
          final log = <String>[];
          Future<int> fail() => Future.delayed(delay, () => throw 'failed');
          await widgetTester.pumpWidget(app());
          show<int>(createDialog('a'), 'show', log);
          await widgetTester.pumpAndSettle();

          // It is the error of show, not of hide.
          hide('hide', log, result: fail());
          await widgetTester.pumpAndSettle();
          await widgetTester.pump(delay);
          expect(log, unorderedEquals(['show: failed', 'hide']));

          log.clear();
          show<int>(
            createDialog(
              'b',
              decoration: EasyDialogDismiss.tap(onDismissed: fail),
            ),
            'show',
            log,
          );
          await widgetTester.pumpAndSettle();
          await widgetTester.tap(find.text('b'));
          await widgetTester.pumpAndSettle();
          await widgetTester.pump(delay);
          expect(log, ['show: failed']);
        });
      }

      for (final delay in [Duration.zero, const Duration(seconds: 5)]) {
        for (final isListened in [false, true]) {
          testWidgets('its error after $delay is reported once, '
              'show is listened to: $isListened', (widgetTester) async {
            final log = <String>[];
            await runZonedGuarded(() async {
              await widgetTester.pumpWidget(app());
              isListened
                  ? show<int>(createDialog('a'), 'show', log)
                  : controller().show<int>(createDialog('a'));
              await widgetTester.pumpAndSettle();

              controller().hide(
                id: id,
                result: Future<int>.delayed(delay, () => throw 'failed'),
              );
              controller().hideWhere((_) => true);
              await widgetTester.pumpAndSettle();
              await widgetTester.pump(delay);
            }, (error, _) => log.add('unhandled: $error'));

            expect(log, [isListened ? 'show: failed' : 'unhandled: failed']);
          });
        }
      }

      testWidgets('result of a wrong type', (widgetTester) async {
        final log = <String>[];
        await widgetTester.pumpWidget(app());
        show<int>(createDialog('a'), 'show', log);
        await widgetTester.pumpAndSettle();

        controller().hide(id: id, result: 'text');
        await widgetTester.pumpAndSettle();

        expect(find.text('a'), findsNothing);
        expect(log, ['show: TypeError']);
      });
    });
  });
}

/// It asks its content for the intrinsic width.
final class _AlertDecoration extends EasyDialogDecoration<EasyDialog> {
  const _AlertDecoration();

  @override
  Widget call(EasyDialog dialog) => AlertDialog(content: dialog.content);
}

final class _TestDecoration extends EasyDialogDecoration<PositionedDialog> {
  @override
  Widget call(PositionedDialog dialog) {
    return SizedBox(child: dialog.content);
  }
}
