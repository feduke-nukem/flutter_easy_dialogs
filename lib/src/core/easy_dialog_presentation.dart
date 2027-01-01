part of 'easy_dialogs_controller.dart';

/// A single [EasyDialogsController.show] of the [dialog].
///
/// It goes from [mount] to [dismiss] and [remove]. A dialog that is cancelled
/// while it waits for its id is never mounted.
class _Presentation<T extends Object?>({
  required final EasyDialogsController controller,
  required final EasyDialog dialog,
}) with _ResultFuture<T> {
  final AnimationController animation;

  /// It is not lazy, otherwise an error is lost if nobody awaits the handle.
  @override
  late final Future<T?> result;

  final _removed = Completer<void>();
  Future<Object?>? _answer;
  Timer? _autoHide;
  OverlayEntry? _entry;
  var _isMounted = false;
  var _isDisplayed = false;

  /// Whether [EasyDialog._place] has already been called.
  var isPlaced = false;

  /// Whether the user is dismissing the dialog or has already done it.
  var isDismissing = false;

  this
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
    final widget = dialog._build();

    // The decorations are created above, they could hide it as well.
    if (isRemoved) {
      return;
    }

    // It is already in the overlay if the insertion fails.
    final entry = _entry = OverlayEntry(builder: (_) => widget);
    controller.overlay.insert(entry);
    _isDisplayed = true;

    if (dialog.animationConfiguration.willForward) {
      animation.forward();
    }
  }

  void _onStatus(AnimationStatus status) {
    switch (status) {
      case .forward:
        dialog.onShow();
      case .completed:
        _startAutoHide();
        dialog.onShown();
      case .reverse:
        dialog.onHide();
      case .dismissed:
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
    _runSafely(_removeEntry);
    _runSafely(dialog.dispose);
  }

  void _removeEntry() {
    _entry
      ?..remove()
      ..dispose();
    _entry = null;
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
