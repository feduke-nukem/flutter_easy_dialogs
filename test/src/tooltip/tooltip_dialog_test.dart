import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

const _targetId = 'target';
const _targetKey = ValueKey('targetChild');
const _targetRect = Rect.fromLTWH(100.0, 200.0, 50.0, 50.0);
const _contentSize = Size(20.0, 10.0);
const _screen = Rect.fromLTWH(0.0, 0.0, 800.0, 600.0);

const _alignments = [
  Alignment.topLeft,
  Alignment.topCenter,
  Alignment.topRight,
  Alignment.centerLeft,
  Alignment.center,
  Alignment.centerRight,
  Alignment.bottomLeft,
  Alignment.bottomCenter,
  Alignment.bottomRight,
];

Widget _app({Widget? target}) => MaterialApp(
      builder: FlutterEasyDialogs.builder(),
      home: Scaffold(
        body: Stack(
          children: [
            Positioned.fromRect(
              rect: _targetRect,
              child: target ??
                  const EasyTooltipTarget(
                    id: _targetId,
                    child: SizedBox.expand(key: _targetKey),
                  ),
            ),
          ],
        ),
      ),
    );

TooltipDialog _tooltip({
  Alignment alignment = TooltipDialog.defaultAlignment,
  Offset offset = Offset.zero,
  EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
}) {
  return TooltipDialog(
    content: SizedBox.fromSize(key: dialogKey, size: _contentSize),
    targetId: _targetId,
    alignment: alignment,
    offset: offset,
    decoration: decoration,
  );
}

Offset _expectedTopLeft(Alignment alignment, {Offset offset = Offset.zero}) =>
    alignment.withinRect(_targetRect) -
    _tooltip(alignment: alignment).followerAnchor.alongSize(_contentSize) +
    offset;

