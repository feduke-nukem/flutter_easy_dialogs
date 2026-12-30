import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

final _animations = [
  EasyDialogAnimation.expansion(),
  EasyDialogAnimation.fade(),
  EasyDialogAnimation.blurBackground(),
  EasyDialogAnimation.fadeBackground(),
  EasyDialogAnimation.bounce(),
  EasyDialogAnimation.slideHorizontal(),
  EasyDialogAnimation.slideVertical(),
  EasyDialogAnimation.expansion().interval(0.0, 1.0),
  EasyDialogAnimation.expansion().reversed(),
  EasyDialogAnimation.expansion().tweenSequence(TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 0.9,
      ),
      weight: 0.3,
    )
  ])),
];

final _combined = EasyDialogDecoration.combine(_animations);

void main() {
  final animations = [_combined, ..._animations];
  group('positioned animations', () {
    test('create all', () {
      animations.forEach((animation) {
        expect(() => animation, returnsNormally);
      });
    });

    testWidgets(
      'show and hide positioned',
      (widgetTester) async {
        for (var element in animations) {
          await showAndHide(
            widgetTester,
            EasyDialog.positioned(
              id: EasyDialogPosition.top,
              autoHideDuration: null,
              decoration: element,
              content: SizedBox(key: dialogKey),
            ),
            pumpAndSettleDuration: const Duration(seconds: 3),
          );
        }
      },
    );

    testWidgets(
      'show and hide full screen',
      (widgetTester) async {
        for (var element in animations) {
          await showAndHide(
            widgetTester,
            EasyDialog.fullScreen(
              decoration: element,
              content: SizedBox(key: dialogKey),
            ),
            pumpAndSettleDuration: const Duration(seconds: 3),
          );
        }
      },
    );
  });

  group('progress beyond 0..1', () {
    Future<void> show(
      WidgetTester widgetTester,
      EasyDialogAnimation animation, {
      EasyDialogAnimationConfiguration configuration =
          const EasyDialogAnimationConfiguration.bounded(),
    }) async {
      await widgetTester.pumpWidget(app());
      easyOverlayState.controller.show(
        _content.positioned(
          id: 'dialog',
          position: EasyDialogPosition.center,
          autoHideDuration: null,
          animationConfiguration: configuration,
          decoration: animation,
        ),
      );
      await widgetTester.pump();
    }

    /// The highest position of the content during the animation.
    Future<double> pumpFrames(WidgetTester widgetTester) async {
      var top = double.infinity;

      while (widgetTester.hasRunningAnimations) {
        await widgetTester.pump(const Duration(milliseconds: 16));
        final content = widgetTester.getTopLeft(find.byKey(dialogKey));
        top = math.min(top, content.dy);
      }

      return top;
    }

    for (final MapEntry(key: name, value: create) in _curved.entries) {
      for (final curve in _overshoots) {
        testWidgets('$name with $curve', (widgetTester) async {
          await show(widgetTester, create(curve));
          await pumpFrames(widgetTester);

          easyOverlayState.controller.hide(id: 'dialog');
          await widgetTester.pumpAndSettle();
          expect(find.byKey(dialogKey), findsNothing);
        });
      }

      testWidgets('$name with a spring', (widgetTester) async {
        final controller = AnimationController.unbounded(vsync: widgetTester);
        addTearDown(controller.dispose);
        await show(
          widgetTester,
          create(Curves.ease),
          configuration: EasyDialogAnimationConfiguration.withController(
            controller,
          ),
        );

        controller.animateWith(_spring);
        await pumpFrames(widgetTester);
      });

      testWidgets('$name with a sequence', (widgetTester) async {
        await show(
          widgetTester,
          create(Curves.elasticOut).tweenSequence(_overshootSequence),
        );
        await pumpFrames(widgetTester);
      });
    }

    final slides = {
      'curve': const EasyDialogAnimation.slideVertical(
        curve: Curves.easeOutBack,
      ),
      'sequence': const EasyDialogAnimation.slideVertical().tweenSequence(
        _overshootSequence,
      ),
    };

    for (final MapEntry(key: name, value: slide) in slides.entries) {
      testWidgets('is kept by a slide with a $name', (widgetTester) async {
        await show(widgetTester, slide);
        final highest = await pumpFrames(widgetTester);

        final top = widgetTester.getTopLeft(find.byKey(dialogKey)).dy;
        expect(highest, lessThan(top));
      });
    }
  });

  group('progress at a quarter', () {
    const fade = EasyDialogAnimation.fade();
    final cases = <String, (EasyDialogAnimation, double)>{
      'curve': (
        const EasyDialogAnimation.fade(curve: Curves.easeInExpo),
        Curves.easeInExpo.transform(0.25),
      ),
      'interval': (fade.interval(0.0, 0.5), 0.5),
      'reversed': (fade.reversed(), 0.75),
      'tweenSequence': (
        fade.tweenSequence(
          TweenSequence([
            TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.4), weight: 1.0),
          ]),
        ),
        0.1,
      ),
      'reversed interval': (fade.interval(0.0, 0.5).reversed(), 1.0),
    };

    for (final MapEntry(key: name, value: (animation, expected))
        in cases.entries) {
      testWidgets(name, (widgetTester) async {
        await widgetTester.pumpWidget(app());
        easyOverlayState.controller.show(
          _content.positioned(
            autoHideDuration: null,
            animationConfiguration:
                const EasyDialogAnimationConfiguration.bounded(
              duration: Duration(milliseconds: 100),
            ),
            decoration: animation,
          ),
        );
        await widgetTester.pump();
        await widgetTester.pump(const Duration(milliseconds: 25));

        final transition = widgetTester.widget<FadeTransition>(
          find.ancestor(
            of: find.byKey(dialogKey),
            matching: find.byType(FadeTransition),
          ),
        );
        expect(transition.opacity.value, moreOrLessEquals(expected));
        await widgetTester.pumpAndSettle();
      });
    }
  });

  for (final MapEntry(key: name, value: create) in _curved.entries) {
    testWidgets('$name uses its curve', (widgetTester) async {
      Future<List<Object?>> valuesWith(Curve curve) async {
        await widgetTester.pumpWidget(app());
        easyOverlayState.controller.show(
          _content.positioned(
              autoHideDuration: null, decoration: create(curve)),
        );
        await widgetTester.pump();
        await widgetTester.pump(const Duration(milliseconds: 100));
        final values = find
            .ancestor(
              of: find.byKey(dialogKey),
              matching: find.byWidgetPredicate((e) => _valueOf(e) != null),
            )
            .evaluate()
            .map((element) => _valueOf(element.widget))
            .toList();
        await widgetTester.pumpWidget(const SizedBox());

        return values;
      }

      final linear = await valuesWith(Curves.linear);
      final curved = await valuesWith(Curves.easeInExpo);
      expect(linear, isNotEmpty);
      expect(await valuesWith(Curves.linear), linear);

      for (var i = 0; i < linear.length; i++) {
        expect(curved[i], isNot(linear[i]));
      }
    });
  }

  testWidgets('nothing listens to a controller after the dialog is hidden',
      (widgetTester) async {
    final controller = _CountingController(vsync: widgetTester);
    addTearDown(controller.dispose);
    await widgetTester.pumpWidget(app());

    final dialog = _content.positioned(
      autoHideDuration: null,
      animationConfiguration: EasyDialogAnimationConfiguration.withController(
        controller,
        willForward: true,
        willReverse: true,
      ),
      decoration: _combined,
    );
    easyOverlayState.controller.show(dialog);
    await widgetTester.pumpAndSettle();
    expect(controller.listeners, isPositive);

    easyOverlayState.controller.hide(id: dialog.id);
    await widgetTester.pumpAndSettle();
    expect(controller.listeners, 0);
  });

  group('wrapped animation', () {
    final wrappers = <String, EasyDialogDecoration Function(_LogAnimation)>{
      'interval': (animation) => animation.interval(0.0, 0.5),
      'reversed': (animation) => animation.reversed(),
      'tweenSequence': (animation) =>
          animation.tweenSequence(_overshootSequence),
      'several times': (animation) => animation.interval(0.0, 0.5).reversed(),
      'chained': (animation) => animation.chained(EasyDialogDismiss.tap()),
      'combined': (animation) => animation.combined([EasyDialogDismiss.tap()]),
    };

    for (final MapEntry(key: name, value: wrap) in wrappers.entries) {
      testWidgets('has the lifecycle: $name', (widgetTester) async {
        final animation = _LogAnimation();
        await widgetTester.pumpWidget(app());

        final dialog = _content.positioned(
          autoHideDuration: null,
          decoration: wrap(animation),
        );
        easyOverlayState.controller.show(dialog);
        await widgetTester.pumpAndSettle();
        expect(
            EasyDialogDecoration.of<_LogAnimation>(dialog.context), animation);

        easyOverlayState.controller.hide(id: dialog.id);
        await widgetTester.pumpAndSettle();

        expect(animation.log, [
          'init',
          'call',
          'onShow',
          'onShown',
          'onHide',
          'onHidden',
          'dispose',
        ]);
      });
    }
  });
}

