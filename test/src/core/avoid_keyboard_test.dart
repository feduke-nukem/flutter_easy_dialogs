import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

const _screen = Rect.fromLTWH(0.0, 0.0, 400.0, 800.0);
const _keyboardHeight = 336.0;
const _keyboardTop = 464.0;
const _contentSize = Size(300.0, 200.0);
const _targetId = 'target';

const _banner = PositionedShell.banner(margin: EdgeInsets.all(16.0));
const _modalBanner = FullScreenShell.modalBanner(
  boxDecoration: BoxDecoration(color: Colors.white),
);

typedef _Decorate = EasyDialog Function(EasyDialog dialog);

/// The decorations that are applied after the shell.
final _chains = <String, List<_Decorate>>{
  'only a shell': [],
  'fadeBackground': [_fadeBackground],
  'blurBackground': [_blurBackground],
  'two backgrounds': [_fadeBackground, _blurBackground],
  'slide, fadeBackground': [
    (dialog) => dialog.slideVertical(),
    _fadeBackground,
  ],
  'fadeBackground, fade': [_fadeBackground, (dialog) => dialog.fade()],
  'dismisses, fadeBackground': [
    (dialog) => dialog.swipe(),
    (dialog) => dialog.tapOutside(),
    _fadeBackground,
  ],
  'interval of fadeBackground': [_fadeBackgroundInInterval],
  'draggable': [_draggable],
  'draggable, fadeBackground': [_draggable, _fadeBackground],
};

const _backgrounds = [
  _fadeBackground,
  _fadeBackgroundInInterval,
  _blurBackground,
];

EasyDialog _shell(EasyDialog dialog) => dialog is FullScreenDialog
    ? dialog.decorate(_modalBanner)
    : dialog.decorate(_banner);

EasyDialog _fadeBackground(EasyDialog dialog) => dialog.fadeBackground();

EasyDialog _fadeBackgroundInInterval(EasyDialog dialog) => dialog.decorate(
      const EasyDialogAnimation.fadeBackground().interval(0.0, 0.5),
    );

EasyDialog _blurBackground(EasyDialog dialog) => dialog.blurBackground();

EasyDialog _draggable(EasyDialog dialog) => dialog.draggable();

EasyDialog _avoidKeyboard(EasyDialog dialog) => dialog.avoidKeyboard();

Widget _content() => Material(
      key: dialogKey,
      child: SizedBox.fromSize(size: _contentSize, child: const TextField()),
    );

