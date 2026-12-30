import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

/// Plays random scenarios and checks the rules that hold for all of them.
///
/// To repeat a failed one, set [_firstSeed] to its seed and [_count] to 1.
const _firstSeed = 0;
const _count = 500;

void main() {
  testWidgets('rules of the presentation', (widgetTester) async {
    final onError = FlutterError.onError;
    addTearDown(() => FlutterError.onError = onError);

    for (var seed = _firstSeed; seed < _firstSeed + _count; seed++) {
      final scenario = _Scenario(widgetTester, seed);
      FlutterError.onError = (details) {
        if (details.exception == _callbackError) {
          return;
        }

        scenario.log.add('unexpected error: ${details.exception}');
        scenario.broken.add('there are no unexpected errors');
      };
      await scenario.play();

      if (scenario.broken.isEmpty) {
        continue;
      }

      FlutterError.onError = onError;
      fail(
        'Seed $seed breaks the rules:\n  ${scenario.broken.join('\n  ')}\n'
        'Steps:\n  ${scenario.log.join('\n  ')}',
      );
    }
    FlutterError.onError = onError;
  });
}

const _callbackError = 'error of a callback';
const _resultError = 'error of a result';

class _Scenario {
  final WidgetTester tester;
  final Random random;
  final log = <String>[];
  final broken = <String>{};

  final shows = <_Show>[];

  /// The dialogs that have to be on the screen in the end.
  final expected = <Object, _Show?>{};
  int pendingHides = 0;
  final application = _Application();

  /// Whether the gesture was started above a dialog, `null` if there is none.
  bool? isGestureTaken;

  /// The controllers that several dialogs with the same id use in turn.
  final reused = <Object, _ReusedController>{};

  late EasyDialogsController controller;

  _Scenario(this.tester, int seed) : random = Random(seed);

  bool chance(int percents) => random.nextInt(100) < percents;
  T pick<T>(List<T> values) => values[random.nextInt(values.length)];

  void check(String rule, bool isKept) {
    if (isKept) {
      return;
    }

    broken.add(rule);
  }

  int displayed(Object id) => find.textContaining('$id#').evaluate().length;

