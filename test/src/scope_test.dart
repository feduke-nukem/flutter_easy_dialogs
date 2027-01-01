import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helper.dart';

const _page = ValueKey('page');
const _pageAbove = ValueKey('pageAbove');
const _rootDialog = ValueKey('rootDialog');
const _scopeDialog = ValueKey('scopeDialog');
const _dialogSize = 20.0;
const _targetId = 'target';

const _scope = FlutterEasyDialogs.scope(child: SizedBox.expand(key: _page));

EasyDialog _top(Key key) => SizedBox(
  key: key,
  height: _dialogSize,
  width: _dialogSize,
).positioned(autoHideDuration: null).fade();

EasyDialog _tooltip(Key key) => SizedBox(
  key: key,
  height: _dialogSize,
  width: _dialogSize,
).tooltip(targetId: _targetId);

/// It is closed with the back button.
EasyDialog _fullScreen(Key key) =>
    SizedBox.expand(key: key).fullScreen(androidWillPop: () => true);

/// A page that creates its scope with its own controller.
class const _ControllerPage({super.key}) extends StatefulWidget {
  @override
  State<_ControllerPage> createState() => _ControllerPageState();
}

class _ControllerPageState extends State<_ControllerPage> {
  final dialogsController = EasyDialogsController();
  var _hasScope = true;

  void toggleScope() => setState(() => _hasScope = !_hasScope);

