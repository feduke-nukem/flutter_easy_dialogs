part of 'easy_dialogs_controller.dart';

/// {@category Decorations}
/// {@category Migration guide from 2.x to 3.x}
///
/// Its main purpose is to apply an animation effect to the provided
/// [EasyDialog].
///
/// See also:
/// * [EasyDialogAnimationConfiguration].
/// * [EasyDialogsController].
/// * [EasyDialog].
/// * [EasyDialogDecoration].
/// * [EasyDialogDismiss].
abstract base class const EasyDialogAnimation<D extends EasyDialog>({
  /// Desired curve to be applied to the animation.
  final Curve curve = defaultCurve,
}) extends EasyDialogDecoration<D> {
  static const defaultCurve = Curves.linear;

  /// @nodoc
  this;

  /// {@template easy_dialog_animation.fade}
  /// Simple fade transition.
  /// {@endtemplate}
  const factory EasyDialogAnimation.fade({Curve curve}) = _Fade<D>;

  /// {@template easy_dialog_animation.expansion}
  /// Expansion from inside to outside.
  /// {@endtemplate}
  const factory EasyDialogAnimation.expansion({Curve curve}) = _Expansion<D>;

  /// {@template easy_dialog_animation.bounce}
  /// Applies a bouncing effect.
  /// {@endtemplate}
  const factory EasyDialogAnimation.bounce({Curve curve}) = _Bounce<D>;

  /// {@template easy_dialog_animation.slideHorizontal}
  /// Applies a horizontal slide animation.
  /// {@endtemplate}
  const factory EasyDialogAnimation.slideHorizontal({
    Curve curve,
    HorizontalSlideDirection direction,
  }) = _SlideHorizontal<D>;

  /// {@template easy_dialog_animation.slideVertical}
  /// Applies a vertical slide animation.
  /// {@endtemplate}
  const factory EasyDialogAnimation.slideVertical({
    Curve curve,
    VerticalSlideDirection direction,
  }) = _SlideVertical<D>;

  /// {@template easy_dialog_animation.blurBackground}
  /// Softly applies blur animation.
  ///
  /// The dialog takes the focus from what is under the background and returns it
  /// when it is hidden, the same way as [showDialog]. If there is nothing to
  /// focus in the dialog, e.g. in a loader, the focus stays where it was.
  /// {@endtemplate}
  const factory EasyDialogAnimation.blurBackground({
    Color backgroundColor,
    Curve curve,
    double amount,
  }) = _BlurBackground<D>;

  /// {@template easy_dialog_animation.fadeBackground}
  /// Applies fade type animation with a specific amount of [blur].
  ///
  /// The dialog takes the focus from what is under the background and returns it
  /// when it is hidden, the same way as [showDialog]. If there is nothing to
  /// focus in the dialog, e.g. in a loader, the focus stays where it was.
  /// {@endtemplate}
  const factory EasyDialogAnimation.fadeBackground({
    Color backgroundColor,
    double blur,
    Curve curve,
  }) = _FadeBackground<D>;
}

final class const _Fade<D extends EasyDialog>({
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> {
  @override
  Widget call(D dialog) => FadeTransition(
    opacity: dialog.context.animation.bounded(curve),
    child: dialog.content,
  );
}

final class const _Expansion<D extends EasyDialog>({
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> {
  @override
  Widget call(D dialog) {
    final animation = dialog.context.animation.curved(curve);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => ClipRect(
        child: Align(
          // Expands from the side attached to the target.
          alignment: dialog is TooltipDialog
              ? dialog.followerAnchorOf(context)
              : .center,
          // Keep the content width instead of taking all available space.
          widthFactor: 1.0,
          heightFactor: TooltipPlacement.isMeasuring(context)
              ? 1.0
              : math.max(0.0, animation.value),
          child: child!,
        ),
      ),
      child: dialog.content,
    );
  }
}

/// Covers everything below the dialog, so the dialog takes the focus from it.
base mixin _Background<D extends EasyDialog> on EasyDialogAnimation<D> {}

final class const _BlurBackground<D extends EasyDialog>({
  final Color backgroundColor = _defaultBackgroundColor,
  final double amount = _defaultAmount,
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> with _Background<D> {
  static const _defaultAmount = 8.0;
  static const _defaultBackgroundColor = Color.fromARGB(44, 117, 116, 116);

  @override
  Widget call(EasyDialog dialog) {
    final animation = dialog.context.animation;
    final opacity = animation.bounded(
      const Interval(0.0, 0.35, curve: Curves.easeInOut),
    );
    final blur = animation
        .bounded(curve)
        .drive(
          TweenSequence([
            TweenSequenceItem(
              tween: Tween<double>(begin: 0.0, end: amount),
              weight: 0.8,
            ),
            TweenSequenceItem(tween: ConstantTween(amount), weight: 0.35),
          ]),
        );

    return SizedBox(
      height: double.infinity,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, child) => EasyFullScreenBlur(
          blur: blur.value,
          opacity: opacity.value,
          child: child!,
          backgroundColor: backgroundColor,
        ),
        child: _fullScreenContent(dialog),
      ),
    );
  }
}

/// Keeps the dialog's own placement inside a full screen decoration.
Widget _fullScreenContent(EasyDialog dialog) {
  final content = _BackgroundTapDetector(dialog: dialog, child: dialog.content);

  return switch (dialog) {
    PositionedDialog d => Align(
      alignment: d.position.alignment,
      child: d._place(content),
    ),
    TooltipDialog d => d.followOnce(content),
    _ => dialog._place(content),
  };
}

final class const _FadeBackground<D extends EasyDialog>({
  final Color backgroundColor = _defaultBackgroundColor,
  final double blur = _defaultBlur,
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> with _Background<D> {
  static const _defaultBlur = 0.5;
  static const _defaultBackgroundColor = Color.fromARGB(44, 117, 116, 116);

  @override
  Widget call(D dialog) {
    final opacity = dialog.context.animation.bounded(curve);

    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: opacity,
        builder: (_, child) => EasyFullScreenBlur(
          blur: blur,
          opacity: opacity.value,
          child: child!,
          backgroundColor: backgroundColor,
        ),
        child: _fullScreenContent(dialog),
      ),
    );
  }
}

final class const _Bounce<D extends EasyDialog>({
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> {
  @override
  Widget call(D dialog) {
    final animation = dialog.context.animation.bounded(curve);
    final opacity = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 0.8),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 0.55),
    ]);
    final scale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.1, end: 1.2), weight: 0.75),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 0.4),
    ]);

    return FadeTransition(
      opacity: animation.drive(opacity),
      child: ScaleTransition(
        scale: animation.drive(scale),
        child: dialog.content,
      ),
    );
  }
}

