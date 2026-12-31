part of 'easy_dialogs_controller.dart';

/// {@category Dialogs}
/// {@category Getting started}
/// {@category Migration guide from 4.x to 5.x}
/// A single [EasyDialogsController.show] of a dialog.
///
/// It is the [Future] of the result, so it could be awaited:
///
/// ```dart
/// final handle = FlutterEasyDialogs.show<int>(dialog);
/// handle.hide(result: 5);
/// final result = await handle;
/// ```
abstract interface class EasyDialogHandle<T extends Object?>
    implements Future<T?> {
  /// A handle of an already hidden dialog that completes with the [result].
  ///
  /// Return it from a mocked [EasyDialogsController].
  @visibleForTesting
  factory EasyDialogHandle.value([FutureOr<T?> result]) = _HiddenHandle<T>;

  /// Whether this very dialog is not removed yet.
  ///
  /// It is `true` right after `show`, also while the dialog waits for the
  /// previous one with the same [EasyDialog.id] to be hidden, and until the end
  /// of the hiding animation.
  bool get isShown;

  /// Hides this very dialog, never another one with the same [EasyDialog.id].
  ///
  /// Does nothing if it is already hidden.
  ///
  /// [instantly] is used to hide the dialog without animation.
  ///
  /// [result] is what the handle completes with. If the dialog is hidden
  /// several times, the first [result] that is not `null` is returned. It could
  /// be a [Future], only the handle waits for it.
  ///
  /// Completes when the dialog is removed. If
  /// [EasyDialogAnimationConfiguration.willReverse] is `false`, the application
  /// has to reverse its [AnimationController] itself.
  Future<void> hide({bool instantly = false, FutureOr<T?> result});
}

/// Makes a handle the [Future] of its [result].
mixin _ResultFuture<T extends Object?> implements EasyDialogHandle<T> {
  Future<T?> get result;

  @override
  Stream<T?> asStream() => result.asStream();

  @override
  Future<T?> catchError(
    Function onError, {
    bool Function(Object error)? test,
  }) =>
      result.catchError(onError, test: test);

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T? value) onValue, {
    Function? onError,
  }) =>
      result.then(onValue, onError: onError);

  @override
  Future<T?> timeout(
    Duration timeLimit, {
    FutureOr<T?> Function()? onTimeout,
  }) =>
      result.timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<T?> whenComplete(FutureOr<void> Function() action) =>
      result.whenComplete(action);
}

/// The dialog was not displayed, there is nothing to hide.
class _HiddenHandle<T extends Object?> with _ResultFuture<T> {
  @override
  final Future<T?> result;

  _HiddenHandle([FutureOr<T?> result]) : result = Future.value(result);

  _HiddenHandle.error(Object error, StackTrace stackTrace)
      : result = Future.error(error, stackTrace);

  @override
  bool get isShown => false;

  @override
  Future<void> hide({bool instantly = false, FutureOr<T?> result}) async {}
}
