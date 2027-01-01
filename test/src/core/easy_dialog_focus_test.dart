import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _host = ValueKey('host');
const _targetId = 'target';

/// The focusable widgets of the page.
late FocusNode _pageField;
late FocusNode _pageButton;

/// The focusable widgets of the dialog.
late FocusNode _field;
late FocusNode _button;

var _pageButtonPresses = 0;

const _backgrounds = <String, EasyDialog Function(EasyDialog dialog)>{
  'fadeBackground': _fadeBackground,
  'blurBackground': _blurBackground,
};

const _hosts = <String, Widget Function(Widget page)>{
  'application': _application,
  'scope': _scope,
};

EasyDialog _fadeBackground(EasyDialog dialog) => dialog.fadeBackground();

EasyDialog _blurBackground(EasyDialog dialog) => dialog.blurBackground();

Widget _application(Widget page) => page;

Widget _scope(Widget page) => FlutterEasyDialogs.scope(child: page);

/// The button is above the field to have a place for the dialogs below them.
Widget _page({bool hasAutofocus = true}) => Column(
  key: _host,
  children: [
    TextButton(
      focusNode: _pageButton,
      onPressed: () => _pageButtonPresses++,
      child: const Text('page'),
    ),
    TextField(focusNode: _pageField, autofocus: hasAutofocus),
  ],
);

Widget _form({bool hasAutofocus = false}) => Column(
  mainAxisSize: .min,
  children: [
    TextField(focusNode: _field, autofocus: hasAutofocus),
    _dialogButton,
  ],
);

Widget get _dialogButton => TextButton(
  focusNode: _button,
  onPressed: () {},
  child: const Text('dialog'),
);

/// The button replaces the loader.
EasyDialog _loader(ValueNotifier<bool> isLoaded) => _bottom(
  ValueListenableBuilder(
    valueListenable: isLoaded,
    builder: (_, isLoaded, _) =>
        isLoaded ? _dialogButton : const Text('loader'),
  ),
).fadeBackground();

EasyDialog _bottom(Widget content, {Object? id}) =>
    content.positioned(position: .bottom, autoHideDuration: null, id: id);