Object? _valueOf(Widget widget) => switch (widget) {
      FadeTransition(:final opacity) => opacity.value,
      ScaleTransition(:final scale) => scale.value,
      SlideTransition(:final position) => position.value,
      Align(:final heightFactor) => heightFactor,
      EasyFullScreenBlur(:final blur, :final opacity) => (blur, opacity),
      _ => null,
    };

const _content = SizedBox.square(key: dialogKey, dimension: 50.0);

final _curved = <String, EasyDialogAnimation Function(Curve curve)>{
  'fade': (curve) => EasyDialogAnimation.fade(curve: curve),
  'expansion': (curve) => EasyDialogAnimation.expansion(curve: curve),
  'bounce': (curve) => EasyDialogAnimation.bounce(curve: curve),
  'slideHorizontal': (curve) =>
      EasyDialogAnimation.slideHorizontal(curve: curve),
  'slideVertical': (curve) => EasyDialogAnimation.slideVertical(curve: curve),
  'blurBackground': (curve) => EasyDialogAnimation.blurBackground(curve: curve),
  'fadeBackground': (curve) => EasyDialogAnimation.fadeBackground(curve: curve),
};

const _overshoots = [
  Curves.elasticInOut,
  Curves.easeInBack,
  Curves.easeOutBack
];

