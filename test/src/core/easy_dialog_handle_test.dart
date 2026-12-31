import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

const _id = 'id';
const _error = 'failed';

EasyDialog _dialog(
  String text, {
  EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
}) =>
    Text(text).positioned(
      id: _id,
      autoHideDuration: null,
      decoration: decoration,
    );

EasyDialog _failingDialog({required VoidCallback onInit}) => _dialog(
      'failing',
      decoration: EasyDialogDecoration.builder(
        (_, dialog) => dialog.content,
        onInit: onInit,
      ),
    );

bool _isVisible(String text) => find.text(text).evaluate().isNotEmpty;

Future<void> _pumpApp(WidgetTester widgetTester) => widgetTester.pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: const SizedBox(),
      ),
    );

/// The simplest replacement of the controller in the tests of an application.
class _FakeController extends Fake implements EasyDialogsController {
  @override
  EasyDialogHandle<T> show<T extends Object?>(EasyDialog dialog) =>
      EasyDialogHandle<T>.value(5 as T);
}

void main() {
  group('every show returns a handle', () {
    final shows = <String, EasyDialogHandle<int> Function(EasyDialog dialog)>{
      'controller': (dialog) => FlutterEasyDialogs.controller.show<int>(dialog),
      'static': (dialog) => FlutterEasyDialogs.show<int>(dialog),
      'dialog': (dialog) => dialog.show<int>(),
    };

    for (final MapEntry(key: name, value: show) in shows.entries) {
      testWidgets(name, (widgetTester) async {
        await _pumpApp(widgetTester);
        final handle = show(_dialog('dialog'));
        await widgetTester.pumpAndSettle();
        expect(handle.isShown, isTrue);
        expect(_isVisible('dialog'), isTrue);

        handle.hide(result: 5).ignore();
        await widgetTester.pumpAndSettle();

        expect(handle.isShown, isFalse);
        expect(_isVisible('dialog'), isFalse);
        expect(await handle, 5);
      });
    }
  });

  group('it is a future', () {
    late EasyDialogHandle<int> handle;

    Future<void> showAndHide(WidgetTester widgetTester, {int? result}) async {
      await _pumpApp(widgetTester);
      handle = FlutterEasyDialogs.show<int>(_dialog('dialog'));
      await widgetTester.pumpAndSettle();
      FlutterEasyDialogs.hide(id: _id, result: result).ignore();
      await widgetTester.pumpAndSettle();
    }

    testWidgets('that is awaited, returned and stored as before',
        (widgetTester) async {
      await showAndHide(widgetTester, result: 5);
      final Future<int?> stored = handle;
      Future<int?> returned() async => handle;
      final Future<int?> Function(EasyDialog) tearOff = FlutterEasyDialogs.show;

      expect(await stored, 5);
      expect(await returned(), 5);
      expect(await Future.wait([handle, returned()]), [5, 5]);
      expect(tearOff, isNotNull);
    });

    testWidgets('that has all the methods', (widgetTester) async {
      await showAndHide(widgetTester, result: 5);
      var isCompleted = false;

      expect(await handle.then((value) => value! + 1), 6);
      expect(await handle.whenComplete(() => isCompleted = true), 5);
      expect(isCompleted, isTrue);
      expect(await handle.catchError((_) => 0), 5);
      expect(await handle.asStream().toList(), [5]);
      expect(await handle.timeout(const Duration(seconds: 1)), 5);
    });

    testWidgets('that waits for the hiding', (widgetTester) async {
      await _pumpApp(widgetTester);
      handle = FlutterEasyDialogs.show<int>(_dialog('dialog'));
      var isCompleted = false;
      handle.whenComplete(() => isCompleted = true).ignore();
      final limited = handle.timeout(
        const Duration(seconds: 5),
        onTimeout: () => -1,
      );
      await widgetTester.pump(const Duration(seconds: 5));

      expect(isCompleted, isFalse);
      expect(await limited, -1);
    });

    testWidgets('that is null without a result', (widgetTester) async {
      await showAndHide(widgetTester);

      expect(await handle, isNull);
    });
  });

  group('hide', () {
    testWidgets('of a replaced dialog keeps the new one', (widgetTester) async {
      await _pumpApp(widgetTester);
      final first = _dialog('first').show<int>();
      await widgetTester.pumpAndSettle();
      final second = _dialog('second').show<int>();
      await widgetTester.pumpAndSettle();
      expect([first.isShown, second.isShown], [false, true]);

      await first.hide(result: 1);
      await widgetTester.pumpAndSettle();

      expect(await first, isNull);
      expect(second.isShown, isTrue);
      expect(_isVisible('second'), isTrue);
    });

    testWidgets('of a dialog that waits for its id', (widgetTester) async {
      await _pumpApp(widgetTester);
      _dialog('first').show<int>().ignore();
      await widgetTester.pumpAndSettle();
      final second = _dialog('second').show<int>();
      expect(second.isShown, isTrue);
      expect(_isVisible('second'), isFalse);

      second.hide(result: 2).ignore();
      expect(second.isShown, isFalse);
      await widgetTester.pumpAndSettle();

      expect(await second, 2);
      expect(_isVisible('second'), isFalse);
    });

    testWidgets('is shown until the end of the animation',
        (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _dialog('dialog').show<int>();
      await widgetTester.pumpAndSettle();

      handle.hide().ignore();
      await widgetTester.pump(const Duration(milliseconds: 10));
      expect(handle.isShown, isTrue);

      await widgetTester.pumpAndSettle();
      expect(handle.isShown, isFalse);
    });

    testWidgets('instantly', (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _dialog('dialog').show<int>();
      await widgetTester.pumpAndSettle();

      await handle.hide(instantly: true);
      await widgetTester.pump();

      expect(handle.isShown, isFalse);
      expect(_isVisible('dialog'), isFalse);
    });

    testWidgets('with an async result', (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _dialog('dialog').show<int>();
      await widgetTester.pumpAndSettle();
      final answer = Completer<int>();
      var isHidden = false;

      handle.hide(result: answer.future).then((_) => isHidden = true).ignore();
      await widgetTester.pumpAndSettle();
      expect(isHidden, isTrue);

      answer.complete(5);
      expect(await handle, 5);
    });

    testWidgets('twice returns the first result', (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _dialog('dialog').show<int>();
      await widgetTester.pumpAndSettle();

      handle.hide(result: 1).ignore();
      handle.hide(result: 2).ignore();
      await widgetTester.pumpAndSettle();
      await handle.hide(result: 3);

      expect(await handle, 1);
    });
  });

  group('a failed show', () {
    testWidgets('gives the error to the future', (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _failingDialog(onInit: () => throw _error).show<int>();
      expect(handle.isShown, isFalse);

      await expectLater(handle, throwsA(_error));
      await expectLater(handle.hide(result: 5), completes);
    });

    testWidgets('of the same dialog keeps the shown one', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog');
      final first = dialog.show<int>();
      await widgetTester.pumpAndSettle();

      final second = dialog.show<int>();
      await expectLater(second, throwsAssertionError);
      await second.hide(result: 5);
      await widgetTester.pumpAndSettle();

      expect([first.isShown, second.isShown], [true, false]);
      expect(_isVisible('dialog'), isTrue);
    });

    testWidgets('is reported if nobody awaits it', (widgetTester) async {
      await _pumpApp(widgetTester);
      final errors = <Object>[];

      runZonedGuarded(
        () {
          _failingDialog(onInit: () => throw _error).show<int>();
        },
        (error, _) => errors.add(error),
      );
      await widgetTester.pumpAndSettle();

      expect(errors, [_error]);
    });

    test('of an unused controller does not throw itself', () async {
      final controller = EasyDialogsController();
      addTearDown(controller.dispose);

      final handle = controller.show<int>(_dialog('dialog'));

      expect(handle.isShown, isFalse);
      await expectLater(handle, throwsFlutterError);
    });
  });

  group('EasyDialog.hide', () {
    testWidgets('of a replaced dialog keeps the new one', (widgetTester) async {
      await _pumpApp(widgetTester);
      final first = _dialog('first')..show();
      await widgetTester.pumpAndSettle();
      final second = _dialog('second')..show();
      await widgetTester.pumpAndSettle();
      expect([first.isShown, second.isShown], [false, true]);

      await first.hide();
      await widgetTester.pumpAndSettle();

      expect(second.isShown, isTrue);
      expect(_isVisible('second'), isTrue);
    });

    testWidgets('of a dialog that waits for its id', (widgetTester) async {
      await _pumpApp(widgetTester);
      _dialog('first').show();
      await widgetTester.pumpAndSettle();
      final second = _dialog('second');
      final handle = second.show<int>();
      expect(second.isShown, isTrue);

      second.hide(result: 2);
      await widgetTester.pumpAndSettle();

      expect(second.isShown, isFalse);
      expect(await handle, 2);
      expect(_isVisible('second'), isFalse);
    });

    testWidgets('twice does nothing', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog');
      final handle = dialog.show<int>();
      await widgetTester.pumpAndSettle();
      dialog.hide(result: 1);
      await widgetTester.pumpAndSettle();

      await dialog.hide(result: 2);

      expect(dialog.isShown, isFalse);
      expect(await handle, 1);
    });

    testWidgets('of a dialog that was not shown looks for the id',
        (widgetTester) async {
      await _pumpApp(widgetTester);
      final handle = _dialog('dialog').show<int>();
      await widgetTester.pumpAndSettle();
      final sameId = _dialog('another');
      expect(sameId.isShown, isTrue);

      sameId.hide(result: 5);
      await widgetTester.pumpAndSettle();

      expect(sameId.isShown, isFalse);
      expect(handle.isShown, isFalse);
      expect(await handle, 5);
    });
  });

  group('a hidden dialog is shown again', () {
    testWidgets('with its own result every time', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog');
      final handles = <EasyDialogHandle<int>>[];

      for (final result in [1, 2, 3]) {
        final handle = dialog.show<int>();
        handles.add(handle);
        await widgetTester.pumpAndSettle();
        expect(_isVisible('dialog'), isTrue);
        expect(dialog.isShown, isTrue);

        dialog.hide(result: result);
        await widgetTester.pumpAndSettle();
        expect(_isVisible('dialog'), isFalse);
        expect(dialog.isShown, isFalse);
      }

      expect(await Future.wait(handles), [1, 2, 3]);
    });

    testWidgets('right after its result', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog');
      final results = <int?>[];

      Future<void> showTwice() async {
        results.add(await dialog.show<int>());
        results.add(await dialog.show<int>());
      }

      showTwice();

      for (final result in [1, 2]) {
        await widgetTester.pumpAndSettle();
        dialog.hide(result: result);
        await widgetTester.pumpAndSettle();
      }

      expect(results, [1, 2]);
    });

    testWidgets('and the previous handle does not hide it',
        (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog');
      final previous = dialog.show<int>();
      await widgetTester.pumpAndSettle();
      dialog.hide();
      await widgetTester.pumpAndSettle();
      final last = dialog.show<int>();
      await widgetTester.pumpAndSettle();

      await previous.hide();
      await widgetTester.pumpAndSettle();

      expect([previous.isShown, last.isShown], [false, true]);
      expect(_isVisible('dialog'), isTrue);
    });

    testWidgets('and hides automatically', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = const Text('dialog').positioned(
        autoHideDuration: const Duration(seconds: 1),
      );

      for (var i = 0; i < 2; i++) {
        dialog.show();
        await widgetTester.pump();
        await widgetTester.pump(const Duration(milliseconds: 600));
        expect(_isVisible('dialog'), isTrue);

        await widgetTester.pumpAndSettle(const Duration(seconds: 1));
        expect(_isVisible('dialog'), isFalse);
      }
    });

    testWidgets('with the whole lifecycle of the decoration',
        (widgetTester) async {
      await _pumpApp(widgetTester);
      final log = <String>[];
      final dialog = _dialog(
        'dialog',
        decoration: EasyDialogDecoration.builder(
          (_, dialog) => dialog.content,
          onInit: () => log.add('init'),
          onShow: () => log.add('show'),
          onShown: () => log.add('shown'),
          onHide: () => log.add('hide'),
          onHidden: () => log.add('hidden'),
          onDispose: () => log.add('dispose'),
        ),
      );
      const lifecycle = ['init', 'show', 'shown', 'hide', 'hidden', 'dispose'];

      for (var i = 0; i < 2; i++) {
        dialog.show();
        await widgetTester.pumpAndSettle();
        dialog.hide();
        await widgetTester.pumpAndSettle();
      }

      expect(log, [...lifecycle, ...lifecycle]);
    });

    testWidgets('after a failed show', (widgetTester) async {
      await _pumpApp(widgetTester);
      var isFailing = true;
      final dialog = _failingDialog(
        onInit: () {
          if (isFailing) {
            throw _error;
          }
        },
      );
      await expectLater(dialog.show<int>(), throwsA(_error));

      isFailing = false;
      final handle = dialog.show<int>();
      await widgetTester.pumpAndSettle();

      expect(handle.isShown, isTrue);
      expect(_isVisible('failing'), isTrue);
    });

    testWidgets('with an own animation controller', (widgetTester) async {
      await _pumpApp(widgetTester);
      final controller = AnimationController(
        vsync: widgetTester,
        duration: const Duration(milliseconds: 100),
      );
      addTearDown(controller.dispose);
      final dialog = const Text('dialog').positioned(
        autoHideDuration: null,
        animationConfiguration: EasyDialogAnimationConfiguration.withController(
          controller,
          willForward: true,
          willReverse: true,
        ),
      );

      for (var i = 0; i < 2; i++) {
        dialog.show();
        await widgetTester.pumpAndSettle();
        expect(_isVisible('dialog'), isTrue);
        expect(controller.isCompleted, isTrue);

        dialog.hide();
        await widgetTester.pumpAndSettle();
        expect(_isVisible('dialog'), isFalse);
        expect(controller.isDismissed, isTrue);
      }
    });

    final answers = <String, EasyDialog Function(EasyWillDismiss answer)>{
      'the back button': (answer) =>
          const Text('dialog').fullScreen(androidWillPop: answer),
      'a tap': (answer) => _dialog(
            'dialog',
            decoration: EasyDialogDismiss.tap(willDismiss: answer),
          ),
    };

    for (final MapEntry(key: name, value: createDialog) in answers.entries) {
      testWidgets('and a late answer to $name does not hide it',
          (widgetTester) async {
        await _pumpApp(widgetTester);
        final answer = Completer<bool>();
        var questions = 0;
        final dialog = createDialog(() {
          questions++;

          return answer.future;
        })
          ..show();
        await widgetTester.pumpAndSettle();
        name == 'a tap'
            ? await widgetTester.tap(find.text('dialog'))
            : await pressBack(widgetTester);
        expect(questions, 1);
        dialog.hide();
        await widgetTester.pumpAndSettle();
        dialog.show();
        await widgetTester.pumpAndSettle();

        answer.complete(true);
        await widgetTester.pumpAndSettle();

        expect(dialog.isShown, isTrue);
        expect(_isVisible('dialog'), isTrue);
      });
    }

    testWidgets('but not from its own onDispose', (widgetTester) async {
      await _pumpApp(widgetTester);
      final log = <String>[];
      final errors = <Object>[];
      late final EasyDialog dialog;
      dialog = _dialog('dialog').decorate(
        EasyDialogDecoration.builder(
          (_, dialog) => dialog.content,
          onInit: () => log.add('init'),
          onDispose: () {
            log.add('dispose');
            dialog.show().then((_) {}, onError: errors.add);
          },
        ),
      )..show();
      await widgetTester.pumpAndSettle();
      dialog.hide();
      await widgetTester.pumpAndSettle();

      expect(errors, [isAssertionError]);
      expect(log, ['init', 'dispose']);
    });
  });

  group('a decorated dialog is another one', () {
    testWidgets('when it is made of a hidden one', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog')..show();
      await widgetTester.pumpAndSettle();
      dialog.hide();
      await widgetTester.pumpAndSettle();

      final decorated = dialog.fade();
      expect(decorated.state, EasyDialogLifecycleState.created);

      // It was never shown, so it is about the id.
      _dialog('another').show();
      await widgetTester.pumpAndSettle();
      expect([dialog.isShown, decorated.isShown], [false, true]);

      decorated.show();
      await widgetTester.pumpAndSettle();

      expect([dialog.isShown, decorated.isShown], [false, true]);
      expect(_isVisible('dialog'), isTrue);
    });

    testWidgets('when it is made of a shown one', (widgetTester) async {
      await _pumpApp(widgetTester);
      final dialog = _dialog('dialog')..show();
      await widgetTester.pumpAndSettle();

      final decorated = dialog.fade()..show();
      await widgetTester.pumpAndSettle();

      expect([dialog.isShown, decorated.isShown], [false, true]);
      expect(find.text('dialog'), findsOneWidget);
    });
  });

  test('a disposed controller returns a hidden handle', () async {
    final controller = EasyDialogsController()..dispose();
    final handle = controller.show<int>(_dialog('dialog'));

    expect(handle.isShown, isFalse);
    expect(await handle, isNull);
  });

  test('value is for a fake controller', () async {
    final handle = _FakeController().show<int>(_dialog('dialog'));

    expect(handle.isShown, isFalse);
    await handle.hide(result: 1);
    expect(await handle, 5);
    expect(await EasyDialogHandle<int>.value(), isNull);
    expect(await EasyDialogHandle<int>.value(Future.value(5)), 5);
    await expectLater(
      EasyDialogHandle<int>.value(Future.error(_error)),
      throwsA(_error),
    );
  });
}