EasyDialog _positioned(EasyDialogPosition position) =>
    _content().positioned(position: position, autoHideDuration: null);

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.single;
    view
      ..devicePixelRatio = 1.0
      ..physicalSize = _screen.size;
    addTearDown(view.reset);
  });

  group('any place among the decorations', () {
    void testPlaces({
      required String name,
      required EasyDialog Function() create,
      required double lift,
    }) {
      for (final MapEntry(key: chain, value: decorations) in _chains.entries) {
        testWidgets('$name: $chain', (widgetTester) async {
          final steps = [_shell, ...decorations];
          EasyDialog decorate(List<_Decorate> steps) =>
              steps.fold(create(), (dialog, step) => step(dialog));

          await widgetTester.showInNewApp(decorate(steps));
          final closed = widgetTester.geometry;
          final backgrounds = decorations.where(_backgrounds.contains);
          expect(closed.backgrounds, hasLength(backgrounds.length));

          for (var place = 0; place <= steps.length; place++) {
            final reason = 'place: $place';
            final dialog = decorate([...steps]..insert(place, _avoidKeyboard));
            await widgetTester.showInNewApp(dialog);
            expect(widgetTester.geometry, closed, reason: reason);

            await widgetTester.openKeyboard(height: _keyboardHeight);
            final opened = widgetTester.geometry;
            expect(opened, closed.lifted(lift), reason: reason);
            expect(opened.shell.bottom, lessThanOrEqualTo(_keyboardTop));
            expect(opened.backgrounds, everyElement(_screen), reason: reason);

            await widgetTester.openKeyboard(height: 0.0);
            expect(widgetTester.geometry, closed, reason: reason);
          }
        });
      }
    }

    testPlaces(
      name: 'top',
      create: () => _positioned(EasyDialogPosition.top),
      lift: 0.0,
    );
    testPlaces(
      name: 'bottom',
      create: () => _positioned(EasyDialogPosition.bottom),
      lift: _keyboardHeight,
    );
    // The center is lifted by a half of the keyboard.
    testPlaces(
      name: 'center',
      create: () => _positioned(EasyDialogPosition.center),
      lift: _keyboardHeight / 2.0,
    );
    testPlaces(
      name: 'full screen',
      create: () => _content().fullScreen(),
      lift: _keyboardHeight / 2.0,
    );
  });

  group('without a shell', () {
    final decorations = <String, _Decorate>{
      'no background': _avoidKeyboard,
      'fadeBackground': (dialog) => _fadeBackground(dialog).avoidKeyboard(),
    };

    for (final MapEntry(key: name, value: decorate) in decorations.entries) {
      testWidgets('bottom, $name', (widgetTester) async {
        await widgetTester.showInNewApp(
          decorate(_positioned(EasyDialogPosition.bottom)),
        );
        await widgetTester.openKeyboard(height: _keyboardHeight);

        expect(widgetTester.content.bottom, _keyboardTop);
        expect(widgetTester.content.size, _contentSize);
      });

      testWidgets('center, $name', (widgetTester) async {
        await widgetTester.showInNewApp(
          decorate(_positioned(EasyDialogPosition.center)),
        );
        await widgetTester.openKeyboard(height: _keyboardHeight);

        expect(widgetTester.content.center.dy, _keyboardTop / 2.0);
        expect(widgetTester.content.size, _contentSize);
      });
    }
  });

  testWidgets('without it the dialog is not lifted', (widgetTester) async {
    await widgetTester.showInNewApp(
      _positioned(EasyDialogPosition.bottom).fadeBackground(),
    );
    await widgetTester.openKeyboard(height: _keyboardHeight);

    expect(widgetTester.content.bottom, _screen.bottom);
  });

  testWidgets('in a const list of decorations', (widgetTester) async {
    await widgetTester.showInNewApp(
      _content().positioned(
        position: EasyDialogPosition.bottom,
        autoHideDuration: null,
        decoration: const EasyDialogDecoration.combine([
          EasyDialogAnimation.fadeBackground(),
          EasyDialogDecoration.avoidKeyboard(),
        ]),
      ),
    );
    await widgetTester.openKeyboard(height: _keyboardHeight);

    expect(widgetTester.content.bottom, _keyboardTop);
  });

  testWidgets('there is no safe area above the keyboard', (widgetTester) async {
    const padding = 10.0;
    const safeArea = 34.0;
    widgetTester.view.padding = const FakeViewPadding(bottom: safeArea);
    await widgetTester.showInNewApp(
      _positioned(EasyDialogPosition.bottom)
          .decorate(
            const PositionedShell.banner(padding: EdgeInsets.all(padding)),
          )
          .avoidKeyboard(),
    );
    expect(widgetTester.content.bottom, _screen.bottom - safeArea - padding);

    // The keyboard covers it.
    widgetTester.view.padding = FakeViewPadding.zero;
    await widgetTester.openKeyboard(height: _keyboardHeight);
    expect(widgetTester.content.bottom, _keyboardTop - padding);
  });

  testWidgets('follows the keyboard in every frame', (widgetTester) async {
    const step = 21.0;
    const text = 'text';
    await widgetTester.showInNewApp(
      _positioned(EasyDialogPosition.bottom).avoidKeyboard().fadeBackground(),
    );
    await widgetTester.enterText(find.byType(TextField), text);

    for (var height = 0.0; height <= _keyboardHeight; height += step) {
      widgetTester.view.viewInsets = FakeViewPadding(bottom: height);
      await widgetTester.pump();
      expect(widgetTester.content.bottom, _screen.bottom - height);
    }

    expect(find.text(text), findsOneWidget);
  });

  group('is not lifted twice', () {
    Future<void> testContent(WidgetTester widgetTester, Widget content) async {
      await widgetTester.showInNewApp(content.fullScreen().avoidKeyboard());
      await widgetTester.openKeyboard(height: _keyboardHeight);

      expect(widgetTester.content.bottom, _keyboardTop);
      expect(widgetTester.content.size, _contentSize);
    }

    final bottomContent = Align(
      alignment: Alignment.bottomCenter,
      child: _content(),
    );

    testWidgets(
      'inside of a Scaffold',
      (widgetTester) =>
          testContent(widgetTester, Scaffold(body: bottomContent)),
    );

    testWidgets(
      'with its own padding',
      (widgetTester) => testContent(
        widgetTester,
        Builder(
          builder: (context) => Padding(
            padding: MediaQuery.viewInsetsOf(context),
            child: bottomContent,
          ),
        ),
      ),
    );
  });

  testWidgets('higher content takes the space above the keyboard',
      (widgetTester) async {
    await widgetTester.showInNewApp(
      const SingleChildScrollView(
        key: dialogKey,
        child: SizedBox(width: 300.0, height: 600.0),
      )
          .positioned(
            position: EasyDialogPosition.bottom,
            autoHideDuration: null,
          )
          .avoidKeyboard(),
    );
    await widgetTester.openKeyboard(height: _keyboardHeight);

    expect(widgetTester.content.top, _screen.top);
    expect(widgetTester.content.bottom, _keyboardTop);
  });

  group('a tooltip stays at its target', () {
    Future<Rect> show(WidgetTester widgetTester, EasyDialog dialog) async {
      await widgetTester.showInNewApp(dialog);
      await widgetTester.openKeyboard(height: _keyboardHeight);

      return widgetTester.content;
    }

    EasyDialog create() => const SizedBox(
          key: dialogKey,
          width: 60.0,
          height: 40.0,
        ).tooltip(targetId: _targetId);

    testWidgets('without a background', (widgetTester) async {
      final usual = await show(widgetTester, create());

      expect(await show(widgetTester, create().avoidKeyboard()), usual);
    });

    testWidgets('with a background', (widgetTester) async {
      final usual = await show(widgetTester, create().fadeBackground());

      expect(
        await show(widgetTester, create().fadeBackground().avoidKeyboard()),
        usual,
      );
    });
  });

  testWidgets('is dragged above the keyboard within the bounds',
      (widgetTester) async {
    const duration = Duration(seconds: 1);
    final content = find.byKey(dialogKey);
    await widgetTester.showInNewApp(
      _positioned(EasyDialogPosition.bottom)
          .draggable(bounds: _screen)
          .avoidKeyboard(),
    );
    await widgetTester.openKeyboard(height: _keyboardHeight);

    await widgetTester.timedDrag(content, const Offset(0.0, 100.0), duration);
    await widgetTester.pumpAndSettle();
    expect(widgetTester.content.bottom, _keyboardTop);

    await widgetTester.timedDrag(content, const Offset(0.0, -100.0), duration);
    await widgetTester.pumpAndSettle();
    expect(widgetTester.content.bottom, lessThan(_keyboardTop));
  });
}