void main() {
  setUp(() {
    _pageField = FocusNode(debugLabel: 'page field');
    _pageButton = FocusNode(debugLabel: 'page button');
    _field = FocusNode(debugLabel: 'dialog field');
    _button = FocusNode(debugLabel: 'dialog button');
    _pageButtonPresses = 0;
  });

  tearDown(() {
    for (final node in [_pageField, _pageButton, _field, _button]) {
      node.dispose();
    }
  });

  for (final MapEntry(key: host, value: wrap) in _hosts.entries) {
    group('in the $host', () {
      for (final MapEntry(key: name, value: decorate) in _backgrounds.entries) {
        testWidgets('$name moves the focus to the dialog and back', (
          widgetTester,
        ) async {
          await widgetTester.pumpApp(wrap(_page()));
          expect(_pageField.hasPrimaryFocus, isTrue);

          final handle = widgetTester.show(decorate(_bottom(_form())));
          await widgetTester.pumpAndSettle();
          expect(_pageField.hasPrimaryFocus, isFalse);
          expect(widgetTester.testTextInput.isVisible, isFalse);

          handle.hide();
          await widgetTester.pumpAndSettle();
          expect(_pageField.hasPrimaryFocus, isTrue);
          expect(widgetTester.testTextInput.isVisible, isTrue);
        });

        testWidgets('$name keeps the keys away from the page', (
          widgetTester,
        ) async {
          await widgetTester.pumpApp(wrap(_page()));
          _pageButton.requestFocus();
          await widgetTester.pump();

          widgetTester.show(decorate(_bottom(_dialogButton)));
          await widgetTester.pumpAndSettle();
          await widgetTester.sendKeyEvent(.enter);
          expect(_pageButtonPresses, 0);

          for (final key in <LogicalKeyboardKey>[
            .tab,
            .tab,
            .arrowUp,
            .arrowDown,
          ]) {
            await widgetTester.sendKeyEvent(key);
            await widgetTester.pump();
            expect(_button.hasPrimaryFocus, isTrue, reason: '$key');
          }
        });
      }

      testWidgets('Tab goes around a dialog with a background', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));
        widgetTester.show(_bottom(_form()).fadeBackground());
        await widgetTester.pumpAndSettle();

        expect(await widgetTester.pressTab(times: 3), [
          _field,
          _button,
          _field,
        ]);
      });

      testWidgets('autofocus works with and without a background', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));

        for (final dialog in [
          _bottom(_form(hasAutofocus: true)),
          _bottom(_form(hasAutofocus: true)).fadeBackground(),
        ]) {
          final handle = widgetTester.show(dialog);
          await widgetTester.pumpAndSettle();
          expect(_field.hasPrimaryFocus, isTrue);

          handle.hide();
          await widgetTester.pumpAndSettle();
          expect(_pageField.hasPrimaryFocus, isTrue);
        }
      });

      testWidgets('a dialog without a background leaves the focus', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));
        widgetTester.show(_bottom(_form()));
        await widgetTester.pumpAndSettle();

        expect(_pageField.hasPrimaryFocus, isTrue);
        expect(widgetTester.testTextInput.isVisible, isTrue);
      });

      testWidgets('Tab leaves a dialog without a background', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));
        widgetTester.show(_bottom(_dialogButton));
        await widgetTester.pumpAndSettle();
        _button.requestFocus();
        await widgetTester.pump();

        final focused = await widgetTester.pressTab(times: 1);
        expect(focused.single, isIn([_pageButton, _pageField]));
      });

      testWidgets('a loader does not take the focus', (widgetTester) async {
        await widgetTester.pumpApp(wrap(_page()));

        for (final loader in [
          const Text('loader').fullScreen(),
          const Text('loader').fullScreen().fadeBackground(),
        ]) {
          _pageField.requestFocus();
          final handle = widgetTester.show(loader);
          await widgetTester.pumpAndSettle();
          expect(_pageField.hasPrimaryFocus, isTrue);
          expect(widgetTester.testTextInput.isVisible, isTrue);

          // There is nothing to stop at in the dialog.
          expect(await widgetTester.pressTab(times: 2), [
            _pageButton,
            _pageField,
          ]);

          handle.hide(instantly: true);
          await widgetTester.pumpAndSettle();
        }
      });

      testWidgets('a form takes the focus after a loader', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));
        final isLoaded = ValueNotifier(false);
        addTearDown(isLoaded.dispose);
        widgetTester.show(_loader(isLoaded));
        await widgetTester.pumpAndSettle();
        expect(_pageField.hasPrimaryFocus, isTrue);

        isLoaded.value = true;
        await widgetTester.pumpAndSettle();
        expect(_pageField.hasFocus, isFalse);
        expect(await widgetTester.pressTab(times: 2), [_button, _button]);
      });

      testWidgets('a form does not take the focus of the dialog above', (
        widgetTester,
      ) async {
        final field = TextField(focusNode: _field, autofocus: true);
        final uppers = [
          () => widgetTester.show(field.fullScreen().fadeBackground()),
          () => field.fullScreen().show(),
        ];

        for (final showUpper in uppers) {
          await widgetTester.pumpApp(wrap(_page()));
          final isLoaded = ValueNotifier(false);
          addTearDown(isLoaded.dispose);
          final lower = widgetTester.show(_loader(isLoaded));
          final upper = showUpper();
          await widgetTester.pumpAndSettle();
          isLoaded.value = true;
          await widgetTester.pumpAndSettle();
          expect(_field.hasPrimaryFocus, isTrue);

          lower.hide(instantly: true);
          upper.hide(instantly: true);
          await widgetTester.pumpAndSettle();
        }
      });

      testWidgets('a dialog that is hiding does not take the focus', (
        widgetTester,
      ) async {
        await widgetTester.pumpApp(wrap(_page()));
        final isLoaded = ValueNotifier(false);
        addTearDown(isLoaded.dispose);
        final handle = widgetTester.show(_loader(isLoaded));
        await widgetTester.pumpAndSettle();

        handle.hide();
        await widgetTester.pump();
        isLoaded.value = true;
        await widgetTester.pump();
        await widgetTester.pump();
        expect(handle.isShown, isTrue);
        expect(_pageField.hasPrimaryFocus, isTrue);

        await widgetTester.pumpAndSettle();
        expect(_pageField.hasPrimaryFocus, isTrue);
      });
    });
  }

  group('in a scope', () {
    testWidgets('the keys go to a dialog without a background and back', (
      widgetTester,
    ) async {
      await widgetTester.pumpApp(_scope(_page()));
      widgetTester.show(_bottom(_dialogButton));
      await widgetTester.pumpAndSettle();

      expect(await widgetTester.pressTab(times: 3), [
        _button,
        _pageButton,
        _pageField,
      ]);

      _button.requestFocus();
      await widgetTester.pump();
      await widgetTester.sendKeyEvent(.arrowUp);
      await widgetTester.pump();
      expect(_button.hasPrimaryFocus, isFalse);
      expect(_pageField.hasPrimaryFocus, isTrue);
    });

    testWidgets('the arrows leave a dialog that is bigger than its button', (
      widgetTester,
    ) async {
      // The arrows move the cursor in a text field.
      await widgetTester.pumpApp(
        _scope(
          Align(
            key: _host,
            alignment: .topCenter,
            child: TextButton(
              focusNode: _pageButton,
              onPressed: () {},
              child: const Text('page'),
            ),
          ),
        ),
      );
      const space = SizedBox.square(dimension: 200.0);
      final dialogs = [
        _bottom(Column(mainAxisSize: .min, children: [space, _dialogButton])),
        Align(alignment: .bottomCenter, child: _dialogButton).fullScreen(),
      ];

      for (final dialog in dialogs) {
        final handle = widgetTester.show(dialog);
        await widgetTester.pumpAndSettle();
        _button.requestFocus();
        await widgetTester.pump();
        await widgetTester.sendKeyEvent(.arrowUp);
        await widgetTester.pump();
        expect(_pageButton.hasPrimaryFocus, isTrue);

        await widgetTester.sendKeyEvent(.arrowDown);
        await widgetTester.pump();
        expect(_button.hasPrimaryFocus, isTrue);

        handle.hide(instantly: true);
        await widgetTester.pumpAndSettle();
      }
    });

    testWidgets('Tab visits everything in a dialog without a background', (
      widgetTester,
    ) async {
      await widgetTester.pumpApp(_scope(_page()));
      widgetTester.show(_bottom(_form()));
      await widgetTester.pumpAndSettle();

      expect(await widgetTester.pressTab(times: 5), [
        _field,
        _button,
        _pageButton,
        _pageField,
        _field,
      ]);
    });

    testWidgets('Tab stays in a dialog if the page has nothing to focus', (
      widgetTester,
    ) async {
      await widgetTester.pumpApp(_scope(const SizedBox.expand(key: _host)));
      widgetTester.show(_bottom(_form()));
      await widgetTester.pumpAndSettle();

      expect(await widgetTester.pressTab(times: 4), [
        _field,
        _button,
        _field,
        _button,
      ]);
    });

    testWidgets('a field outside of it keeps the focus', (widgetTester) async {
      await widgetTester.pumpApp(
        Column(
          children: [
            TextField(focusNode: _pageField, autofocus: true),
            const Expanded(
              child: FlutterEasyDialogs.scope(
                child: SizedBox.expand(key: _host),
              ),
            ),
          ],
        ),
      );
      widgetTester.show(_bottom(_form()).blurBackground());
      await widgetTester.pumpAndSettle();

      expect(_pageField.hasPrimaryFocus, isTrue);
    });

    testWidgets(
      'a field outside of it gets the focus back with the window',
      variant: TargetPlatformVariant.desktop(),
      (widgetTester) async {
        await widgetTester.pumpApp(
          Column(
            children: [
              TextField(focusNode: _pageField, autofocus: true),
              const Expanded(
                child: FlutterEasyDialogs.scope(
                  child: SizedBox.expand(key: _host),
                ),
              ),
            ],
          ),
        );
        widgetTester.show(_bottom(_form()).fadeBackground());
        await widgetTester.pumpAndSettle();

        widgetTester.binding.handleAppLifecycleStateChanged(.inactive);
        await widgetTester.pump();
        expect(_pageField.hasFocus, isFalse);

        widgetTester.binding.handleAppLifecycleStateChanged(.resumed);
        await widgetTester.pumpAndSettle();
        expect(_pageField.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets('a page above it keeps the focus', (widgetTester) async {
      await widgetTester.pumpApp(_scope(_page(hasAutofocus: false)));
      final controller = widgetTester.controller;
      final navigator = widgetTester.state<NavigatorState>(
        find.byType(Navigator),
      );
      navigator
          .push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: TextField(focusNode: _button, autofocus: true),
              ),
            ),
          )
          .ignore();
      await widgetTester.pumpAndSettle();
      expect(_button.hasPrimaryFocus, isTrue);

      controller.show(
        _bottom(TextField(focusNode: _field)).tapOutside().fadeBackground(),
      );
      await widgetTester.pumpAndSettle();

      expect(_button.hasPrimaryFocus, isTrue);
    });

    testWidgets('a dialog of the application keeps the focus', (
      widgetTester,
    ) async {
      await widgetTester.pumpApp(_scope(_page()));
      _bottom(_dialogButton).fadeBackground().show();
      await widgetTester.pumpAndSettle();
      await widgetTester.pressTab(times: 1);
      expect(_button.hasPrimaryFocus, isTrue);

      widgetTester.show(_bottom(TextField(focusNode: _field)).fadeBackground());
      await widgetTester.pumpAndSettle();

      expect(_button.hasPrimaryFocus, isTrue);
    });

    testWidgets('the previous page gets the focus back', (widgetTester) async {
      await widgetTester.pumpApp(
        TextField(focusNode: _pageField, autofocus: true),
      );
      final navigator = widgetTester.state<NavigatorState>(
        find.byType(Navigator),
      );
      navigator
          .push(
            MaterialPageRoute<void>(
              builder: (_) => _scope(const Scaffold(key: _host)),
            ),
          )
          .ignore();
      await widgetTester.pumpAndSettle();
      widgetTester.show(_bottom(_form(hasAutofocus: true)).fadeBackground());
      await widgetTester.pumpAndSettle();
      expect(_field.hasPrimaryFocus, isTrue);

      navigator.pop();
      await widgetTester.pumpAndSettle();

      expect(_pageField.hasPrimaryFocus, isTrue);
    });
  });

  testWidgets('a tooltip could be focused', (widgetTester) async {
    await widgetTester.pumpApp(
      EasyTooltipTarget(id: _targetId, child: _page()),
    );
    final tooltip = SizedBox(
      width: 100.0,
      child: _form(hasAutofocus: true),
    ).tooltip(targetId: _targetId);

    for (final dialog in [tooltip, tooltip.fadeBackground()]) {
      final handle = dialog.show();
      await widgetTester.pumpAndSettle();
      expect(_field.hasPrimaryFocus, isTrue);

      handle.hide();
      await widgetTester.pumpAndSettle();
      expect(_pageField.hasPrimaryFocus, isTrue);
    }
  });

  testWidgets('the focus goes back through several dialogs', (
    widgetTester,
  ) async {
    await widgetTester.pumpApp(_page());
    final first = _bottom(
      TextField(focusNode: _field, autofocus: true),
      id: 'first',
    ).fadeBackground().show();
    await widgetTester.pumpAndSettle();
    final second = _bottom(
      TextField(focusNode: _button, autofocus: true),
      id: 'second',
    ).fadeBackground().show();
    await widgetTester.pumpAndSettle();
    expect(_button.hasPrimaryFocus, isTrue);

    second.hide();
    await widgetTester.pumpAndSettle();
    expect(_field.hasPrimaryFocus, isTrue);

    first.hide();
    await widgetTester.pumpAndSettle();
    expect(_pageField.hasPrimaryFocus, isTrue);
  });

  testWidgets('the focus goes back after a replaced dialog', (
    widgetTester,
  ) async {
    await widgetTester.pumpApp(_page());
    _bottom(TextField(focusNode: _field, autofocus: true))
        .fadeBackground()
        .show();
    await widgetTester.pumpAndSettle();
    final handle = _bottom(TextField(focusNode: _button, autofocus: true))
        .fadeBackground()
        .show();
    await widgetTester.pumpAndSettle();
    expect(_button.hasPrimaryFocus, isTrue);

    handle.hide();
    await widgetTester.pumpAndSettle();
    expect(_pageField.hasPrimaryFocus, isTrue);
  });

  testWidgets('a dialog that is shown again takes the focus again', (
    widgetTester,
  ) async {
    await widgetTester.pumpApp(_page());
    final dialog = _bottom(_form(hasAutofocus: true)).fadeBackground();

    for (var i = 0; i < 2; i++) {
      final handle = dialog.show();
      await widgetTester.pumpAndSettle();
      expect(_field.hasPrimaryFocus, isTrue);

      handle.hide();
      await widgetTester.pumpAndSettle();
      expect(_pageField.hasPrimaryFocus, isTrue);
    }
  });

  testWidgets('a page that is opened under a dialog takes the focus', (
    widgetTester,
  ) async {
    await widgetTester.pumpApp(_page());
    final handle = _bottom(_dialogButton).fadeBackground().show();
    await widgetTester.pumpAndSettle();
    widgetTester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) =>
                Scaffold(body: TextField(focusNode: _field, autofocus: true)),
          ),
        )
        .ignore();
    await widgetTester.pumpAndSettle();
    handle.hide();
    await widgetTester.pumpAndSettle();

    expect(_field.hasPrimaryFocus, isTrue);
  });

  group('Escape', () {
    /// Returns `null` if the dialog is still shown.
    Future<List<Object?>?> pressEscape(
      WidgetTester widgetTester,
      EasyDialog dialog,
    ) async {
      await widgetTester.pumpApp(_page());
      List<Object?>? result;
      dialog.show().then((value) => result = [value]).ignore();
      await widgetTester.pumpAndSettle();
      await widgetTester.sendKeyEvent(.escape);
      await widgetTester.pumpAndSettle();

      return result;
    }

    testWidgets('is a tap outside', (widgetTester) async {
      final dialog = _bottom(_form())
          .tapOutside(onDismissed: () => 1)
          .fadeBackground();

      expect(await pressEscape(widgetTester, dialog), [1]);
    });

    testWidgets('does not take the result of another gesture', (
      widgetTester,
    ) async {
      final dialog = _bottom(_form())
          .tap(onDismissed: () => 'confirmed')
          .tapOutside(onDismissed: () => 'cancelled')
          .fadeBackground();

      expect(await pressEscape(widgetTester, dialog), ['cancelled']);
    });

    testWidgets('asks willDismiss', (widgetTester) async {
      var questions = 0;
      final dialog = _bottom(_form())
          .tapOutside(willDismiss: () => ++questions > 1)
          .fadeBackground();

      expect(await pressEscape(widgetTester, dialog), isNull);
      expect(questions, 1);

      await widgetTester.sendKeyEvent(.escape);
      await widgetTester.pumpAndSettle();
      expect(dialog.isShown, isFalse);
    });

    testWidgets('hides instantly if the tap does', (widgetTester) async {
      await widgetTester.pumpApp(_page());
      final handle = _bottom(_form())
          .tapOutside(instantly: true)
          .fadeBackground()
          .show();
      await widgetTester.pumpAndSettle();
      await widgetTester.sendKeyEvent(.escape);
      await widgetTester.pump();

      expect(handle.isShown, isFalse);
    });

    testWidgets('works without a background if the focus is in the dialog', (
      widgetTester,
    ) async {
      final dialog = _bottom(_form(hasAutofocus: true))
          .tapOutside(onDismissed: () => 1);

      expect(await pressEscape(widgetTester, dialog), [1]);
    });

    testWidgets('does nothing without tapOutside', (widgetTester) async {
      final dialog = _bottom(_form())
          .tap(onDismissed: () => 'confirmed')
          .fadeBackground();

      expect(await pressEscape(widgetTester, dialog), isNull);
    });

    testWidgets('closes a menu of the dialog first', (widgetTester) async {
      await widgetTester.pumpApp(_page());
      final handle = _bottom(
        MenuAnchor(
          menuChildren: [
            MenuItemButton(onPressed: () {}, child: const Text('item')),
          ],
          builder: (_, controller, _) =>
              TextButton(onPressed: controller.open, child: const Text('open')),
        ),
      ).tapOutside().fadeBackground().show();
      await widgetTester.pumpAndSettle();
      await widgetTester.tap(find.text('open'));
      await widgetTester.pumpAndSettle();
      await widgetTester.sendKeyEvent(.arrowDown);
      await widgetTester.pumpAndSettle();
      expect(find.text('item'), findsOneWidget);

      await widgetTester.sendKeyEvent(.escape);
      await widgetTester.pumpAndSettle();

      expect(find.text('item'), findsNothing);
      expect(handle.isShown, isTrue);
    });
  });
}

extension on WidgetTester {
  EasyDialogsController get controller =>
      FlutterEasyDialogs.of(element(find.byKey(_host)));

  EasyDialogHandle<Object?> show(EasyDialog dialog) => controller.show(dialog);

  Future<void> pumpApp(Widget page) async {
    await pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: Scaffold(body: page),
      ),
    );
    await pumpAndSettle();
  }

  /// Returns the focused node after every press.
  Future<List<FocusNode?>> pressTab({required int times}) async {
    final focused = <FocusNode?>[];

    for (var i = 0; i < times; i++) {
      await sendKeyEvent(.tab);
      await pump();
      focused.add(FocusManager.instance.primaryFocus);
    }

    return focused;
  }
}