  Future<void> play() async {
    await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: app()));
    controller = easyOverlayState.controller;

    WidgetsBinding.instance.addObserver(application);

    for (var i = 4 + random.nextInt(9); i > 0; i--) {
      final id = pick(['a', 'b']);
      switch (random.nextInt(14)) {
        case < 4:
          show(id);
        case < 6:
          hide(id);
        case 6:
          hideAll();
        case 7:
          dismiss();
        case 8:
          await press();
        case 9:
          await startOrEndGesture();
        case 10:
          stop(id);
        default:
          await pump(pick([0, 50, 150, 320, 700]));
      }
      check('one dialog per id', displayed('a') < 2 && displayed('b') < 2);
    }

    await settle();
    expected.forEach(checkDisplayed);

    // A callback could answer to the hiding with a new dialog.
    for (var i = 0; i < 2; i++) {
      hideAll();
      await settle();
    }

    await endGesture();

    if (chance(30)) {
      await tester.pumpWidget(const SizedBox());
    }

    check('everything is removed', displayed('a') + displayed('b') == 0);
    check('every show completes once', shows.every((e) => e.completions == 1));
    check('every hide completes', pendingHides == 0);
    check(
      'every created dialog is disposed once',
      shows.every((e) => e.count('init') == e.count('dispose')),
    );
    await press();
    WidgetsBinding.instance.removeObserver(application);
  }

  void checkDisplayed(Object id, _Show? show) {
    if (show == null) {
      check('a hidden dialog is removed', displayed(id) == 0);

      return;
    }

    if (show.isHiddenItself) {
      return;
    }

    check(
      'the last requested dialog is displayed',
      find.text(show.name).evaluate().length == 1,
    );
  }

  Future<void> pump(int milliseconds) async {
    log.add('pump $milliseconds');
    await tester.pump();
    await tester.pump(Duration(milliseconds: milliseconds));
  }

  Future<void> settle() async {
    log.add('settle');
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void show(String id, {bool canAct = true}) {
    final show = _Show('$id#${shows.length}');
    final callback = canAct && chance(20) ? pick(_callbacks) : null;
    final action = pick(['hide', 'show', 'throw']);
    // It is not known in advance how such a dialog ends.
    show.isHiddenItself =
        ['init', 'call'].contains(callback) && action == 'throw';
    shows.add(show);
    expected[id] = show;

    final decoration = _LifecycleDecoration((name) {
      show.callbacks.add(name);

      if (name != callback || show.count(name) > 1) {
        return;
      }

      log.add('$name of ${show.name}: $action');
      switch (action) {
        case 'hide':
          hide(id);
        case 'show':
          this.show(id, canAct: false);
        default:
          throw _callbackError;
      }
    });
    final content = Text(show.name);
    final configuration = createConfiguration(id);
    final autoHideDuration =
        chance(20) ? const Duration(milliseconds: 200) : null;
    show.isHiddenItself |= autoHideDuration != null;

    show.dialog = chance(50)
        ? EasyDialog.fullScreen(
            id: id,
            content: content,
            decoration: decoration,
            animationConfiguration: configuration,
            autoHideDuration: autoHideDuration,
            androidWillPop: () {
              log.add('back to ${show.name}');

              if (expected[id] == show) {
                expected[id] = null;
              }

              return true;
            },
          )
        : EasyDialog.positioned(
            id: id,
            content: content,
            decoration: decoration,
            animationConfiguration: configuration,
            autoHideDuration: autoHideDuration,
          );
    log.add(
      'show ${show.name}, ${show.dialog.runtimeType}, callback: $callback, '
      'autoHide: ${autoHideDuration != null}',
    );
    void complete() {
      show.completions++;
      check(
        'show completes after the removal',
        show.count('init') == show.count('dispose'),
      );
    }

    controller.show<int>(show.dialog).then<void>(
      (_) => complete(),
      onError: (Object error) {
        complete();
        check(
          'show fails only with its own errors',
          error == _callbackError ||
              error == _resultError ||
              error is TypeError,
        );
      },
    );
  }

  EasyDialogAnimationConfiguration createConfiguration(Object id) {
    if (chance(30)) {
      return EasyDialogAnimationConfiguration.withController(
        createReused(id),
        willForward: true,
        willReverse: true,
        willDispose: chance(50),
      );
    }

    final duration = Duration(milliseconds: pick([0, 300, 300]));
    final reverseDuration = Duration(milliseconds: pick([0, 300, 300]));
    final lowerBound = pick([-1.0, 0.0, 0.0]);

    if (chance(75)) {
      return EasyDialogAnimationConfiguration.bounded(
        duration: duration,
        reverseDuration: reverseDuration,
        lowerBound: lowerBound,
        startValue: chance(20) ? 0.5 : null,
      );
    }

    final willDispose = chance(50);
    final external = createExternal(willDispose: willDispose);

    return EasyDialogAnimationConfiguration.withController(
      external,
      willForward: chance(80),
      willReverse: true,
      willDispose: willDispose,
    );
  }

  /// The application needs a new one only if the previous one is disposed.
  AnimationController createReused(Object id) {
    final current = reused[id];

    if (current != null && !current.isDisposed) {
      return current;
    }

    final created = _ReusedController(
      duration: Duration(milliseconds: pick([0, 300, 300])),
    );
    addTearDown(() => created.isDisposed ? null : created.dispose());

    return reused[id] = created;
  }

  AnimationController createExternal({bool willDispose = false}) {
    final external = AnimationController(
      vsync: const TestVSync(),
      duration: Duration(milliseconds: pick([0, 300, 300])),
      reverseDuration: Duration(milliseconds: pick([0, 300, 300])),
      lowerBound: pick([-1.0, 0.0, 0.0]),
    );

    if (!willDispose) {
      addTearDown(external.dispose);
    }

    return external;
  }

  Object? createResult() => switch (random.nextInt(8)) {
        0 => 5,
        1 => 'not int',
        2 => Future<int>.value(5),
        3 => Future<Object?>.delayed(const Duration(seconds: 1), () => 5),
        4 => Future<int>.delayed(
            Duration(milliseconds: pick([0, 1000])),
            () => throw _resultError,
          )..ignore(),
        _ => null,
      };

  void hide(Object id) {
    if (!controller.isShown(id: id)) {
      return;
    }

    final instantly = chance(30);
    final result = createResult();
    log.add('hide $id, instantly: $instantly, result: $result');
    expected[id] = null;
    track(controller.hide(id: id, instantly: instantly, result: result));
  }

  void hideAll() {
    log.add('hide all');
    expected.updateAll((_, __) => null);
    track(controller.hideWhere((_) => true, instantly: chance(30)));
  }

  /// The application drives its controller itself, e.g. with a drag.
  ///
  /// It is not known in advance whether such a dialog stays.
  void stop(Object id) {
    log.add('stop $id');
    expected.remove(id);
    final controller = reused[id];

    if (controller == null || controller.isDisposed) {
      return;
    }

    controller.reverse();

    // The dialog could be already removed together with the controller.
    if (controller.isDisposed) {
      return;
    }

    controller.stop();
  }

  /// The same as a gesture does. It could be late, so any of the created ones.
  void dismiss() {
    final created = shows.where((e) => e.callbacks.isNotEmpty).toList();

    if (created.isEmpty) {
      return;
    }

    final show = pick(created);
    final id = show.dialog.id;
    log.add('dismiss ${show.name}');

    if (expected[id] == show) {
      expected[id] = null;
    }

    track(show.dialog.context.hideDialog(result: createResult()));
  }

  /// Whether a dialog takes the back button.
  bool get isBackTaken => shows.any(
        (e) =>
            e.dialog is FullScreenDialog &&
            e.count('init') != e.count('dispose'),
      );

  /// The application is asked only if there is no dialog to ask.
  Future<void> sendBack(
    String name,
    Future<void> Function(WidgetTester) message, {
    required bool isTaken,
  }) async {
    log.add('$name, is for a dialog: $isTaken');
    final before = application.backs;
    await message(tester);
    check(
      'back is received either by a dialog or by the application',
      application.backs - before == (isTaken ? 0 : 1),
    );
  }

  Future<void> press() => sendBack('press', pressBack, isTaken: isBackTaken);

  Future<void> startOrEndGesture() async {
    if (isGestureTaken != null) {
      return endGesture();
    }

    isGestureTaken = isBackTaken;
    log.add('start');
    await startGesture(tester);
  }

  Future<void> endGesture() async {
    final isTaken = isGestureTaken;

    if (isTaken == null) {
      return;
    }

    isGestureTaken = null;
    log.add('update');
    await updateGesture(tester);

    if (chance(30)) {
      log.add('cancel');

      return cancelGesture(tester);
    }

    await sendBack('commit', commitGesture, isTaken: isTaken || isBackTaken);
  }

  void track(Future<void> hiding) {
    pendingHides++;
    hiding.then((_) => pendingHides--);
  }
}