/// Where the parts of a dialog are on the screen.
@immutable
class _Geometry {
  final Rect content;
  final Rect shell;
  final List<Rect> backgrounds;

  const _Geometry({
    required this.content,
    required this.shell,
    required this.backgrounds,
  });

  @override
  int get hashCode => Object.hash(content, shell, Object.hashAll(backgrounds));

  @override
  bool operator ==(Object other) =>
      other is _Geometry &&
      other.content == content &&
      other.shell == shell &&
      listEquals(other.backgrounds, backgrounds);

  _Geometry lifted(double height) => _Geometry(
        content: content.translate(0.0, -height),
        shell: shell.translate(0.0, -height),
        backgrounds: backgrounds,
      );

  @override
  String toString() =>
      'content: $content, shell: $shell, backgrounds: $backgrounds';
}

extension on WidgetTester {
  Rect get content => getRect(find.byKey(dialogKey));

  _Geometry get geometry {
    final backgrounds = find.byType(EasyFullScreenBlur);
    final shell = find.ancestor(
      of: find.byKey(dialogKey),
      matching: find.byWidgetPredicate(
        (widget) => widget is ClipRRect || widget is DecoratedBox,
      ),
    );

    return _Geometry(
      content: content,
      shell: getRect(shell.first),
      backgrounds: [
        for (var i = 0; i < widgetList(backgrounds).length; i++)
          getRect(backgrounds.at(i)),
      ],
    );
  }

  Future<void> openKeyboard({required double height}) async {
    view.viewInsets = FakeViewPadding(bottom: height);
    await pumpAndSettle();
  }

  Future<void> showInNewApp(EasyDialog dialog) async {
    view.viewInsets = FakeViewPadding.zero;
    // The state has a global key, otherwise it is moved to the new application.
    await pumpWidget(const SizedBox());
    await pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: const Scaffold(
          body: Center(
            child: EasyTooltipTarget(
              id: _targetId,
              child: SizedBox(width: 80.0, height: 40.0),
            ),
          ),
        ),
      ),
    );
    dialog.show();
    await pumpAndSettle();
  }
}