void main() {
  testWidgets('show and hide', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    final dialog = _tooltip();
    FlutterEasyDialogs.show(dialog);
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsOneWidget);
    expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);

    FlutterEasyDialogs.hide(id: _targetId);
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsNothing);
    expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
  });

  testWidgets('follows the target when it is shown again',
      (widgetTester) async {
    final expected = _expectedTopLeft(TooltipDialog.defaultAlignment);

    Future<void> showAndHide(EasyDialog dialog) async {
      dialog.show();
      await widgetTester.pumpAndSettle();
      expect(widgetTester.getTopLeft(find.byKey(dialogKey)), expected);

      dialog.hide();
      await widgetTester.pumpAndSettle();
      expect(find.byKey(dialogKey), findsNothing);
    }

    await widgetTester.pumpWidget(_app());
    final dialog = _tooltip();
    await showAndHide(dialog);
    await showAndHide(dialog);
    await showAndHide(dialog.fade());
    await showAndHide(dialog.fadeBackground());
  });

  testWidgets('positioned relative to target for each alignment',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    for (final alignment in _alignments) {
      FlutterEasyDialogs.show(_tooltip(alignment: alignment));
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)),
        _expectedTopLeft(alignment),
        reason: '$alignment',
      );

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();
    }
  });

  testWidgets('offset is applied', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    const offset = Offset(5.0, -7.0);
    FlutterEasyDialogs.show(_tooltip(offset: offset));
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)),
      _expectedTopLeft(TooltipDialog.defaultAlignment, offset: offset),
    );
  });

  testWidgets('follows target while scrolling', (widgetTester) async {
    await widgetTester.pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(height: 300.0),
              const EasyTooltipTarget(
                id: _targetId,
                child: SizedBox(height: 50.0, key: _targetKey),
              ),
              const SizedBox(height: 1000.0),
            ],
          ),
        ),
      ),
    );

    FlutterEasyDialogs.show(_tooltip(alignment: Alignment.bottomCenter));
    await widgetTester.pumpAndSettle();

    final before = widgetTester.getTopLeft(find.byKey(dialogKey));
    expect(before.dy, 350.0);

    await widgetTester.drag(find.byType(ListView), const Offset(0.0, -100.0));
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)).dy,
      widgetTester.getBottomLeft(find.byKey(_targetKey)).dy,
    );
    expect(widgetTester.getTopLeft(find.byKey(dialogKey)).dy, lessThan(350.0));
  });

  testWidgets('scrolling does not dismiss on tap outside',
      (widgetTester) async {
    await widgetTester.pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(height: 300.0),
              const EasyTooltipTarget(
                id: _targetId,
                child: SizedBox(height: 50.0, key: _targetKey),
              ),
              const SizedBox(height: 1000.0),
            ],
          ),
        ),
      ),
    );

    FlutterEasyDialogs.show(
      _tooltip(decoration: const EasyDialogDismiss.tapOutside()),
    );
    await widgetTester.pumpAndSettle();

    await widgetTester.drag(find.byType(ListView), const Offset(0.0, -100.0));
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsOneWidget);
  });

  testWidgets('works with all animations', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    const animations = <EasyDialogAnimation<TooltipDialog>>[
      EasyDialogAnimation.fade(),
      EasyDialogAnimation.expansion(),
      EasyDialogAnimation.bounce(),
      EasyDialogAnimation.slideHorizontal(),
      EasyDialogAnimation.slideVertical(),
      EasyDialogAnimation.blurBackground(),
      EasyDialogAnimation.fadeBackground(),
    ];

    for (final (animation, alignment) in [
      for (final animation in animations)
        for (final alignment in [Alignment.topCenter, Alignment.centerLeft])
          (animation, alignment),
    ]) {
      FlutterEasyDialogs.show(
        _tooltip(
          alignment: alignment,
          decoration: const TooltipShell.bubble(
            padding: EdgeInsets.zero,
            arrowLength: 0.0,
          ).chained(animation),
        ),
      );
      await widgetTester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(dialogKey), findsOneWidget);
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)),
        _expectedTopLeft(alignment),
        reason: '$animation $alignment',
      );

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();
      expect(find.byKey(dialogKey), findsNothing, reason: '$animation');
    }
  });

  testWidgets('tap dismiss on tooltip, outside taps pass through',
      (widgetTester) async {
    var targetTaps = 0;
    await widgetTester.pumpWidget(
      _app(
        target: EasyTooltipTarget(
          id: _targetId,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => targetTaps++,
            child: const SizedBox.expand(key: _targetKey),
          ),
        ),
      ),
    );

    final result = FlutterEasyDialogs.show<int>(
      _tooltip(
        decoration: EasyDialogDismiss.tap(onDismissed: () => 1),
      ),
    );
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(_targetKey), warnIfMissed: false);
    expect(targetTaps, 1);
    expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);

    await widgetTester.tap(find.byKey(dialogKey), warnIfMissed: false);
    await widgetTester.pumpAndSettle();

    expect(await result, 1);
    expect(find.byKey(dialogKey), findsNothing);
  });

  testWidgets('tap outside dismisses, tap passes through to target',
      (widgetTester) async {
    var targetTaps = 0;
    await widgetTester.pumpWidget(
      _app(
        target: EasyTooltipTarget(
          id: _targetId,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => targetTaps++,
            child: const SizedBox.expand(key: _targetKey),
          ),
        ),
      ),
    );

    final result = FlutterEasyDialogs.show<int>(
      _tooltip(
        decoration: const TooltipShell.bubble().chained(
          EasyDialogDismiss.tapOutside(onDismissed: () => 2),
        ),
      ),
    );
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(dialogKey), warnIfMissed: false);
    await widgetTester.pumpAndSettle();
    expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);

    await widgetTester.tap(find.byKey(_targetKey), warnIfMissed: false);
    await widgetTester.pumpAndSettle();

    expect(targetTaps, 1);
    expect(await result, 2);
    expect(find.byKey(dialogKey), findsNothing);
  });

  testWidgets('target is not mounted - throws assertion error',
      (widgetTester) async {
    await widgetTester.pumpWidget(app());

    easyOverlayState.controller.show(_tooltip());
    await widgetTester.pump();

    expect(widgetTester.takeException(), isFlutterError);

    await widgetTester.pumpAndSettle();
    expect(easyOverlayState.controller.isShown(id: _targetId), isFalse);
  });

  testWidgets('target is mounted in the same frame', (widgetTester) async {
    await widgetTester.pumpWidget(_app(target: const SizedBox.expand()));

    _tooltip().show();
    await widgetTester.pumpWidget(_app());
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)),
      _expectedTopLeft(TooltipDialog.defaultAlignment),
    );
  });

  testWidgets('target is inside another tooltip', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    const EasyTooltipTarget(id: 'inner', child: SizedBox.square(dimension: 9.0))
        .tooltip(targetId: _targetId)
        .show();
    const SizedBox(key: dialogKey).tooltip(targetId: 'inner').show();
    await widgetTester.pumpAndSettle();

    expect(widgetTester.takeException(), isNull);
    expect(find.byKey(dialogKey), findsOneWidget);
    expect(FlutterEasyDialogs.isShown(id: 'inner'), isTrue);
  });

  testWidgets('expansion is attached to the target', (widgetTester) async {
    await widgetTester.pumpWidget(_app());
    const width = 100.0;

    for (final (alignment, left) in [
      (Alignment.topLeft, _targetRect.left),
      (Alignment.topRight, _targetRect.right - _contentSize.width),
      (Alignment.bottomLeft, _targetRect.left),
      (Alignment.bottomRight, _targetRect.right - _contentSize.width),
    ]) {
      _tooltip(alignment: alignment)
          .expansion()
          .decorate(
            EasyDialogDecoration.builder(
              (_, dialog) => SizedBox(width: width, child: dialog.content),
            ),
          )
          .show();
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)).dx,
        left,
        reason: '$alignment',
      );

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();
    }
  });

  testWidgets('a decoration follows the target from onInit',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());
    late final EasyDialog dialog;
    late final Widget content;

    dialog = _tooltip(
      decoration: EasyDialogDecoration.builder(
        (_, __) => SizedBox.expand(key: const ValueKey(0), child: content),
        onInit: () =>
            content = (dialog as TooltipDialog).follow(dialog.content),
      ),
    );
    dialog.show();
    await widgetTester.pumpAndSettle();

    expect(widgetTester.getRect(find.byKey(const ValueKey(0))), _screen);
  });

  testWidgets('target without FlutterEasyDialogs - throws',
      (widgetTester) async {
    await widgetTester.pumpWidget(
      const EasyTooltipTarget(id: _targetId, child: SizedBox()),
    );

    expect(widgetTester.takeException(), isFlutterError);
  });

  testWidgets('hidden when target is unmounted', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    FlutterEasyDialogs.show(
      _tooltip(decoration: const EasyDialogAnimation.expansion()),
    );
    await widgetTester.pumpAndSettle();
    expect(FlutterEasyDialogs.isShown(id: _targetId), isTrue);

    await widgetTester.pumpWidget(
      _app(target: const SizedBox.expand()),
    );
    await widgetTester.pumpAndSettle();

    expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    expect(find.byKey(dialogKey), findsNothing);
  });

  testWidgets('shifted to stay within the screen', (widgetTester) async {
    await widgetTester.pumpWidget(
      _app(
        target: const EasyTooltipTarget(
          id: _targetId,
          child: SizedBox.expand(),
        ),
      ),
    );
    // Target is 100..150, so the 400 wide tooltip centered on it would
    // start at -75.
    FlutterEasyDialogs.show(
      TooltipDialog(
        targetId: _targetId,
        content: const SizedBox(key: dialogKey, width: 400.0, height: 10.0),
        decoration: const TooltipShell.bubble(padding: EdgeInsets.zero),
      ),
    );
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)).dx,
      TooltipDialog.screenMargin.left,
    );
    // Arrow tip still touches the target.
    expect(
      widgetTester.getBottomLeft(find.byKey(dialogKey)).dy + 8.0,
      _targetRect.top,
    );
  });

  testWidgets('width is limited by the space next to the target',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    FlutterEasyDialogs.show(
      TooltipDialog(
        targetId: _targetId,
        alignment: Alignment.centerLeft,
        content: const SizedBox(key: dialogKey, width: 400.0, height: 10.0),
      ),
    );
    await widgetTester.pumpAndSettle();

    final rect = widgetTester.getRect(find.byKey(dialogKey));
    expect(rect.left, TooltipDialog.screenMargin.left);
    expect(rect.right, _targetRect.left);
  });

  testWidgets('the last mounted target with the same id is used',
      (widgetTester) async {
    Widget target(double left) => Positioned(
          left: left,
          top: 0.0,
          child: const EasyTooltipTarget(
            id: _targetId,
            child: SizedBox.square(dimension: 10.0),
          ),
        );

    await widgetTester.pumpWidget(_app());
    await widgetTester.pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: Stack(children: [target(100.0), target(300.0)]),
      ),
    );

    FlutterEasyDialogs.show(_tooltip(alignment: Alignment.bottomLeft));
    await widgetTester.pumpAndSettle();
    expect(widgetTester.getTopLeft(find.byKey(dialogKey)).dx, 300.0);

    FlutterEasyDialogs.hide(id: _targetId);
    await widgetTester.pumpAndSettle();

    await widgetTester.pumpWidget(
      MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: Stack(children: [target(100.0)]),
      ),
    );

    FlutterEasyDialogs.show(_tooltip(alignment: Alignment.bottomLeft));
    await widgetTester.pumpAndSettle();
    expect(widgetTester.getTopLeft(find.byKey(dialogKey)).dx, 100.0);
  });

  testWidgets('target id update re-registers the target', (widgetTester) async {
    await widgetTester.pumpWidget(
      _app(
        target: const EasyTooltipTarget(id: 'old', child: SizedBox.expand()),
      ),
    );
    await widgetTester.pumpWidget(_app());

    FlutterEasyDialogs.show(_tooltip());
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)),
      _expectedTopLeft(TooltipDialog.defaultAlignment),
    );
  });

  testWidgets('bubble shell', (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    const padding = EdgeInsets.all(4.0);
    const arrowLength = 6.0;
    FlutterEasyDialogs.show(
      _tooltip(
        decoration: const TooltipShell.bubble(
          padding: padding,
          arrowLength: arrowLength,
          side: BorderSide(),
          shadows: [BoxShadow()],
        ),
      ),
    );
    await widgetTester.pumpAndSettle();

    final bubble = find
        .ancestor(of: find.byKey(dialogKey), matching: find.byType(Padding))
        .first;
    const borderWidth = 1.0;

    expect(
      widgetTester.getSize(bubble),
      Size(
        _contentSize.width + padding.horizontal + borderWidth * 2,
        _contentSize.height + padding.vertical + borderWidth * 2 + arrowLength,
      ),
    );
    // Arrow tip touches the target.
    expect(
      widgetTester.getBottomLeft(bubble).dy,
      _targetRect.top,
    );
  });

  group('one template is shown several times', () {
    EasyDialog template() =>
        _tooltip().decorate(const EasyDialogDecoration.none());

    Future<void> hide(WidgetTester widgetTester) async {
      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();
    }

    testWidgets('every tooltip is hidden with its target',
        (widgetTester) async {
      await widgetTester.pumpWidget(_app());
      final tooltip = template();

      tooltip.fade().show();
      await widgetTester.pumpAndSettle();
      await hide(widgetTester);

      tooltip.fade().show();
      await widgetTester.pumpAndSettle();
      await widgetTester.pumpWidget(_app(target: const SizedBox.expand()));
      await widgetTester.pumpAndSettle();

      expect(FlutterEasyDialogs.isShown(id: _targetId), isFalse);
    });

    testWidgets('a background does not affect the next tooltip',
        (widgetTester) async {
      await widgetTester.pumpWidget(_app());
      final tooltip = template();

      tooltip.fadeBackground().show();
      await widgetTester.pumpAndSettle();
      await hide(widgetTester);

      tooltip.fade().show();
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)),
        _expectedTopLeft(TooltipDialog.defaultAlignment),
      );
    });
  });

  testWidgets('several backgrounds cover the whole screen',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    _tooltip().blurBackground().fadeBackground().show();
    await widgetTester.pumpAndSettle();

    final backgrounds = find.byType(BackdropFilter);
    expect(backgrounds, findsNWidgets(2));

    for (final background in backgrounds.evaluate()) {
      final box = background.renderObject! as RenderBox;
      expect(box.localToGlobal(Offset.zero) & box.size, _screen);
    }

    expect(
      widgetTester.getTopLeft(find.byKey(dialogKey)),
      _expectedTopLeft(TooltipDialog.defaultAlignment),
    );
  });

  testWidgets('a background is animated together with the tooltip',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    for (final animation in const <EasyDialogAnimation>[
      EasyDialogAnimation.slideHorizontal(),
      EasyDialogAnimation.slideVertical(),
      EasyDialogAnimation.bounce(),
      EasyDialogAnimation.expansion(),
    ]) {
      _tooltip().fadeBackground().decorate(animation).show();
      await widgetTester.pump();
      await widgetTester.pump(const Duration(milliseconds: 100));
      expect(widgetTester.takeException(), isNull, reason: '$animation');
      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)),
        offsetMoreOrLessEquals(
          _expectedTopLeft(TooltipDialog.defaultAlignment),
        ),
        reason: '$animation',
      );
      await widgetTester.pumpAndSettle();

      expect(
        widgetTester.getTopLeft(find.byKey(dialogKey)),
        _expectedTopLeft(TooltipDialog.defaultAlignment),
      );

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();
    }
  });

  testWidgets('a background fades out without the target',
      (widgetTester) async {
    await widgetTester.pumpWidget(_app());

    _tooltip().fadeBackground().show();
    await widgetTester.pumpAndSettle();

    FlutterEasyDialogs.hide(id: _targetId);
    await widgetTester.pumpWidget(_app(target: const SizedBox.expand()));
    await widgetTester.pump(const Duration(milliseconds: 100));
    expect(find.byType(BackdropFilter), findsOneWidget);

    await widgetTester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  group('no space on the side of the target', () {
    const top = Rect.fromLTWH(300.0, 10.0, 50.0, 40.0);
    const bottom = Rect.fromLTWH(300.0, 550.0, 50.0, 40.0);
    const size = Size(60.0, 30.0);

    Widget appWith(Rect target, {EdgeInsets padding = EdgeInsets.zero}) =>
        MediaQuery(
          data: MediaQueryData(size: _screen.size, padding: padding),
          child: MaterialApp(
            builder: FlutterEasyDialogs.builder(),
            home: Stack(
              children: [
                Positioned.fromRect(
                  rect: target,
                  child: const EasyTooltipTarget(
                    id: _targetId,
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        );

    TooltipDialog tooltip({
      Alignment alignment = TooltipDialog.defaultAlignment,
      Offset offset = Offset.zero,
      Widget? child,
    }) =>
        SizedBox.fromSize(key: dialogKey, size: size, child: child).tooltip(
          targetId: _targetId,
          alignment: alignment,
          offset: offset,
        );

    Rect shown(WidgetTester widgetTester) =>
        widgetTester.getRect(find.byKey(dialogKey));

    testWidgets('shown on the opposite one', (widgetTester) async {
      for (final (target, alignment) in [
        (top, Alignment.topLeft),
        (top, Alignment.topCenter),
        (top, Alignment.topRight),
        (bottom, Alignment.bottomLeft),
        (bottom, Alignment.bottomCenter),
        (bottom, Alignment.bottomRight),
      ]) {
        await widgetTester.pumpWidget(appWith(target));
        tooltip(alignment: alignment, offset: const Offset(3.0, 5.0)).show();
        await widgetTester.pumpAndSettle();

        final opposite = Alignment(alignment.x, -alignment.y);
        final anchor = tooltip(alignment: opposite).followerAnchor;
        // The gap between the tooltip and the target is the same.
        final offset = const Offset(3.0, -5.0);

        expect(
          shown(widgetTester).topLeft,
          opposite.withinRect(target) - anchor.alongSize(size) + offset,
          reason: '$alignment',
        );

        FlutterEasyDialogs.hide(id: _targetId);
        await widgetTester.pumpAndSettle();
      }
    });

    testWidgets('stays if there is no space on both', (widgetTester) async {
      const target = Rect.fromLTWH(300.0, 20.0, 50.0, 560.0);
      await widgetTester.pumpWidget(appWith(target));

      tooltip().show();
      await widgetTester.pumpAndSettle();

      expect(shown(widgetTester).bottom, target.top);
    });

    testWidgets('the safe area is not a free space', (widgetTester) async {
      const target = Rect.fromLTWH(300.0, 60.0, 50.0, 40.0);

      await widgetTester.pumpWidget(appWith(target));
      tooltip().show();
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).bottom, target.top);

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();

      await widgetTester.pumpWidget(
        appWith(target, padding: const EdgeInsets.only(top: 30.0)),
      );
      tooltip().show();
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).top, target.bottom);
    });

    testWidgets('the arrow points at the target', (widgetTester) async {
      await widgetTester.pumpWidget(appWith(top));

      tooltip()
          .decorate(const TooltipShell.bubble(padding: EdgeInsets.all(4.0)))
          .show();
      await widgetTester.pumpAndSettle();

      final bubble = find.ancestor(
        of: find.byKey(dialogKey),
        matching: find.byType(CustomPaint),
      );
      const arrowLength = 8.0;

      expect(widgetTester.getTopLeft(bubble.first).dy, top.bottom);
      expect(shown(widgetTester).top, top.bottom + arrowLength + 4.0);
      expect(bubble.first, paints..path(includes: [const Offset(34.0, 2.0)]));
    });

    testWidgets('the side does not change while the tooltip is animated',
        (widgetTester) async {
      for (final animation in const <EasyDialogAnimation>[
        EasyDialogAnimation.expansion(),
        EasyDialogAnimation.expansion(curve: Curves.elasticOut),
        EasyDialogAnimation.fade(),
      ]) {
        await widgetTester.pumpWidget(appWith(top));
        tooltip()
            .decorate(const TooltipShell.bubble())
            .decorate(animation)
            .show();
        await widgetTester.pump();
        final places = <Rect>{};

        for (var i = 0; i < 25; i++) {
          await widgetTester.pump(const Duration(milliseconds: 10));
          places.add(shown(widgetTester));
        }

        FlutterEasyDialogs.hide(id: _targetId);
        await widgetTester.pump();

        for (var i = 0; i < 15; i++) {
          await widgetTester.pump(const Duration(milliseconds: 10));
          places.add(shown(widgetTester));
        }

        await widgetTester.pumpAndSettle();

        expect(places, hasLength(1), reason: '$animation');
        expect(places.single.top, greaterThan(top.bottom));
      }
    });

    testWidgets('the side does not change with the content',
        (widgetTester) async {
      const target = Rect.fromLTWH(300.0, 60.0, 50.0, 40.0);
      final height = ValueNotifier(80.0);
      addTearDown(height.dispose);
      await widgetTester.pumpWidget(appWith(target));

      ValueListenableBuilder(
        valueListenable: height,
        builder: (_, height, __) => SizedBox(key: dialogKey, height: height),
      ).tooltip(targetId: _targetId).show();
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).top, target.bottom);

      height.value = 10.0;
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).size.height, 10.0);
      expect(shown(widgetTester).top, target.bottom);
    });

    testWidgets('chosen again when the screen is resized',
        (widgetTester) async {
      addTearDown(widgetTester.view.reset);
      widgetTester.view.devicePixelRatio = 1.0;
      widgetTester.view.physicalSize = const Size(800.0, 600.0);

      await widgetTester.pumpWidget(appWith(bottom));
      tooltip(alignment: Alignment.bottomCenter).show();
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).bottom, bottom.top);

      widgetTester.view.physicalSize = const Size(800.0, 900.0);
      await widgetTester.pumpAndSettle();
      expect(shown(widgetTester).top, bottom.bottom);
    });

    testWidgets('the content is created once', (widgetTester) async {
      await widgetTester.pumpWidget(appWith(top));
      var inits = 0;
      var builds = 0;

      tooltip(child: _Probe(onInit: () => inits++, onBuild: () => builds++))
          .decorate(const TooltipShell.bubble())
          .show();
      await widgetTester.pumpAndSettle();

      expect((inits, builds), (1, 1));
    });

    testWidgets('a custom shell knows the side', (widgetTester) async {
      final alignments = <Alignment>[];

      EasyDialog shell(EasyDialog dialog) => dialog.decorate(
            EasyDialogDecoration<TooltipDialog>.builder((context, dialog) {
              alignments.add(dialog.alignmentOf(context));

              return dialog.content;
            }),
          );

      await widgetTester.pumpWidget(appWith(top));
      shell(tooltip()).show();
      await widgetTester.pumpAndSettle();
      expect(alignments.last, Alignment.bottomCenter);

      FlutterEasyDialogs.hide(id: _targetId);
      await widgetTester.pumpAndSettle();

      // The background covers the whole screen, it has no side.
      shell(tooltip().fadeBackground()).show();
      await widgetTester.pumpAndSettle();
      expect(alignments.last, Alignment.topCenter);
    });
  });

  test('bubble arrow side and alignment', () {
    expect(
      TooltipBubbleBorder.arrowSideOf(Alignment.topCenter),
      AxisDirection.down,
    );
    expect(
      TooltipBubbleBorder.arrowSideOf(Alignment.bottomLeft),
      AxisDirection.up,
    );
    expect(
      TooltipBubbleBorder.arrowSideOf(Alignment.centerLeft),
      AxisDirection.right,
    );
    expect(
      TooltipBubbleBorder.arrowSideOf(Alignment.centerRight),
      AxisDirection.left,
    );
    expect(TooltipBubbleBorder.arrowSideOf(Alignment.center), isNull);

    expect(TooltipBubbleBorder.arrowAlignmentOf(Alignment.topLeft), -1.0);
    expect(TooltipBubbleBorder.arrowAlignmentOf(Alignment.centerLeft), 0.0);
  });

  test('bubble border path contains arrow tip', () {
    const border = TooltipBubbleBorder(
      arrowSide: AxisDirection.down,
      arrowLength: 10.0,
      arrowBaseWidth: 10.0,
    );
    const rect = Rect.fromLTWH(0.0, 0.0, 100.0, 60.0);
    final path = border.getOuterPath(rect);

    expect(border.dimensions, const EdgeInsets.only(bottom: 10.0));
    expect(path.contains(const Offset(50.0, 55.0)), isTrue);
    expect(path.contains(const Offset(5.0, 55.0)), isFalse);
    expect(border.scale(2.0), isA<TooltipBubbleBorder>());
  });

  test('clone', () {
    final dialog = TooltipDialog(
      content: const SizedBox.shrink(),
      targetId: _targetId,
      id: 'id',
      alignment: Alignment.centerLeft,
      offset: const Offset(1.0, 2.0),
      autoHideDuration: const Duration(seconds: 1),
      decoration: const EasyDialogAnimation.fade(),
    );
    final cloned = dialog.clone() as TooltipDialog;

    expect(cloned.id, dialog.id);
    expect(cloned.targetId, dialog.targetId);
    expect(cloned.content, dialog.content);
    expect(cloned.alignment, dialog.alignment);
    expect(cloned.offset, dialog.offset);
    expect(cloned.animationConfiguration, dialog.animationConfiguration);
    expect(cloned.autoHideDuration, dialog.autoHideDuration);
    expect(cloned.decoration, dialog.decoration);
  });

  test('id defaults to targetId', () {
    expect(_tooltip().id, _targetId);
    expect(
      const SizedBox().tooltip(targetId: _targetId, id: 'id').id,
      'id',
    );
    expect(
      EasyDialog.tooltip(content: const SizedBox(), targetId: _targetId).id,
      _targetId,
    );
  });
}

class _Probe extends StatefulWidget {
  final VoidCallback onInit;
  final VoidCallback onBuild;

  const _Probe({required this.onInit, required this.onBuild});

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    widget.onBuild();

    return const SizedBox.shrink();
  }
}