enum HorizontalSlideDirection { rightToLeft, leftToRight }

final class const _SlideHorizontal<D extends EasyDialog>({
  final HorizontalSlideDirection direction = _defaultDirection,
  super.curve = EasyDialogAnimation.defaultCurve,
}) extends EasyDialogAnimation<D> {
  static const _defaultDirection = HorizontalSlideDirection.leftToRight;

  @override
  Widget call(D dialog) {
    final tween = Tween<Offset>(
      begin: Offset(direction == .rightToLeft ? 1.0 : -1.0, 0.0),
      end: .zero,
    );

    return SlideTransition(
      position: dialog.context.animation.curved(curve).drive(tween),
      child: dialog.content,
    );
  }
}

enum VerticalSlideDirection { up, down }

final class const _SlideVertical<D extends EasyDialog>({
  super.curve = EasyDialogAnimation.defaultCurve,
  final VerticalSlideDirection direction = _defaultDirection,
}) extends EasyDialogAnimation<D> {
  static const _defaultDirection = VerticalSlideDirection.up;

  @override
  Widget call(D dialog) {
    final tween = Tween<Offset>(
      begin: direction == .down
          ? const Offset(0.0, -1.0)
          : const Offset(0.0, 1.0),
      end: .zero,
    );

    return SlideTransition(
      position: dialog.context.animation.curved(curve).drive(tween),
      child: dialog.content,
    );
  }
}

extension EasyDialogAnimationX<D extends EasyDialog> on EasyDialogAnimation<D> {
  EasyDialogAnimation<D> interval(double begin, double end) =>
      _DrivenAnimation<D>(
        target: this,
        drive: (animation) => animation.curved(Interval(begin, end)),
      );

  EasyDialogAnimation<D> reversed() =>
      _DrivenAnimation<D>(target: this, drive: ReverseAnimation.new);

  EasyDialogAnimation<D> tweenSequence(TweenSequence<double> sequence) =>
      _DrivenAnimation<D>(
        target: this,
        drive: (animation) => animation.bounded(curve).drive(sequence),
      );
}

/// Gives another animation to the [target].
final class const _DrivenAnimation<D extends EasyDialog>({
  required final EasyDialogAnimation<D> target,
  required final Animation<double> Function(Animation<double> animation) drive,
}) extends EasyDialogAnimation<D> with _DecorationGroup<D> {
  @override
  List<EasyDialogDecoration<D>> get decorations => [target];

  @override
  Widget call(D dialog) {
    final context = dialog.context;
    final driven = context._withAnimation(drive(context.animation));

    return super.call(dialog._copyWith(context: driven) as D);
  }
}

/// A value goes beyond 0..1 with a spring or a curve like [Curves.elasticOut].
extension _AnimationX on Animation<double> {
  /// A [curve] is defined only for 0..1, other values are left as they are.
  Animation<double> curved(Curve curve) => drive(
    Animatable.fromCallback((value) {
      final isBeyond = value < 0.0 || value > 1.0;

      return isBeyond ? value : curve.transform(value);
    }),
  );

  /// For the ones that accept only 0..1, e.g. an opacity or [TweenSequence].
  Animation<double> bounded(Curve curve) => curved(curve)
      .drive(Animatable.fromCallback((value) => clampDouble(value, 0.0, 1.0)));
}
