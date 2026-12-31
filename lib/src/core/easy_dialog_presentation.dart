part of 'easy_dialogs_controller.dart';

/// A single [EasyDialogsController.show] of the [dialog].
///
/// It goes from [mount] to [dismiss] and [remove]. A dialog that is cancelled
/// while it waits for its id is never mounted.
class _Presentation<T extends Object?> with _ResultFuture<T> {
  final EasyDialogsController controller;
  final EasyDialog dialog;
  final AnimationController animation;

  /// It is not lazy, otherwise an error is lost if nobody awaits the handle.
  @override
  late final Future<T?> result;

  final _removed = Completer<void>();
  Future<Object?>? _answer;
  Timer? _autoHide;
  var _isMounted = false;
  var _isDisplayed = false;

  /// Whether [EasyDialog._place] has already been called.
  var isPlaced = false;

  /// Whether the user is dismissing the dialog or has already done it.
  var isDismissing = false;

  _Presentation({required this.controller, required this.dialog})
      : animation = dialog.animationConfiguration.createController(
          controller.overlay,
        ) {
    dialog._context = EasyDialogContext._(presentation: this, decorations: []);
    result = _waitForResult();
  }

  @override
  bool get isShown => !isRemoved;

  @override
  Future<void> hide({bool instantly = false, FutureOr<T?> result}) =>
      dismiss(instantly: instantly, result: result);

  /// Completes when the dialog is removed and its result is ready.
  Future<T?> _waitForResult() async {
    await _removed.future;

    // An async callback could return a wider type than [T].
    return await _answer as T?;
  }

  bool get isRemoved => _removed.isCompleted;

  void mount() {
    _isMounted = true;

    try {
      dialog.init();
      _display();
    } catch (error, stackTrace) {
      _accept(Future<Object?>.error(error, stackTrace));
      remove();
    }
  }

  void _display() {
    // It could be hidden from `init`.
    if (isRemoved) {
      return;
    }

    animation.addStatusListener(_onStatus);
    final insertion = dialog._createInsert();

    // The decorations are created above, they could hide it as well.
    if (isRemoved) {
      return;
    }

    controller.overlay.insertDialog(insertion);
    _isDisplayed = true;

    if (dialog.animationConfiguration.willForward) {
      animation.forward();
    }
  }

  void _onStatus(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.forward:
        dialog.onShow();
      case AnimationStatus.completed:
        _startAutoHide();
        dialog.onShown();
      case AnimationStatus.reverse:
        dialog.onHide();
      case AnimationStatus.dismissed:
        remove();
    }
  }

  void _startAutoHide() {
    final duration = dialog.autoHideDuration;
    final willHide =
        duration != null && dialog.animationConfiguration.willReverse;

    if (!willHide) {
      return;
    }

    _autoHide?.cancel();
    _autoHide = Timer(duration, dismiss);
  }

  /// Completes when the dialog is removed.
  Future<void> dismiss({bool instantly = false, Object? result}) {
    _accept(result);
    _hide(instantly: instantly);

    return _removed.future;
  }

  /// The first [result] that is not `null` wins, an async one is awaited.
  void _accept(Object? result) {
    if (result == null) {
      return;
    }

    final previous = _answer;
    final answer = previous == null
        ? Future<Object?>.value(result)
        : previous.then((value) => value ?? result);

    // Its error is not lost, `show` completes with it after the removal.
    _answer = answer..ignore();
  }

  void _hide({required bool instantly}) {
    if (!_isDisplayed) {
      remove();

      return;
    }

    final canReverse = !isRemoved && dialog.animationConfiguration.willReverse;

    if (!canReverse) {
      return;
    }

    instantly ? animation.reset() : animation.reverse();

    // The status does not change if there was nothing to reverse.
    if (animation.isDismissed) {
      remove();
    }
  }

  void remove() {
    if (isRemoved) {
      return;
    }

    _removed.complete();
    _unmount();
    _disposeAnimation();

    // The last step, as the next dialog is mounted here.
    controller._release(this);
  }

  void _unmount() {
    if (!_isMounted) {
      return;
    }

    _autoHide?.cancel();
    animation.removeStatusListener(_onStatus);
    _runSafely(dialog.onHidden);
    // The dialog is not shown any more when it is disposed.
    controller._unregister(this);
    _runSafely(() => controller.overlay.removeDialog(dialog.createRemove()));
    _runSafely(dialog.dispose);
  }

  /// The last dialog that uses the [animation] disposes it.
  void _disposeAnimation() {
    final isShared = controller._presentations.any(
      (other) => other != this && other.animation == animation,
    );
    final canDispose = dialog.animationConfiguration.willDispose && !isShared;

    if (!canDispose) {
      return;
    }

    animation.dispose();
  }

  /// An error of the application must not break the removal.
  static void _runSafely(VoidCallback callback) {
    try {
      callback();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'flutter_easy_dialogs',
        ),
      );
    }
  }
}