/// It fails if it is used or disposed after it was disposed.
class _ReusedController extends AnimationController {
  bool isDisposed = false;

  _ReusedController({required super.duration})
      : super(vsync: const TestVSync());

  @override
  void dispose() {
    super.dispose();
    isDisposed = true;
  }
}

/// The code of the application that is asked after the dialogs.
class _Application with WidgetsBindingObserver {
  int backs = 0;

  @override
  Future<bool> didPopRoute() async {
    backs++;

    return true;
  }
}

class _Show {
  final String name;
  final callbacks = <String>[];
  late final EasyDialog dialog;
  int completions = 0;
  bool isHiddenItself = false;

  _Show(this.name);

  int count(String callback) => callbacks.where((e) => e == callback).length;
}

const _callbacks = [
  'init',
  'call',
  'onShow',
  'onShown',
  'onHide',
  'onHidden',
  'dispose'
];

final class _LifecycleDecoration extends EasyDialogDecoration<EasyDialog> {
  final ValueChanged<String> onCall;

  const _LifecycleDecoration(this.onCall);

  @override
  Widget call(EasyDialog dialog) {
    onCall('call');

    return dialog.content;
  }

  @override
  void init() {
    super.init();
    onCall('init');
  }

  @override
  void onShow() {
    super.onShow();
    onCall('onShow');
  }

  @override
  void onShown() {
    super.onShown();
    onCall('onShown');
  }

  @override
  void onHide() {
    super.onHide();
    onCall('onHide');
  }

  @override
  void onHidden() {
    super.onHidden();
    onCall('onHidden');
  }

  @override
  void dispose() {
    super.dispose();
    onCall('dispose');
  }
}
