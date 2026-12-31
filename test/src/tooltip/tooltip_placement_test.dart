import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

const _targetId = 'target';
const _targetRect = Rect.fromLTWH(300.0, 300.0, 50.0, 40.0);
const _contentSize = Size(60.0, 30.0);
const _screenSize = Size(800.0, 600.0);
const _backgroundKey = ValueKey('background');
const _frame = Duration(milliseconds: 16);

const _target = EasyTooltipTarget(id: _targetId, child: SizedBox.expand());

Widget _app(Widget home, {GlobalKey<NavigatorState>? navigatorKey}) =>
    MaterialApp(
      navigatorKey: navigatorKey,
      builder: FlutterEasyDialogs.builder(),
      home: home,
    );

Widget _positioned({Rect rect = _targetRect, Widget child = _target}) => Stack(
      children: [Positioned.fromRect(rect: rect, child: child)],
    );

Widget _aligned(Alignment alignment) => Align(
      alignment: alignment,
      child: const SizedBox.square(dimension: 40.0, child: _target),
    );

TooltipDialog _tooltip({
  Size size = _contentSize,
  Object targetId = _targetId,
  Alignment alignment = TooltipDialog.defaultAlignment,
}) =>
    _content(size).tooltip(targetId: targetId, alignment: alignment);

/// It is visible for `hitTestable`, unlike an empty box.
Widget _content(Size size) => SizedBox.fromSize(
      key: dialogKey,
      size: size,
      child: const ColoredBox(color: Colors.black),
    );

/// A tooltip with the content that is changed without the application.
TooltipDialog _resizable(
  ValueNotifier<Size> size, {
  Alignment alignment = TooltipDialog.defaultAlignment,
  EasyDialogAnimationConfiguration animationConfiguration =
      TooltipDialog.defaultAnimationConfiguration,
}) =>
    ValueListenableBuilder(
      valueListenable: size,
      builder: (_, size, __) => _content(size),
    ).tooltip(
      targetId: _targetId,
      alignment: alignment,
      animationConfiguration: animationConfiguration,
    );

ValueNotifier<T> _notifier<T>(T value) {
  final notifier = ValueNotifier(value);
  addTearDown(notifier.dispose);

  return notifier;
}

ScrollController _scrollController() {
  final controller = ScrollController();
  addTearDown(controller.dispose);

  return controller;
}

extension on WidgetTester {
  Rect get shown => getRect(find.byKey(dialogKey));

  /// The part of the tooltip that `expansion` has already revealed.
  Rect get shownClip => getRect(
        find
            .ancestor(
              of: find.byKey(dialogKey),
              matching: find.byType(ClipRect),
            )
            .first,
      );

  void resize(Size size) {
    addTearDown(view.reset);
    view
      ..devicePixelRatio = 1.0
      ..physicalSize = size;
  }

  Future<void> hideTooltip() async {
    FlutterEasyDialogs.hide(id: _targetId, instantly: true);
    await pumpAndSettle();
  }
}

