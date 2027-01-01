// ignore_for_file: deprecated_member_use

part of 'easy_dialogs_controller.dart';

/// {@category Decorations}
/// {@template easy_dialog_dismiss.on_easy_dismiss}
/// #### Dismiss callback.
///
/// It is used to return some result data from the [EasyDialog] via the
/// callback.
/// {@endtemplate}
typedef OnEasyDismissed = FutureOr<Object?> Function();

/// {@template easy_dialog_dismiss.easy_will_dismiss}
/// #### Callback that fires when dialog is about to be dismissed.
///
/// If it returns `false`, the dialog will not be dismissed.
///
/// It is quite similar to [WillPopCallback].
/// {@endtemplate}
typedef EasyWillDismiss = FutureOr<bool> Function();

/// {@category Decorations}
/// {@category Migration guide from 2.x to 3.x}
/// The main purpose is to make [EasyDialog] dismissible.
///
/// See also:
/// * [EasyDialogAnimation] for providing animations to the dialog.
abstract base class const EasyDialogDismiss<D extends EasyDialog>({
  /// {@macro easy_dialog_dismiss.on_easy_dismiss}
  final OnEasyDismissed? onDismissed,

  /// {@macro easy_dialog_dismiss.easy_will_dismiss}
  final EasyWillDismiss? willDismiss,

  /// If `true`, the dialog will be dismissed instantly without any animation.
  final bool instantly = false,
}) extends EasyDialogDecoration<D> {
  /// Creates an instance of [EasyDialogDismiss].
  this;

  /// {@template easy_dialog_dismiss.animatedTap}
  /// Tap gesture but with extra `scale in` on tap down animation.
  /// {@endtemplate}
  const factory EasyDialogDismiss.animatedTap({
    Duration duration,
    double pressScale,
    Curve curve,
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    HitTestBehavior? behavior,
    bool instantly,
  }) = _AnimatedTap<D>;

  /// {@template easy_dialog_dismiss.tap}
  /// Simple gesture tap dismiss.
  /// {@endtemplate}
  const factory EasyDialogDismiss.tap({
    HitTestBehavior behavior,
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    bool instantly,
  }) = _Tap<D>;

  /// {@template easy_dialog_dismiss.tapOutside}
  /// Dismiss on tap outside of the dialog content.
  ///
  /// Drags (e.g. scrolling) outside are not treated as taps.
  ///
  /// The tap is not consumed, so widgets below still receive it.
  ///
  /// The background of the dialog is outside, it does not matter which of them
  /// is applied first. What is shown above the dialog is not outside, e.g. a
  /// menu that it has opened or a later dialog.
  ///
  /// The Escape key does the same if the focus is in the dialog.
  ///
  /// The back button of Android does the same in a [FullScreenDialog] without
  /// [FullScreenDialog.androidWillPop].
  /// {@endtemplate}
  const factory EasyDialogDismiss.tapOutside({
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    bool instantly,
  }) = _TapOutside<D>;

  /// {@template easy_dialog_dismiss.swipe}
  /// Horizontal swipe dismissible.
  ///
  /// Simply uses [Dismissible] under the hood.
  /// {@endtemplate}
  const factory EasyDialogDismiss.swipe({
    DismissDirection direction,
    OnEasyDismissed? onDismissed,
    Widget? background,
    Widget? secondaryBackground,
    VoidCallback? onResize,
    Duration? resizeDuration,
    Map<DismissDirection, double> dismissThresholds,
    Duration movementDuration,
    double crossAxisEndOffset,
    DragStartBehavior dragStartBehavior,
    HitTestBehavior behavior,
    DismissUpdateCallback? onUpdate,
    EasyWillDismiss? willDismiss,
    bool instantly,
  }) = _Swipe<D>;

  /// ### Handler for dismissing the dialog.
  ///
  /// If [willDismiss] returns `false`, the dialog will not be dismissed.
  ///
  /// If [onDismissed] or [willDismiss] is `null`, it is taken from the previous
  /// [EasyDialogDismiss] of the dialog.
  @protected
  Future<void> handleDismiss(D dialog) async {
    // The same dialog could be shown again before the answer.
    final context = dialog.context;

    if (!await _confirm(context)) {
      return;
    }

    _finish(context);
  }

  Future<bool> _confirm(EasyDialogContext context) =>
      context.confirmDismiss(willDismiss ?? parent(context)?.willDismiss);

  void _finish(EasyDialogContext context) => context.finishDismiss(
    onDismissed: onDismissed ?? parent(context)?.onDismissed,
    instantly: instantly,
  );
}