  @override
  void dispose() {
    dialogsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _hasScope
      ? FlutterEasyDialogs.scope(
          controller: dialogsController,
          child: const SizedBox.expand(key: _page),
        )
      : const SizedBox();
}

bool _isVisible(Key key) => find.byKey(key).evaluate().isNotEmpty;

EasyDialogsController _of(WidgetTester widgetTester, Key key) =>
    FlutterEasyDialogs.of(widgetTester.element(find.byKey(key)));

NavigatorState _rootNavigator(WidgetTester widgetTester) =>
    widgetTester.state(find.byType(Navigator).first);

Future<void> _pumpApp(
  WidgetTester widgetTester,
  Widget home, {
  ThemeData? theme,
}) async {
  await widgetTester.pumpWidget(
    MaterialApp(
      builder: FlutterEasyDialogs.builder(),
      theme: theme,
      home: home,
    ),
  );
  await widgetTester.pumpAndSettle();
}

Future<void> _show(
  WidgetTester widgetTester,
  EasyDialogsController controller,
  EasyDialog dialog,
) async {
  controller.show(dialog);
  await widgetTester.pumpAndSettle();
}

Future<void> _push(WidgetTester widgetTester, Widget page) async {
  _rootNavigator(widgetTester)
      .push<void>(MaterialPageRoute(builder: (_) => page));
  await widgetTester.pumpAndSettle();
}

Future<void> _pop(WidgetTester widgetTester) async {
  _rootNavigator(widgetTester).pop();
  await widgetTester.pumpAndSettle();
}

Future<void> _pressBack(WidgetTester widgetTester) async {
  await pressBack(widgetTester);
  await widgetTester.pumpAndSettle();
}

void main() {
  group('the controller', () {
    testWidgets('is of the closest scope or of the application', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, const SizedBox.expand(key: _page));
      expect(_of(widgetTester, _page), same(FlutterEasyDialogs.controller));

      await _push(
        widgetTester,
        const FlutterEasyDialogs.scope(child: SizedBox.expand(key: _pageAbove)),
      );
      final scope = _of(widgetTester, _pageAbove);
      expect(scope, isNot(same(FlutterEasyDialogs.controller)));

      await _show(widgetTester, scope, _top(_scopeDialog));
      expect(_of(widgetTester, _scopeDialog), same(scope));
    });

    testWidgets('is not found without FlutterEasyDialogs', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(const SizedBox(key: _page));
      final context = widgetTester.element(find.byKey(_page));

      expect(FlutterEasyDialogs.maybeOf(context), isNull);
      expect(() => FlutterEasyDialogs.of(context), throwsFlutterError);
    });
  });

  testWidgets('a scope without the application throws', (widgetTester) async {
    await widgetTester.pumpWidget(const MaterialApp(home: _scope));

    expect(widgetTester.takeException(), isFlutterError);
  });

  group('the same id in the application and in a scope', () {
    testWidgets('does not replace the dialog', (widgetTester) async {
      await _pumpApp(widgetTester, _scope);
      final scope = _of(widgetTester, _page);
      await _show(
        widgetTester,
        FlutterEasyDialogs.controller,
        _top(_rootDialog),
      );
      await _show(widgetTester, scope, _top(_scopeDialog));
      expect(_isVisible(_rootDialog), isTrue);
      expect(_isVisible(_scopeDialog), isTrue);

      FlutterEasyDialogs.hide(id: EasyDialogPosition.top);
      await widgetTester.pumpAndSettle();
      expect(_isVisible(_rootDialog), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('EasyDialog.hide is for the one it was shown in', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, _scope);
      final dialog = _top(_scopeDialog);
      FlutterEasyDialogs.show(_top(_rootDialog));
      await _show(widgetTester, _of(widgetTester, _page), dialog);
      expect(dialog.isShown, isTrue);

      dialog.hide();
      await widgetTester.pumpAndSettle();
      expect(dialog.isShown, isFalse);
      expect(_isVisible(_scopeDialog), isFalse);
      expect(_isVisible(_rootDialog), isTrue);
    });

    testWidgets('EasyDialog.hide of a removed scope', (widgetTester) async {
      await _pumpApp(widgetTester, const SizedBox());
      await _push(widgetTester, _scope);
      final dialog = _top(_scopeDialog);
      await _show(widgetTester, _of(widgetTester, _page), dialog);
      await _show(
        widgetTester,
        FlutterEasyDialogs.controller,
        _top(_rootDialog),
      );
      await _pop(widgetTester);

      expect(dialog.isShown, isFalse);
      await dialog.hide();
      await widgetTester.pumpAndSettle();
      expect(_isVisible(_rootDialog), isTrue);
    });
  });

  group('the dialogs are removed with the scope', () {
    for (final isSettled in [true, false]) {
      testWidgets('is settled: $isSettled', (widgetTester) async {
        await _pumpApp(widgetTester, const SizedBox());
        await _push(widgetTester, _scope);
        final dialog = _top(_scopeDialog);
        final results = <int?>[];
        _of(widgetTester, _page).show<int>(dialog).then(results.add);
        await widgetTester.pump();

        if (isSettled) {
          await widgetTester.pumpAndSettle();
        }

        await _pop(widgetTester);

        expect(_isVisible(_scopeDialog), isFalse);
        expect(results, [null]);
        expect(dialog.state, EasyDialogLifecycleState.disposed);
      });
    }
  });

  testWidgets('nothing is shown or hidden after the page is closed', (
    widgetTester,
  ) async {
    await _pumpApp(widgetTester, const SizedBox());
    await _push(widgetTester, _scope);
    final controller = _of(widgetTester, _page);
    final loader = _top(_scopeDialog);
    await _show(widgetTester, controller, loader);
    await _pop(widgetTester);

    await controller.hide(id: loader.id);
    expect(await controller.show<int>(_top(_scopeDialog)), isNull);
    await widgetTester.pumpAndSettle();
    expect(_isVisible(_scopeDialog), isFalse);
  });

  group('an own controller', () {
    final page = GlobalKey<_ControllerPageState>();

    testWidgets('shows the dialogs of the scope', (widgetTester) async {
      await _pumpApp(widgetTester, const SizedBox());
      await _push(widgetTester, _ControllerPage(key: page));
      final dialogsController = page.currentState!.dialogsController;
      expect(_of(widgetTester, _page), dialogsController);

      await _show(widgetTester, dialogsController, _fullScreen(_scopeDialog));
      expect(_isVisible(_scopeDialog), isTrue);
      expect(FlutterEasyDialogs.controller.entries, isEmpty);

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
      expect(_isVisible(_page), isTrue);
    });

    testWidgets('does nothing after the page is closed', (widgetTester) async {
      await _pumpApp(widgetTester, const SizedBox());
      await _push(widgetTester, _ControllerPage(key: page));
      final dialogsController = page.currentState!.dialogsController;
      final dialog = _top(_scopeDialog);
      final results = <int?>[];
      dialogsController.show<int>(dialog).then(results.add);
      await widgetTester.pumpAndSettle();

      await _pop(widgetTester);
      expect(results, [null]);
      expect(dialog.state, EasyDialogLifecycleState.disposed);

      await dialog.hide();
      expect(await dialogsController.show<int>(_top(_scopeDialog)), isNull);
    });

    testWidgets('is used again when the scope is created again', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, _ControllerPage(key: page));
      final dialogsController = page.currentState!.dialogsController;
      await _show(widgetTester, dialogsController, _top(_scopeDialog));

      page.currentState!.toggleScope();
      await widgetTester.pumpAndSettle();
      expect(dialogsController.entries, isEmpty);
      expect(await dialogsController.show<int>(_top(_scopeDialog)), isNull);

      page.currentState!.toggleScope();
      await widgetTester.pumpAndSettle();
      await _show(widgetTester, dialogsController, _top(_scopeDialog));
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('a dialog of the previous scope does not hide the new one', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, _ControllerPage(key: page));
      final dialogsController = page.currentState!.dialogsController;
      final previous = _top(_rootDialog);
      await _show(widgetTester, dialogsController, previous);

      page.currentState!.toggleScope();
      await widgetTester.pumpAndSettle();
      page.currentState!.toggleScope();
      await widgetTester.pumpAndSettle();
      final next = _top(_scopeDialog);
      await _show(widgetTester, dialogsController, next);
      expect([previous.isShown, next.isShown], [false, true]);

      await previous.hide();
      await widgetTester.pumpAndSettle();
      expect(next.isShown, isTrue);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets(
      'the same dialog is shown in the application and in the scope',
      (widgetTester) async {
        await _pumpApp(widgetTester, _ControllerPage(key: page));
        final dialog = _top(_scopeDialog);

        for (final controller in [
          FlutterEasyDialogs.controller,
          page.currentState!.dialogsController,
        ]) {
          await _show(widgetTester, controller, dialog);
          expect(controller.isShown(id: dialog.id), isTrue);
          expect(dialog.isShown, isTrue);

          dialog.hide();
          await widgetTester.pumpAndSettle();
          expect(controller.isShown(id: dialog.id), isFalse);
        }
      },
    );

    // The order in which Flutter replaces the scopes depends on their parent.
    final parents = <String, Widget Function(Widget scope)>{
      'a single child': (scope) => Center(child: scope),
      'a list of children': (scope) => Stack(children: [scope]),
    };

    for (final MapEntry(key: name, value: build) in parents.entries) {
      testWidgets('is given to a scope with another key in $name', (
        widgetTester,
      ) async {
        final dialogsController = EasyDialogsController();
        addTearDown(dialogsController.dispose);

        for (final user in ['first', 'second']) {
          await _pumpApp(
            widgetTester,
            build(
              FlutterEasyDialogs.scope(
                key: ValueKey(user),
                controller: dialogsController,
                child: const SizedBox.expand(key: _page),
              ),
            ),
          );
          expect(dialogsController.entries, isEmpty);

          await _show(
            widgetTester,
            dialogsController,
            _fullScreen(_scopeDialog),
          );
          expect(_isVisible(_scopeDialog), isTrue);
        }

        await _pressBack(widgetTester);
        expect(_isVisible(_scopeDialog), isFalse);
      });
    }

    testWidgets('is swapped between two scopes', (widgetTester) async {
      const second = ValueKey('second');
      final controllers = [EasyDialogsController(), EasyDialogsController()];
      addTearDown(controllers.first.dispose);
      addTearDown(controllers.last.dispose);

      for (final [top, bottom] in [
        controllers,
        controllers.reversed.toList(),
      ]) {
        await _pumpApp(
          widgetTester,
          Column(
            children: [
              Expanded(
                child: FlutterEasyDialogs.scope(
                  controller: top,
                  child: const SizedBox.expand(key: _page),
                ),
              ),
              Expanded(
                child: FlutterEasyDialogs.scope(
                  controller: bottom,
                  child: const SizedBox.expand(key: second),
                ),
              ),
            ],
          ),
        );
        await _show(widgetTester, top, _top(_scopeDialog));
        final dialog = widgetTester.getCenter(find.byKey(_scopeDialog));

        expect(
          widgetTester.getRect(find.byKey(_page)).contains(dialog),
          isTrue,
        );
      }
    });

    testWidgets('is replaced', (widgetTester) async {
      final first = EasyDialogsController();
      final second = EasyDialogsController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      for (final dialogsController in [first, second, first, null]) {
        await _pumpApp(
          widgetTester,
          FlutterEasyDialogs.scope(
            controller: dialogsController,
            child: const SizedBox.expand(key: _page),
          ),
        );
        expect(_isVisible(_scopeDialog), isFalse);

        final current = _of(widgetTester, _page);
        expect(
          current,
          dialogsController ??
              isNot(anyOf(first, second, FlutterEasyDialogs.controller)),
        );

        await _show(widgetTester, current, _fullScreen(_scopeDialog));
        expect(_isVisible(_scopeDialog), isTrue);
      }

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
    });

    testWidgets('fails before the scope is created', (widgetTester) async {
      final dialogsController = EasyDialogsController();
      addTearDown(dialogsController.dispose);

      await expectLater(
        dialogsController.show(_top(_scopeDialog)),
        throwsFlutterError,
      );
    });

    testWidgets('fails in a scope that is wrapped with another one', (
      widgetTester,
    ) async {
      final dialogsController = EasyDialogsController();
      addTearDown(dialogsController.dispose);
      final scope = FlutterEasyDialogs.scope(
        key: GlobalKey(),
        controller: dialogsController,
        child: const SizedBox(),
      );
      await _pumpApp(widgetTester, scope);
      await _pumpApp(
        widgetTester,
        FlutterEasyDialogs.scope(controller: dialogsController, child: scope),
      );

      expect(widgetTester.takeException(), isAssertionError);
    });

    for (final isApplication in [true, false]) {
      testWidgets(
        'fails in two places, one is the application: $isApplication',
        (widgetTester) async {
          final dialogsController = EasyDialogsController();
          addTearDown(dialogsController.dispose);
          await _pumpApp(widgetTester, const SizedBox());
          final used = isApplication
              ? FlutterEasyDialogs.controller
              : dialogsController;

          await _pumpApp(
            widgetTester,
            FlutterEasyDialogs.scope(
              controller: dialogsController,
              child: FlutterEasyDialogs.scope(
                controller: used,
                child: const SizedBox(),
              ),
            ),
          );
          expect(widgetTester.takeException(), isAssertionError);
        },
      );
    }
  });

  group('a dialog is hidden while the page is covered', () {
    const duration = Duration(seconds: 1);

    testWidgets('by its timer', (widgetTester) async {
      await _pumpApp(widgetTester, _scope);
      var isHidden = false;
      final dialog = const SizedBox(
        key: _scopeDialog,
        height: _dialogSize,
      ).positioned(autoHideDuration: duration).fade();
      _of(widgetTester, _page).show(dialog).then((_) => isHidden = true);
      await widgetTester.pumpAndSettle();
      await _push(widgetTester, const SizedBox());

      await widgetTester.pump(duration);
      await widgetTester.pumpAndSettle();
      expect(isHidden, isTrue);
    });

    testWidgets('if the page is covered during the animation', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, _scope);
      final dialog = _top(_scopeDialog);
      await _show(widgetTester, _of(widgetTester, _page), dialog);
      var isHidden = false;

      dialog.hide().then((_) => isHidden = true);
      await _push(widgetTester, const SizedBox());
      expect(isHidden, isTrue);
    });
  });

  group('the layout', () {
    testWidgets('a scope takes all the available space', (widgetTester) async {
      await _pumpApp(
        widgetTester,
        const Center(
          child: FlutterEasyDialogs.scope(
            child: SizedBox.square(key: _page, dimension: _dialogSize),
          ),
        ),
      );

      expect(
        widgetTester.getSize(find.byKey(_page)),
        widgetTester.getSize(find.byType(Center).first),
      );
    });

    testWidgets('a scope is as big as its child in an unbounded space', (
      widgetTester,
    ) async {
      const size = Size(200.0, 100.0);
      await _pumpApp(
        widgetTester,
        Column(
          children: [
            FlutterEasyDialogs.scope(
              child: SizedBox.fromSize(key: _page, size: size),
            ),
          ],
        ),
      );
      await _show(widgetTester, _of(widgetTester, _page), _top(_scopeDialog));

      expect(widgetTester.getSize(find.byKey(_page)), size);
      expect(
        widgetTester
            .getRect(find.byKey(_page))
            .contains(widgetTester.getCenter(find.byKey(_scopeDialog))),
        isTrue,
      );
    });

    testWidgets('a draggable dialog is aligned within the scope', (
      widgetTester,
    ) async {
      await _pumpApp(
        widgetTester,
        const Align(
          alignment: .topLeft,
          child: SizedBox(height: 100.0, width: 200.0, child: _scope),
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        const ColoredBox(
          key: _scopeDialog,
          color: Colors.black,
          child: SizedBox.square(dimension: _dialogSize),
        ).positioned(position: .center, autoHideDuration: null).draggable(),
      );
      final dialog = find.byKey(_scopeDialog);
      expect(widgetTester.getCenter(dialog), const Offset(100.0, 50.0));

      await widgetTester.drag(dialog, const Offset(30.0, 10.0));
      await widgetTester.pumpAndSettle();
      expect(widgetTester.getCenter(dialog), const Offset(130.0, 60.0));
    });

    testWidgets('the child is updated under a dialog', (widgetTester) async {
      final text = ValueNotifier('old');
      addTearDown(text.dispose);
      await _pumpApp(
        widgetTester,
        ValueListenableBuilder(
          valueListenable: text,
          builder: (_, value, __) =>
              FlutterEasyDialogs.scope(child: Text(value, key: _page)),
        ),
      );
      await _show(widgetTester, _of(widgetTester, _page), _top(_scopeDialog));
      text.value = 'new';
      await widgetTester.pump();

      expect(find.text('new'), findsOneWidget);
      expect(_isVisible(_scopeDialog), isTrue);
    });
  });

  group('a tooltip at a target inside of a scope', () {
    Future<ValueNotifier<bool>> pumpTarget(WidgetTester widgetTester) async {
      final isShown = ValueNotifier(true);
      addTearDown(isShown.dispose);
      await _pumpApp(
        widgetTester,
        FlutterEasyDialogs.scope(
          child: Center(
            key: _page,
            child: ValueListenableBuilder(
              valueListenable: isShown,
              builder: (_, value, __) => value
                  ? const EasyTooltipTarget(
                      id: _targetId,
                      child: SizedBox.square(dimension: _dialogSize),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      );

      return isShown;
    }

    testWidgets('is shown from the scope and from the application', (
      widgetTester,
    ) async {
      await pumpTarget(widgetTester);
      _of(widgetTester, _page).show(_tooltip(_scopeDialog));
      FlutterEasyDialogs.show(_tooltip(_rootDialog));
      await widgetTester.pumpAndSettle();

      final target = widgetTester.getRect(find.byType(EasyTooltipTarget));

      for (final key in [_scopeDialog, _rootDialog]) {
        final tooltip = widgetTester.getRect(find.byKey(key));
        expect(tooltip.bottomCenter, target.topCenter);
      }
    });

    testWidgets('is hidden with the target', (widgetTester) async {
      final isShown = await pumpTarget(widgetTester);
      FlutterEasyDialogs.show(_tooltip(_rootDialog));
      await widgetTester.pumpAndSettle();
      isShown.value = false;
      await widgetTester.pumpAndSettle();

      expect(_isVisible(_rootDialog), isFalse);
    });
  });

  group('back', () {
    testWidgets('is for the dialog of the application first', (
      widgetTester,
    ) async {
      await _pumpApp(widgetTester, _scope);
      await _show(
        widgetTester,
        FlutterEasyDialogs.controller,
        _fullScreen(_rootDialog),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );

      await _pressBack(widgetTester);
      expect(_isVisible(_rootDialog), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
    });

    testWidgets('as a gesture is for the dialog, not for its page', (
      widgetTester,
    ) async {
      await _pumpApp(
        widgetTester,
        const SizedBox(),
        theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {.android: PredictiveBackPageTransitionsBuilder()},
          ),
        ),
      );
      await _push(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await startGesture(widgetTester);
      await updateGesture(widgetTester);
      await commitGesture(widgetTester);
      await widgetTester.pumpAndSettle();

      expect(_isVisible(_scopeDialog), isFalse);
      expect(_isVisible(_page), isTrue);
    });

    testWidgets('is for the page above the scope', (widgetTester) async {
      await _pumpApp(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await _push(widgetTester, const SizedBox.expand(key: _pageAbove));
      expect(_isVisible(_scopeDialog), isFalse);

      await _pressBack(widgetTester);
      expect(_isVisible(_pageAbove), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
    });

    testWidgets('is for the scope of the page above', (widgetTester) async {
      await _pumpApp(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      const dialogAbove = ValueKey('dialogAbove');
      await _push(
        widgetTester,
        const FlutterEasyDialogs.scope(child: SizedBox.expand(key: _pageAbove)),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _pageAbove),
        _fullScreen(dialogAbove),
      );

      await _pressBack(widgetTester);
      expect(_isVisible(dialogAbove), isFalse);
      expect(_isVisible(_pageAbove), isTrue);

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('is for the popup route above a nested navigator', (
      widgetTester,
    ) async {
      await _pumpApp(
        widgetTester,
        HeroControllerScope.none(
          child: Navigator(
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => _scope),
          ),
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      // It uses the navigator of the application.
      showDialog<void>(
        context: widgetTester.element(find.byKey(_page)),
        builder: (_) => const SizedBox(key: _pageAbove),
      );
      await widgetTester.pumpAndSettle();

      await _pressBack(widgetTester);
      expect(_isVisible(_pageAbove), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('is for the popup route above the scope', (widgetTester) async {
      await _pumpApp(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      showDialog<void>(
        context: widgetTester.element(find.byKey(_page)),
        builder: (_) => const SizedBox(key: _pageAbove),
      );
      await widgetTester.pumpAndSettle();

      await _pressBack(widgetTester);
      expect(_isVisible(_pageAbove), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('is for the dialog, not for the pages inside of the scope', (
      widgetTester,
    ) async {
      await _pumpApp(
        widgetTester,
        FlutterEasyDialogs.scope(
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const SizedBox.expand(key: _page),
            ),
          ),
        ),
      );
      final scope = _of(widgetTester, _page);
      Navigator.of(widgetTester.element(find.byKey(_page))).push<void>(
        MaterialPageRoute(
          builder: (_) => const SizedBox.expand(key: _pageAbove),
        ),
      );
      await widgetTester.pumpAndSettle();
      expect(_of(widgetTester, _pageAbove), same(scope));

      await _show(widgetTester, scope, _fullScreen(_scopeDialog));
      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
      expect(_isVisible(_pageAbove), isTrue);
    });

    testWidgets('is for the page above the navigator with the scope', (
      widgetTester,
    ) async {
      await _pumpApp(
        widgetTester,
        HeroControllerScope.none(
          child: Navigator(
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => _scope),
          ),
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await _push(widgetTester, const SizedBox.expand(key: _pageAbove));

      await _pressBack(widgetTester);
      expect(_isVisible(_pageAbove), isFalse);
      expect(_isVisible(_scopeDialog), isTrue);
    });

    testWidgets('closes the dialogs of two scopes of a page one by one', (
      widgetTester,
    ) async {
      const second = ValueKey('second');
      const secondDialog = ValueKey('secondDialog');
      await _pumpApp(
        widgetTester,
        const Column(
          children: [
            Expanded(child: _scope),
            Expanded(
              child: FlutterEasyDialogs.scope(
                child: SizedBox.expand(key: second),
              ),
            ),
          ],
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await _show(
        widgetTester,
        _of(widgetTester, second),
        _fullScreen(secondDialog),
      );

      await _pressBack(widgetTester);
      expect(_isVisible(_scopeDialog), isFalse);
      expect(_isVisible(secondDialog), isTrue);

      await _pressBack(widgetTester);
      expect(_isVisible(secondDialog), isFalse);
    });
  });

  group('Android is told', () {
    /// Whether Android has to send the back events to Flutter.
    final sent = <bool>[];
    final tab = ValueNotifier(0);

    tearDownAll(tab.dispose);

    setUp(() {
      sent.clear();
      tab.value = 0;
    });

    Future<void> start(WidgetTester widgetTester, Widget home) async {
      widgetTester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            sent.add(call.arguments as bool);
          }

          return null;
        },
      );
      widgetTester.binding.handleAppLifecycleStateChanged(.resumed);
      await _pumpApp(widgetTester, home);
    }

    testWidgets('that back is taken when the page above is closed', (
      widgetTester,
    ) async {
      await start(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      expect(sent.last, isTrue);

      await _push(widgetTester, const SizedBox());
      await _pop(widgetTester);
      expect(sent.last, isTrue);

      await _pressBack(widgetTester);
      expect(sent.last, isFalse);
    });

    testWidgets('the same if the scope is inside of a nested navigator', (
      widgetTester,
    ) async {
      await start(
        widgetTester,
        HeroControllerScope.none(
          child: Navigator(
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => _scope),
          ),
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await _push(widgetTester, const SizedBox());
      expect(sent.last, isTrue);

      await _pop(widgetTester);
      expect(sent.last, isTrue);

      await _pressBack(widgetTester);
      expect(sent.last, isFalse);
    });

    testWidgets('about the page when the dialog above it is hidden', (
      widgetTester,
    ) async {
      await start(widgetTester, const SizedBox());
      await _push(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      await _pressBack(widgetTester);
      expect(sent.last, isTrue);

      await _pop(widgetTester);
      expect(sent.last, isFalse);
    });

    final tabs = <String, Widget Function(int index)>{
      'an IndexedStack': (index) =>
          IndexedStack(index: index, children: const [_scope, SizedBox()]),
      // The same as in a CupertinoTabScaffold.
      'an Offstage': (index) => Offstage(
        offstage: index != 0,
        child: TickerMode(enabled: index == 0, child: _scope),
      ),
    };

    for (final MapEntry(key: name, value: build) in tabs.entries) {
      testWidgets('about the dialog of the current tab of $name', (
        widgetTester,
      ) async {
        await start(
          widgetTester,
          ValueListenableBuilder(
            valueListenable: tab,
            builder: (_, index, __) => build(index),
          ),
        );
        await _show(
          widgetTester,
          _of(widgetTester, _page),
          _fullScreen(_scopeDialog),
        );
        expect(sent.last, isTrue);

        tab.value = 1;
        await widgetTester.pumpAndSettle();
        expect(sent.last, isFalse);
        expect(await pressBack(widgetTester), isFalse);

        tab.value = 0;
        await widgetTester.pumpAndSettle();
        expect(sent.last, isTrue);

        await _pressBack(widgetTester);
        expect(_isVisible(_scopeDialog), isFalse);
        expect(sent.last, isFalse);
      });
    }

    testWidgets('that back is free when the scope is removed', (
      widgetTester,
    ) async {
      await start(
        widgetTester,
        ValueListenableBuilder(
          valueListenable: tab,
          builder: (_, value, __) => value == 0 ? _scope : const SizedBox(),
        ),
      );
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      tab.value = 1;
      await widgetTester.pumpAndSettle();

      expect(sent.last, isFalse);
    });

    testWidgets('nothing after the application is removed with a scope', (
      widgetTester,
    ) async {
      await start(widgetTester, _scope);
      await _show(
        widgetTester,
        _of(widgetTester, _page),
        _fullScreen(_scopeDialog),
      );
      sent.clear();
      await widgetTester.pumpWidget(const SizedBox());
      await widgetTester.pumpAndSettle();

      expect(sent, isEmpty);
    });
  });

  testWidgets('a dialog of a scope has the Navigator of the page', (
    widgetTester,
  ) async {
    await widgetTester.pumpWidget(
      MaterialApp(builder: FlutterEasyDialogs.builder(), home: _scope),
    );
    String? country;
    final handle =
        FlutterEasyDialogs.of(widgetTester.element(find.byKey(_page))).show(
          DropdownButton<String>(
                hint: const Text('Country'),
                items: const [
                  DropdownMenuItem(value: 'nl', child: Text('Netherlands')),
                  DropdownMenuItem(value: 'rs', child: Text('Serbia')),
                ],
                onChanged: (value) => country = value,
              )
              .positioned(position: .center, autoHideDuration: null)
              .tapOutside()
              .fadeBackground(),
        );
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.text('Country'));
    await widgetTester.pumpAndSettle();
    await widgetTester.tap(find.text('Serbia').hitTestable());
    await widgetTester.pumpAndSettle();
    expect(country, 'rs');
    expect(handle.isShown, isTrue);

    await widgetTester.tapAt(const Offset(5.0, 5.0));
    await widgetTester.pumpAndSettle();
    expect(handle.isShown, isFalse);
  });
}