final _overshootSequence = TweenSequence([
  TweenSequenceItem(tween: Tween(begin: -0.2, end: 1.2), weight: 1.0),
  TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 1.0),
]);

final _spring = SpringSimulation(
  SpringDescription.withDampingRatio(mass: 1.0, stiffness: 300.0, ratio: 0.4),
  0.0,
  1.0,
  0.0,
);

final class _LogAnimation extends EasyDialogAnimation<EasyDialog> {
  final log = <String>[];

  @override
  Widget call(EasyDialog dialog) {
    log.add('call');

    return dialog.content;
  }

  @override
  void init() => log.add('init');

  @override
  void onShow() => log.add('onShow');

  @override
  void onShown() => log.add('onShown');

  @override
  void onHide() => log.add('onHide');

  @override
  void onHidden() => log.add('onHidden');

  @override
  void dispose() => log.add('dispose');
}

class _CountingController extends AnimationController {
  var listeners = 0;

  _CountingController({required super.vsync})
      : super(duration: const Duration(milliseconds: 100));

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }

  @override
  void addStatusListener(AnimationStatusListener listener) {
    listeners++;
    super.addStatusListener(listener);
  }

  @override
  void removeStatusListener(AnimationStatusListener listener) {
    listeners--;
    super.removeStatusListener(listener);
  }
}