/// The way the user dismisses a dialog, with a gesture or the back button:
/// [confirmDismiss], then [finishDismiss].
extension EasyDialogUserDismiss on EasyDialogContext {
  /// The same as a tap outside, does nothing without `tapOutside`.
  Future<void> dismissAsTapOutside(EasyDialog dialog) async =>
      getDecorationOfExactType<_TapOutside>()?.handleDismiss(dialog);

  /// The next requests are ignored until [willDismiss] refuses.
  Future<bool> confirmDismiss(EasyWillDismiss? willDismiss) async {
    final presentation = _presentation;
    final isIgnored = presentation.isDismissing || presentation.isRemoved;

    if (isIgnored) {
      return false;
    }

    var isAllowed = false;
    presentation.isDismissing = true;

    try {
      isAllowed = await willDismiss?.call() ?? true;
    } finally {
      presentation.isDismissing = isAllowed;
    }

    return isAllowed;
  }

  /// The dialog is hidden even if [onDismissed] fails, its error is the result.
  void finishDismiss({
    required OnEasyDismissed? onDismissed,
    bool instantly = false,
  }) {
    // It could be removed before the answer or before the end of a swipe.
    if (_presentation.isRemoved) {
      return;
    }

    hideDialog(
      instantly: instantly,
      result: onDismissed == null ? null : Future<Object?>.sync(onDismissed),
    );
  }
}

extension EasyDialogDismissX on EasyDialogDismiss {
  T? parent<T extends EasyDialogDismiss>(EasyDialogContext context) =>
      context.getParentDecorationOfType<T>(this);
}

typedef _AnimatedTapBuilder = Widget Function(bool isPressed);

final class const _AnimatedTap<D extends EasyDialog>({
  final Duration duration = _defaultDuration,
  super.onDismissed,
  super.willDismiss,
  final double pressScale = _defaultPressScale,
  final Curve curve = _defaultCurve,
  final HitTestBehavior? behavior = _defaultBehavior,
  super.instantly,
}) extends EasyDialogDismiss<D> {
  static const _defaultDuration = Duration(milliseconds: 200);
  static const _defaultPressScale = 0.95;
  static const _defaultCurve = Curves.easeOutCubic;
  static const _defaultBehavior = HitTestBehavior.opaque;

  @override
  Widget call(D dialog) {
    return _AnimatedTapAnimation(
      child: dialog.content,
      duration: duration,
      pressScale: pressScale,
      curve: curve,
      onTap: () => handleDismiss(dialog),
      behavior: behavior,
    );
  }
}

class const _AnimatedTapAnimation({
  required final Widget child,
  required final Duration duration,
  required final double pressScale,
  required final Curve curve,
  final GestureTapCallback? onTap,
  final HitTestBehavior? behavior,
}) extends StatefulWidget {
  @override
  State<_AnimatedTapAnimation> createState() => _AnimatedTapAnimationState();
}

class _AnimatedTapAnimationState extends State<_AnimatedTapAnimation> {
  double _resultScale = 1.0;

  @override
  Widget build(BuildContext context) {
    return _TapDetector(
      builder: (isPressed) => TweenAnimationBuilder(
        tween: Tween<double>(begin: 1.0, end: isPressed ? _resultScale : 1.0),
        duration: widget.duration,
        curve: widget.curve,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: widget.child,
      ),
      onTap: widget.onTap?.call,
      behavior: widget.behavior,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(_calculateScale);
      }
    });
  }

  @override
  void didUpdateWidget(_AnimatedTapAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.pressScale != widget.pressScale) {
      _calculateScale();
    }
  }

  void _calculateScale() {
    final size = (context.findRenderObject() as RenderBox?)!.size;

    final maxSide = math.max(size.height, size.width);

    _resultScale =
        ((maxSide - (1 - widget.pressScale) * _kReferenceScaleIndent) / maxSide)
            .clamp(0.0, 1.0);
  }
}

class const _TapDetector({
  required final _AnimatedTapBuilder builder,
  final VoidCallback? onTap,
  final HitTestBehavior? behavior,
}) extends StatefulWidget {
  @override
  _TapDetectorState createState() => _TapDetectorState();
}

class _TapDetectorState extends State<_TapDetector> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    child: widget.builder(_isPressed),
    onTapDown: (_) => setState(() => _isPressed = true),
    onTapUp: (_) => setState(() => _isPressed = false),
    onTap: widget.onTap,
    onTapCancel: () => setState(() => _isPressed = false),
    behavior: widget.behavior,
  );
}

const _kReferenceScaleIndent = 200;

final class const _Tap<D extends EasyDialog>({
  final HitTestBehavior behavior = _defaultBehavior,
  super.onDismissed,
  super.willDismiss,
  super.instantly,
}) extends EasyDialogDismiss<D> {
  static const _defaultBehavior = HitTestBehavior.opaque;

  @override
  Widget call(D dialog) => GestureDetector(
    child: dialog.content,
    onTap: () => handleDismiss(dialog),
    behavior: behavior,
  );
}