void main() {
  group('the target is changed in the frame of show', () {
    testWidgets('scrolled', (widgetTester) async {
      final scroll = _scrollController();
      await widgetTester.pumpWidget(
        _app(
          ListView(
            controller: scroll,
            children: const [
              SizedBox(height: 550.0),
              SizedBox(height: 40.0, child: _target),
              SizedBox(height: 2000.0),
            ],
          ),
        ),
      );

      scroll.jumpTo(545.0);
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      // There is no space above the target at its new place.
      expect(widgetTester.shown.top, 45.0);
    });

    testWidgets('moved', (widgetTester) async {
      const start = Rect.fromLTWH(0.0, 5.0, 20.0, 20.0);
      const end = Rect.fromLTWH(400.0, 550.0, 20.0, 20.0);
      final rect = _notifier(start);
      await widgetTester.pumpWidget(
        _app(
          ValueListenableBuilder(
            valueListenable: rect,
            builder: (_, rect, __) => _positioned(rect: rect),
          ),
        ),
      );

      rect.value = end;
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottomCenter, end.topCenter);
    });

    testWidgets('the id is given to another one', (widgetTester) async {
      final selected = _notifier(0);
      await widgetTester.pumpWidget(
        _app(
          ValueListenableBuilder(
            valueListenable: selected,
            builder: (_, selected, __) => Column(
              children: [
                const SizedBox(height: 100.0),
                for (var i = 0; i < 2; i++)
                  EasyTooltipTarget(
                    id: i == selected ? _targetId : i,
                    child: const SizedBox.square(dimension: 50.0),
                  ),
              ],
            ),
          ),
        ),
      );

      selected.value = 1;
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottom, 150.0);
    });

    testWidgets('remounted', (widgetTester) async {
      final generation = _notifier(0);
      await widgetTester.pumpWidget(
        _app(
          _positioned(
            child: ValueListenableBuilder(
              valueListenable: generation,
              builder: (_, generation, __) =>
                  KeyedSubtree(key: ValueKey(generation), child: _target),
            ),
          ),
        ),
      );

      generation.value++;
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottom, _targetRect.top);
    });

    testWidgets('one more is mounted', (widgetTester) async {
      final isAdded = _notifier(false);
      await widgetTester.pumpWidget(
        _app(
          Row(
            children: [
              const SizedBox.square(dimension: 100.0, child: _target),
              ValueListenableBuilder(
                valueListenable: isAdded,
                builder: (_, isAdded, __) => SizedBox.square(
                  dimension: 100.0,
                  child: isAdded ? _target : null,
                ),
              ),
            ],
          ),
        ),
      );

      isAdded.value = true;
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.center.dx, 150.0);
    });

    testWidgets('the same screen is pushed', (widgetTester) async {
      const pushedRect = Rect.fromLTWH(100.0, 100.0, 50.0, 40.0);
      final navigatorKey = GlobalKey<NavigatorState>();
      await widgetTester.pumpWidget(
        _app(_positioned(), navigatorKey: navigatorKey),
      );

      navigatorKey.currentState!
          .push(
            MaterialPageRoute<void>(
              builder: (_) => Material(child: _positioned(rect: pushedRect)),
            ),
          )
          .ignore();
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottomCenter, pushedRect.topCenter);
    });

    testWidgets('mounted together with the tooltip it is inside of',
        (widgetTester) async {
      final isMounted = _notifier(false);
      await widgetTester.pumpWidget(
        _app(
          _positioned(
            child: ValueListenableBuilder(
              valueListenable: isMounted,
              builder: (_, isMounted, __) =>
                  isMounted ? _target : const SizedBox.shrink(),
            ),
          ),
        ),
      );
      const outerSize = 30.0;

      isMounted.value = true;
      const EasyTooltipTarget(
        id: 'inner',
        child: SizedBox.square(dimension: outerSize),
      ).tooltip(targetId: _targetId).show();
      _tooltip(targetId: 'inner').show();
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.shown.bottomCenter,
        _targetRect.topCenter - const Offset(0.0, outerSize),
      );
    });
  });

  group('the target is unmounted', () {
    testWidgets('with its page, the content is animated', (widgetTester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await widgetTester.pumpWidget(
        _app(const SizedBox(), navigatorKey: navigatorKey),
      );
      navigatorKey.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => _positioned()))
          .ignore();
      await widgetTester.pumpAndSettle();
      const CircularProgressIndicator().tooltip(targetId: _targetId).show();
      await widgetTester.pump(const Duration(seconds: 1));

      navigatorKey.currentState!.pop();

      for (var i = 0; i < 60; i++) {
        await widgetTester.pump(_frame);
        expect(widgetTester.takeException(), isNull);
      }

      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('while the content is resized', (widgetTester) async {
      final size = _notifier(_contentSize);
      await widgetTester.pumpWidget(_app(_positioned()));
      _resizable(size).show();
      await widgetTester.pumpAndSettle();

      size.value *= 2.0;
      await widgetTester.pumpWidget(_app(const SizedBox()));
      await widgetTester.pumpAndSettle();

      expect(widgetTester.takeException(), isNull);
      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('during the expansion', (widgetTester) async {
      await widgetTester.pumpWidget(_app(_positioned()));
      _tooltip().expansion().show();
      await widgetTester.pump();
      await widgetTester.pump(const Duration(milliseconds: 50));

      await widgetTester.pumpWidget(_app(const SizedBox()), duration: _frame);
      await widgetTester.pumpAndSettle();

      expect(widgetTester.takeException(), isNull);
      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });
  });

  group('the target is not painted', () {
    Widget tabs({required int index}) => _app(
          IndexedStack(
            index: index,
            children: [const SizedBox.expand(), _positioned()],
          ),
        );

    testWidgets('the tooltip is waiting without new frames',
        (widgetTester) async {
      await widgetTester.pumpWidget(tabs(index: 0));
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      expect(find.byKey(dialogKey).hitTestable(), findsNothing);

      await widgetTester.pumpWidget(tabs(index: 1));
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey).hitTestable(), findsOneWidget);
      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
    });

    testWidgets('and unmounted, the tooltip is hidden', (widgetTester) async {
      await widgetTester.pumpWidget(tabs(index: 0));
      _tooltip().show();
      await widgetTester.pumpAndSettle();

      await widgetTester.pumpWidget(_app(const SizedBox()));
      await widgetTester.pumpAndSettle();

      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('its page is covered', (widgetTester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await widgetTester.pumpWidget(
        _app(_positioned(), navigatorKey: navigatorKey),
      );
      navigatorKey.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()))
          .ignore();
      await widgetTester.pumpAndSettle();

      _tooltip().show();
      await widgetTester.pumpAndSettle();
      navigatorKey.currentState!.pop();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
    });

    testWidgets('it is scrolled away and kept alive', (widgetTester) async {
      for (final alignment in [Alignment.topCenter, Alignment.centerRight]) {
        final scroll = _scrollController();
        final size = _notifier(_contentSize);
        await widgetTester.pumpWidget(
          _app(
            ListView.builder(
              key: ValueKey(alignment),
              controller: scroll,
              itemExtent: 200.0,
              itemCount: 50,
              itemBuilder: (_, index) =>
                  index == 1 ? const _KeptAlive() : const SizedBox(),
            ),
          ),
        );
        _resizable(size, alignment: alignment).show();
        await widgetTester.pumpAndSettle();
        final before = widgetTester.shown;

        scroll.jumpTo(5000.0);
        await widgetTester.pumpAndSettle();
        size.value *= 2.0;
        await widgetTester.pumpAndSettle();
        size.value = _contentSize;
        scroll.jumpTo(0.0);
        await widgetTester.pumpAndSettle();

        expect(widgetTester.takeException(), isNull, reason: '$alignment');
        expect(widgetTester.shown, before, reason: '$alignment');

        await widgetTester.hideTooltip();
      }
    });
  });

  group('the tooltip is not a frame late', () {
    const wide = Size(200.0, 30.0);

    /// Every frame is compared with the tooltip that is shown in the same
    /// window.
    Future<void> expectSamePlaces(
      WidgetTester widgetTester, {
      required Alignment target,
      required List<Size> windows,
    }) async {
      final expected = <Rect>[];

      for (final window in windows) {
        widgetTester.resize(window);
        await widgetTester.pumpWidget(_app(_aligned(target)));
        _tooltip(size: wide).show();
        await widgetTester.pumpAndSettle();
        expected.add(widgetTester.shown);
        await widgetTester.hideTooltip();
      }

      widgetTester.resize(windows.first);
      await widgetTester.pump();
      _tooltip(size: wide).show();
      await widgetTester.pumpAndSettle();
      final actual = <Rect>[];

      for (final window in windows) {
        widgetTester.resize(window);
        await widgetTester.pump(_frame);
        actual.add(widgetTester.shown);
      }

      expect(actual, expected);
      expect(expected.toSet().length, greaterThan(1));
    }

    const portrait = Size(400.0, 800.0);
    const landscape = Size(800.0, 400.0);

    testWidgets('after a rotation', (widgetTester) async {
      await expectSamePlaces(
        widgetTester,
        target: const Alignment(0.7, 0.0),
        windows: const [portrait, landscape, portrait],
      );
    });

    testWidgets('after a rotation that changes the side', (widgetTester) async {
      await expectSamePlaces(
        widgetTester,
        target: const Alignment(0.7, -0.88),
        windows: const [portrait, landscape, portrait],
      );
    });

    testWidgets('while the window is resized', (widgetTester) async {
      await expectSamePlaces(
        widgetTester,
        target: const Alignment(0.7, 0.0),
        windows: [
          for (var width = 700.0; width > 300.0; width -= 10.0)
            Size(width, _screenSize.height),
        ],
      );
    });

    testWidgets('while scrolling, it is not laid out', (widgetTester) async {
      const top = 300.0;
      final scroll = _scrollController();
      var layouts = 0;
      await widgetTester.pumpWidget(
        _app(
          ListView(
            controller: scroll,
            children: const [
              SizedBox(height: top),
              SizedBox(height: 40.0, child: _target),
              SizedBox(height: 2000.0),
            ],
          ),
        ),
      );
      CustomSingleChildLayout(
        delegate: _LayoutProbe(onLayout: () => layouts++),
        child: SizedBox.fromSize(key: dialogKey, size: _contentSize),
      ).tooltip(targetId: _targetId).show();
      await widgetTester.pumpAndSettle();
      expect(layouts, greaterThan(0));
      layouts = 0;

      for (var offset = 10.0; offset <= 250.0; offset += 10.0) {
        scroll.jumpTo(offset);
        await widgetTester.pump(_frame);
        expect(widgetTester.shown.bottom, top - offset);
      }

      expect(layouts, 0);
    });

    testWidgets('while the content grows', (widgetTester) async {
      final size = _notifier(_contentSize);
      await widgetTester.pumpWidget(_app(_aligned(Alignment.centerRight)));
      _resizable(size).show();
      await widgetTester.pumpAndSettle();
      final right = _screenSize.width - TooltipDialog.screenMargin.right;

      for (var i = 0; i < 20; i++) {
        size.value += const Offset(10.0, 0.0);
        await widgetTester.pump(_frame);
        expect(widgetTester.shown.right, right);
      }
    });
  });

  testWidgets('decorations know the new side after a rotation',
      (widgetTester) async {
    final alignments = <Alignment>[];
    widgetTester.resize(const Size(400.0, 800.0));
    await widgetTester.pumpWidget(_app(_aligned(const Alignment(0.0, -0.85))));
    _tooltip().decorate(
      EasyDialogDecoration<TooltipDialog>.builder((context, dialog) {
        alignments.add(dialog.alignmentOf(context));

        return dialog.content;
      }),
    ).show();
    await widgetTester.pumpAndSettle();
    expect(alignments.last, Alignment.topCenter);

    widgetTester.resize(const Size(800.0, 400.0));
    await widgetTester.pumpAndSettle();
    expect(alignments.last, Alignment.bottomCenter);
  });

  testWidgets('the side does not change with the keyboard',
      (widgetTester) async {
    const target = Rect.fromLTWH(100.0, 60.0, 200.0, 40.0);
    const keyboardHeight = 300.0;
    const bottomPadding = 34.0;
    const step = 20.0;
    widgetTester.resize(const Size(400.0, 800.0));

    // The keyboard covers the bottom safe area.
    void openKeyboard({required double height}) {
      widgetTester.view
        ..viewInsets = FakeViewPadding(bottom: height)
        ..padding = FakeViewPadding(
          bottom: math.max(0.0, bottomPadding - height),
        );
    }

    openKeyboard(height: 0.0);
    await widgetTester.pumpWidget(_app(_positioned(rect: target)));
    _tooltip(size: const Size(60.0, 100.0)).expansion().show();
    await widgetTester.pump();

    for (var height = 0.0; height <= keyboardHeight; height += step) {
      openKeyboard(height: height);
      await widgetTester.pump(_frame);
      expect(widgetTester.shownClip.top, target.bottom, reason: '$height');
    }

    await widgetTester.pumpAndSettle();
    expect(widgetTester.shown.top, target.bottom);

    FlutterEasyDialogs.hide(id: _targetId);

    for (var height = keyboardHeight; height >= 0.0; height -= step * 2.0) {
      openKeyboard(height: height);
      await widgetTester.pump(_frame);
      expect(widgetTester.shownClip.top, target.bottom, reason: '$height');
    }

    await widgetTester.pumpAndSettle();
  });

  testWidgets('displayed on the second frame', (widgetTester) async {
    await widgetTester.pumpWidget(_app(_positioned()));
    final visible = find.byKey(dialogKey).hitTestable();

    _tooltip().show();
    await widgetTester.pump();
    expect(visible, findsNothing);

    await widgetTester.pump();
    expect(visible, findsOneWidget);
    expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);

    await widgetTester.pumpAndSettle();
  });

  testWidgets('no target, the application controls the animation',
      (widgetTester) async {
    final size = _notifier(_contentSize);
    final animation = AnimationController(vsync: const TestVSync());
    addTearDown(animation.dispose);
    await widgetTester.pumpWidget(_app(const SizedBox()));

    _resizable(
      size,
      animationConfiguration:
          EasyDialogAnimationConfiguration.withController(animation),
    ).show();
    await widgetTester.pump();
    expect(widgetTester.takeException(), isFlutterError);

    await widgetTester.pump();
    size.value *= 2.0;
    await widgetTester.pumpAndSettle();
    expect(widgetTester.takeException(), isNull);
    expect(find.byKey(dialogKey), findsNothing);
    // It is the application that hides the dialog.
    expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);
  });

  testWidgets('tooltips inside each other', (widgetTester) async {
    const size = 12.0;
    await widgetTester.pumpWidget(_app(_positioned()));

    for (final (id, targetId) in [('b', _targetId), ('c', 'b')]) {
      EasyTooltipTarget(id: id, child: const SizedBox.square(dimension: size))
          .tooltip(targetId: targetId)
          .show();
    }

    _tooltip(targetId: 'c').show();
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.shown.bottomCenter,
      _targetRect.topCenter - const Offset(0.0, size * 2),
    );
  });

  group('follow is called', () {
    Future<EasyDialog> showFollowed(WidgetTester widgetTester) async {
      await widgetTester.pumpWidget(_app(_positioned()));
      final tooltip = _tooltip();
      final content = tooltip.follow(tooltip.content);

      final dialog = tooltip.decorate(
        EasyDialogDecoration.builder(
          (_, __) => SizedBox.expand(key: _backgroundKey, child: content),
        ),
      )..show();
      await widgetTester.pumpAndSettle();

      return dialog;
    }

    testWidgets('before show', (widgetTester) async {
      await showFollowed(widgetTester);

      expect(
        widgetTester.getRect(find.byKey(_backgroundKey)),
        Offset.zero & _screenSize,
      );
      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
    });

    testWidgets('before show, the dialog is shown again', (widgetTester) async {
      final dialog = await showFollowed(widgetTester);
      dialog.hide();
      await widgetTester.pumpAndSettle();
      dialog.show();
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getRect(find.byKey(_backgroundKey)),
        Offset.zero & _screenSize,
      );
      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
    });

    testWidgets('before show, the target is unmounted', (widgetTester) async {
      await showFollowed(widgetTester);

      await widgetTester.pumpWidget(_app(const SizedBox()));
      await widgetTester.pumpAndSettle();

      expect(widgetTester.takeException(), isNull);
      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('before show, the target is unmounted during hiding',
        (widgetTester) async {
      await showFollowed(widgetTester);

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpWidget(_app(const SizedBox()));
      await widgetTester.pump(_frame);
      expect(widgetTester.takeException(), isNull);
      expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);

      await widgetTester.pumpAndSettle();
      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('before show inside of a padding, it can be tapped',
        (widgetTester) async {
      await widgetTester.pumpWidget(_app(_positioned()));
      final tooltip = _tooltip();
      final content = tooltip.follow(tooltip.content);

      tooltip
          .decorate(
            EasyDialogDecoration.builder(
              (_, __) => Padding(
                padding: EdgeInsets.only(top: _targetRect.top),
                child: content,
              ),
            ),
          )
          .show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
      expect(find.byKey(dialogKey).hitTestable(), findsOneWidget);
    });

    testWidgets('inside of a padding that leaves less space',
        (widgetTester) async {
      const target = Rect.fromLTWH(300.0, 240.0, 50.0, 40.0);
      await widgetTester.pumpWidget(_app(_positioned(rect: target)));
      _tooltip(size: const Size(60.0, 260.0))
          .decorate(
            EasyDialogDecoration<TooltipDialog>.builder(
              (_, dialog) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 180.0),
                child: dialog.follow(dialog.content),
              ),
            ),
          )
          .show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.topCenter, target.bottomCenter);
    });

    testWidgets('inside of a padding', (widgetTester) async {
      final size = _notifier(_contentSize);
      await widgetTester.pumpWidget(_app(_positioned()));
      _resizable(size, alignment: Alignment.topLeft)
          .decorate(
            EasyDialogDecoration<TooltipDialog>.builder(
              (_, dialog) => Padding(
                padding: const EdgeInsets.all(50.0),
                child: dialog.follow(dialog.content),
              ),
            ),
          )
          .show();
      await widgetTester.pumpAndSettle();
      expect(widgetTester.shown.bottomLeft, _targetRect.topLeft);

      // It still fits the screen.
      size.value = const Size(480.0, 30.0);
      await widgetTester.pumpAndSettle();
      expect(widgetTester.shown.bottomLeft, _targetRect.topLeft);
    });

    testWidgets('inside of a lookup boundary', (widgetTester) async {
      await widgetTester.pumpWidget(_app(_positioned()));
      _tooltip()
          .fadeBackground()
          .decorate(
            EasyDialogDecoration.builder(
              (_, dialog) => LookupBoundary(child: dialog.content),
            ),
          )
          .show();
      await widgetTester.pumpAndSettle();

      expect(widgetTester.shown.bottomCenter, _targetRect.topCenter);
    });
  });
}

class _KeptAlive extends StatefulWidget {
  const _KeptAlive();

  @override
  State<_KeptAlive> createState() => _KeptAliveState();
}

class _KeptAliveState extends State<_KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _aligned(Alignment.center);
  }
}

class _LayoutProbe extends SingleChildLayoutDelegate {
  final VoidCallback onLayout;

  _LayoutProbe({required this.onLayout});

  @override
  Size getSize(BoxConstraints constraints) {
    onLayout();

    return _contentSize;
  }

  @override
  bool shouldRelayout(_LayoutProbe oldDelegate) => false;
}