final class const _TapOutside<D extends EasyDialog>({
  super.onDismissed,
  super.willDismiss,
  super.instantly,
}) extends EasyDialogDismiss<D> {
  @override
  Widget call(D dialog) => _TapOutsideDetector(
    // E.g. a menu that the dialog has opened is above it, not outside.
    isOutside: (context, tapped) => !context.isBelow(tapped),
    onTapOutside: () => handleDismiss(dialog),
    child: dialog.content,
  );
}

/// Notices the taps on the background around the [child].
///
/// It works only if [_TapOutside] is applied after the background, otherwise
/// the background is already outside of it.
class const _BackgroundTapDetector({
  required final EasyDialog dialog,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // It could be applied after this widget was created.
    final tapOutside = dialog.context.getDecorationOfExactType<_TapOutside>();
    final hasBackground =
        tapOutside != null &&
        dialog.context.getParentDecorationOfType<_Background>(tapOutside) !=
            null;

    if (!hasBackground) {
      return child;
    }

    return _TapOutsideDetector(
      isOutside: (context, tapped) =>
          tapped.isIn(context.findAncestorRenderObjectOfType<RenderStack>()!),
      onTapOutside: () => tapOutside.handleDismiss(dialog),
      child: child,
    );
  }
}

class const _TapOutsideDetector({
  /// It is asked only about what is not in the [child].
  required final bool Function(BuildContext context, RenderObject tapped)
  isOutside,
  required final VoidCallback onTapOutside,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_TapOutsideDetector> createState() => _TapOutsideDetectorState();
}

class _TapOutsideDetectorState extends State<_TapOutsideDetector> {
  PointerDownEvent? _down;

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      onTapOutside: (event) => _down = _isOutside(event) ? event : null,
      onTapUpOutside: (event) {
        final down = _down;
        _down = null;

        if (down?.pointer != event.pointer ||
            (event.position - down!.position).distance > kTouchSlop) {
          return;
        }

        widget.onTapOutside();
      },
      child: widget.child,
    );
  }

  bool _isOutside(PointerDownEvent event) {
    final hitTest = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      hitTest,
      event.position,
      event.viewId,
    );
    final tapped = hitTest.path
        .map((entry) => entry.target)
        .whereType<RenderObject>()
        .first;

    return widget.isOutside(context, tapped);
  }
}

final class const _Swipe<D extends EasyDialog>({
  final DismissDirection direction = _defaultDirection,
  super.onDismissed,
  final Widget? background,
  final HitTestBehavior behavior = _defaultBehavior,
  final double crossAxisEndOffset = _defaultCrossAxisEndOffset,
  final Map<DismissDirection, double> dismissThresholds =
      _defaultDismissThresholds,
  final DragStartBehavior dragStartBehavior = _defaultDragStartBehavior,
  final Duration movementDuration = _defaultMovementDuration,
  final VoidCallback? onResize,
  final DismissUpdateCallback? onUpdate,
  final Duration? resizeDuration,
  final Widget? secondaryBackground,
  super.willDismiss,
  super.instantly = true,
}) extends EasyDialogDismiss<D> {
  static const _defaultDirection = DismissDirection.horizontal;
  static const _defaultBehavior = HitTestBehavior.deferToChild;
  static const _defaultCrossAxisEndOffset = 0.0;
  static const _defaultDismissThresholds = <DismissDirection, double>{};
  static const _defaultDragStartBehavior = DragStartBehavior.start;
  static const _defaultMovementDuration = Duration(milliseconds: 200);

  @override
  Widget call(D dialog) {
    final context = dialog.context;

    return Dismissible(
      key: UniqueKey(),
      child: dialog.content,
      background: background,
      secondaryBackground: secondaryBackground,
      confirmDismiss: (_) => _confirmSwipe(context),
      onResize: onResize,
      onUpdate: onUpdate,
      onDismissed: (_) => _finish(context),
      direction: direction,
      resizeDuration: resizeDuration,
      dismissThresholds: dismissThresholds,
      movementDuration: movementDuration,
      crossAxisEndOffset: crossAxisEndOffset,
      dragStartBehavior: dragStartBehavior,
      behavior: behavior,
    );
  }

  /// [Dismissible] stays off the screen without an answer.
  Future<bool> _confirmSwipe(EasyDialogContext context) async {
    try {
      return await _confirm(context);
    } catch (error, stackTrace) {
      Zone.current.handleUncaughtError(error, stackTrace);

      return false;
    }
  }
}
