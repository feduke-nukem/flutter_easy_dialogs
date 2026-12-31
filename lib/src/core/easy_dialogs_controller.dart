// ignore_for_file: member-ordering

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_easy_dialogs/src/core/widget/free_positioned.dart';
import 'package:flutter_easy_dialogs/src/tooltip/tooltip.dart';

part 'android_back_handler.dart';
part 'easy_dialog_animation.dart';
part 'easy_dialog_decoration.dart';
part 'easy_dialog_dismiss.dart';
part 'easy_dialog_handle.dart';
part 'easy_dialog_presentation.dart';

/// {@category Dialogs}
/// {@category Getting started}
/// {@category Migration guide from 2.x to 3.x}
/// {@category Dialogs}
/// Core class for manipulating dialogs.
class EasyDialogsController {
  /// The dialogs that are shown by their ids.
  @visibleForTesting
  final entries = <Object, _Presentation>{};

  /// The dialogs that wait for the ones with the same ids to be hidden.
  final _waiting = <Object, _Presentation>{};

  /// Every [show] until the end of the removal of its dialog.
  final _presentations = <_Presentation>{};

  /// [IEasyOverlay] is used for providing [Ticker]
  /// for creating animations and inserting dialogs.
  @visibleForTesting
  IEasyOverlay get overlay => _overlay!;

  /// It is `null` until the controller is used by a scope.
  IEasyOverlay? _overlay;

  /// The last shown dialog that takes the back button.
  final _backTarget = ValueNotifier<AndroidBackTarget?>(null);

  /// Whether the page of the dialogs was closed.
  var _isClosed = false;

  /// Creates an instance of [EasyDialogsController].
  ///
  /// Pass it to [FlutterEasyDialogs.scope] to show the dialogs of a page
  /// without a [BuildContext]. The one who created it has to [dispose] it.
  EasyDialogsController([this._overlay]);

  /// {@template easy_dialogs_controller.show}
  /// The [show] method is used to display a dialog.
  ///
  /// It returns the [EasyDialogHandle] of this very dialog, which hides it and
  /// could be awaited for a result.
  ///
  /// The result is the value of [T] that is passed to the [hide] method
  /// or when [EasyDialogDismiss.onDismissed] is fired.
  ///
  /// If a dialog with the same [EasyDialog.id] is shown, it is hidden first.
  /// A dialog that was hidden or replaced by a newer one before that is never
  /// displayed. It does not wait for the previous one, its result is `null`
  /// unless it was hidden with its own handle or [EasyDialog.context].
  ///
  /// The same [EasyDialog] could be shown again after it is hidden.
  /// {@endtemplate}
  EasyDialogHandle<T> show<T extends Object?>(EasyDialog dialog) {
    try {
      return _show<T>(dialog);
    } catch (error, stackTrace) {
      return _HiddenHandle<T>.error(error, stackTrace);
    }
  }

  EasyDialogHandle<T> _show<T extends Object?>(EasyDialog dialog) {
    // It is still being removed if it is shown from its own `dispose`.
    final isHidden = dialog.state == EasyDialogLifecycleState.disposed &&
        !_presentations.any((other) => other.dialog == dialog);

    if (isHidden) {
      dialog._state = EasyDialogLifecycleState.created;
    }

    assert(
      dialog.state == EasyDialogLifecycleState.created,
      'The dialog is still shown, wait until it is hidden or create another one',
    );

    // The page was closed, e.g. while it was waiting for a response.
    if (_isClosed) {
      return _HiddenHandle<T>();
    }

    if (_overlay == null) {
      throw FlutterError(
        'EasyDialogsController is not used yet, pass it to '
        'FlutterEasyDialogs.scope and show the dialogs after it is built',
      );
    }

    final presentation = _Presentation<T>(controller: this, dialog: dialog);
    _presentations.add(presentation);
    final current = entries[dialog.id];
    _waiting[dialog.id]?.dismiss();

    if (current == null) {
      _mount(presentation);

      return presentation;
    }

    _waiting[dialog.id] = presentation;
    current.dismiss();

    return presentation;
  }

  /// {@template easy_dialogs_controller.hide}
  /// This method is used to [hide] a dialog.
  ///
  /// [EasyDialog.id] is used to identify the specific dialog.
  ///
  /// [instantly] is used to hide the dialog instantly without animation.
  ///
  /// [result] is used to return a value to the [show] method. If the dialog is
  /// hidden several times, the first [result] that is not `null` is returned.
  /// It could be a [Future], only [show] waits for it.
  ///
  /// Completes when the dialog is hidden.
  /// {@endtemplate}
  Future<void> hide({
    required Object id,
    bool instantly = false,
    Object? result,
  }) async {
    // The dialogs were removed with the page.
    if (_isClosed) {
      return;
    }

    final effectiveId = id is EasyDialog ? id.id : id;
    final current = entries[effectiveId];
    assert(
      current != null,
      'dialog is not shown or was hidden with id: $effectiveId',
    );

    _waiting[effectiveId]?.dismiss();
    await current?.dismiss(instantly: instantly, result: result);
  }

  /// {@template easy_dialogs_controller.hideWhere}
  /// This method is used to hide all dialogs that satisfy the condition.
  /// {@endtemplate}
  Future<void> hideWhere<D extends EasyDialog>(
    bool Function(D dialog) test, {
    bool instantly = false,
  }) async {
    bool matches(_Presentation presentation) =>
        presentation.dialog is D && test(presentation.dialog as D);

    final matched = _all.where(matches).toList();
    await Future.wait(matched.map((e) => e.dismiss(instantly: instantly)));
  }

  /// {@template easy_dialogs_controller.isShown}
  /// Whether a [EasyDialog] with [id] is shown at the moment.
  /// {@endtemplate}
  bool isShown({required Object id}) => entries.containsKey(id);

  /// {@template easy_dialogs_controller.get}
  /// Returns the [EasyDialog] with [id].
  ///
  /// Throws an error if the dialog is not registered.
  /// {@endtemplate}
  EasyDialog get(Object id) {
    final dialog = entries[id]?.dialog;

    if (dialog == null) {
      throw FlutterError(
        'dialog with id: $id is not registered in this conversation',
      );
    }

    return dialog;
  }

  /// Removes all the dialogs, the controller can not be used after it.
  void dispose() {
    _close();
    _backTarget.dispose();
  }

  void _close() {
    _isClosed = true;

    for (final presentation in _all) {
      presentation.remove();
    }
  }

  /// The waiting ones are first, otherwise they replace the hidden ones.
  List<_Presentation> get _all => [..._waiting.values, ...entries.values];

  void _mount(_Presentation presentation) {
    entries[presentation.dialog.id] = presentation;
    presentation.mount();
    // The last step, the application could answer to it with another dialog.
    _updateBackTarget();
  }

  void _unregister(_Presentation presentation) => entries.removeWhere(
        (_, registered) => registered == presentation,
      );

  /// Gives the id of the removed [presentation] to the waiting one.
  void _release(_Presentation presentation) {
    _presentations.remove(presentation);
    final id = presentation.dialog.id;

    // It was waiting itself.
    if (_waiting[id] == presentation) {
      _waiting.remove(id);

      return;
    }

    // Another dialog could be shown while this one was disposed.
    final next = entries.containsKey(id) ? null : _waiting.remove(id);

    if (next == null) {
      _updateBackTarget();

      return;
    }

    _mount(next);
  }

  void _updateBackTarget() {
    final dialogs = entries.values.map((e) => e.dialog);
    _backTarget.value = dialogs.whereType<AndroidBackTarget>().lastOrNull;
  }
}

/// [EasyDialog] lifecycle.
abstract mixin class EasyDialogLifecycle {
  /// Called when the dialog is created and mounted.
  @protected
  void init() {}

  /// Called when the dialog showing was started.
  @protected
  void onShow() {}

  /// Called when the dialog showing was completed.
  @protected
  void onShown() {}

  /// Called when the dialog hiding was started.
  @protected
  void onHide() {}

  /// Called when the dialog hiding was completed.
  @protected
  void onHidden() {}

  /// Called when the dialog was disposed.
  @protected
  void dispose() {}
}

/// {@category Dialogs}
/// {@category Getting started}
/// Base dialog class.
///
/// This class is used as a base class.
///
/// It is useful when there is a need to describe a dialog, its properties,
/// and behaviors.
abstract base class EasyDialog with EasyDialogLifecycle {
  var _state = EasyDialogLifecycleState.created;

  /// {@macro easy_dialog_decoration}
  EasyDialogDecoration _decoration;
  EasyDialogDecoration get decoration => _decoration;

  EasyDialogLifecycleState get state => _state;

  EasyDialogContext? _context;
  EasyDialogContext get context => _context!;

  Widget _content;
  Widget get content => _content;

  /// {@macro easy_dialog_animation_configuration}
  final EasyDialogAnimationConfiguration animationConfiguration;

  /// The duration until the dialog will be hidden automatically.
  ///
  /// If this is `null`, the dialog will not be automatically hidden.
  final Duration? autoHideDuration;

  /// Identifier of the dialog.
  ///
  /// If the dialog with the same [id] will be requested to show - the previous one will be hidden.
  ///
  /// [id] could be any unique value.
  final Object id;

  /// Creates an instance of [EasyDialog].
  EasyDialog({
    required Widget content,
    required this.id,
    this.autoHideDuration,
    EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
    this.animationConfiguration =
        const EasyDialogAnimationConfiguration.bounded(),
  })  : _content = content,
        _decoration = decoration;

  /// Shortcut for [FullScreenDialog].
  factory EasyDialog.fullScreen({
    required Widget content,
    Object id,
    FullScreenWillPopCallback? androidWillPop,
    EasyDialogAnimationConfiguration animationConfiguration,
    EasyDialogDecoration<EasyDialog> decoration,
    Duration? autoHideDuration,
  }) = FullScreenDialog;

  /// Shortcut for [PositionedDialog].
  factory EasyDialog.positioned({
    required Widget content,
    EasyDialogPosition position,
    Object? id,
    EasyDialogAnimationConfiguration animationConfiguration,
    EasyDialogDecoration<EasyDialog> decoration,
    Duration? autoHideDuration,
  }) = PositionedDialog;

  /// Shortcut for [TooltipDialog].
  factory EasyDialog.tooltip({
    required Widget content,
    required Object targetId,
    Alignment alignment,
    Offset offset,
    Object? id,
    EasyDialogAnimationConfiguration animationConfiguration,
    EasyDialogDecoration<EasyDialog> decoration,
    Duration? autoHideDuration,
  }) = TooltipDialog;

  /// @nodoc
  @factory
  @protected
  EasyOverlayBoxInsertion createInsert(Widget decorated) =>
      DefaultEasyOverlayBoxInsertion(id: id, dialog: decorated);

  /// @nodoc
  @factory
  @protected
  EasyOverlayBoxRemoval createRemove() => DefaultEasyOverlayBoxRemoval(id: id);

  EasyDialog _copyWith({
    Widget? content,
    EasyDialogDecoration? decoration,
    EasyDialogContext? context,
  }) {
    final cloned = clone();
    cloned._decoration = decoration ?? _decoration;
    cloned._content = content ?? _content;
    cloned._context = context ?? _context;
    cloned._state = _state;

    return cloned;
  }

  /// @nodoc
  @visibleForTesting
  EasyDialog clone();

  @override
  @mustCallSuper
  @protected
  void init() {
    assert(_state == EasyDialogLifecycleState.created);
    _state = EasyDialogLifecycleState.initialized;
    decoration.init();
  }

  @override
  @mustCallSuper
  @protected
  void onShow() {
    assert(_state == EasyDialogLifecycleState.initialized);
    _state = EasyDialogLifecycleState.showing;
    decoration.onShow();
  }

  @override
  @mustCallSuper
  @protected
  void onShown() {
    _state = EasyDialogLifecycleState.shown;
    decoration.onShown();
  }

  @override
  @mustCallSuper
  @protected
  void onHide() {
    _state = EasyDialogLifecycleState.hiding;
    decoration.onHide();
  }

  @override
  @mustCallSuper
  @protected
  void onHidden() {
    _state = EasyDialogLifecycleState.hidden;
    decoration.onHidden();
  }

  @override
  @mustCallSuper
  @protected
  void dispose() {
    _state = EasyDialogLifecycleState.disposed;
    decoration.dispose();
  }

  EasyOverlayBoxInsertion _createInsert() {
    // The decorations are first, they could place the dialog themselves.
    final decorated = decoration._decorate(this).content;

    return createInsert(_place(RepaintBoundary(child: decorated)));
  }

  /// Prepares the [child] to be placed on the screen.
  ///
  /// The decorations that take the whole screen call it on their content, so
  /// only the innermost one is lifted by the keyboard, not the backgrounds.
  Widget _place(Widget child) {
    final presentation = context._presentation;
    final isIgnored = presentation.isPlaced || this is TooltipDialog;

    if (isIgnored) {
      return child;
    }

    presentation.isPlaced = true;

    return _KeyboardInset(dialogContext: context, child: child);
  }
}

/// Dialog lifecycle state.
enum EasyDialogLifecycleState {
  /// The dialog is created.
  created,

  /// The dialog is being initialized.
  ///
  /// Context is not available at this stage.
  initialized,

  /// The dialog is being displayed.
  showing,

  /// The dialog is displayed.
  shown,

  /// The dialog is not displayed.
  hidden,

  /// The dialog is being hidden.
  hiding,

  /// The dialog is disposed.
  disposed,
}

/// {@category Dialogs}
/// {@category Getting started}
/// Context that provides some useful methods and properties that are
/// associated with specific [EasyDialog].
final class EasyDialogContext {
  final List<EasyDialogDecoration> _decorations;
  final _Presentation _presentation;
  final Animation<double>? _animation;

  /// @nodoc
  EasyDialogContext._({
    required _Presentation presentation,
    required List<EasyDialogDecoration> decorations,
    Animation<double>? animation,
  })  : _presentation = presentation,
        _decorations = decorations,
        _animation = animation;

  /// @nodoc
  TickerProvider get vsync => _presentation.controller.overlay;

  /// Associated with dialog animation.
  Animation<double> get animation => _animation ?? _presentation.animation;

  /// Hide associated dialog.
  Future<void> hideDialog({
    bool instantly = false,
    Object? result,
  }) =>
      _presentation.dismiss(instantly: instantly, result: result);

  /// Get decoration of exact type.
  ///
  /// If could be useful when you need to get a decoration of a specific type to
  /// retrieve some values.
  T? getDecorationOfExactType<T extends EasyDialogDecoration>() {
    for (final d in _decorations) {
      if (d is T) return d;
    }

    return null;
  }

  T? getParentDecorationOfType<T extends EasyDialogDecoration>(
    EasyDialogDecoration child,
  ) {
    final childIndex = _decorations.indexOf(child);

    assert(childIndex != -1);

    for (var i = childIndex - 1; i >= 0; i--) {
      final decoration = _decorations[i];

      if (decoration is T) return decoration;
    }

    return null;
  }

  void _registerDecoration<T extends EasyDialogDecoration>(T decoration) =>
      _decorations.add(decoration);

  EasyDialogContext _withAnimation(Animation<double> animation) =>
      EasyDialogContext._(
        presentation: _presentation,
        decorations: _decorations,
        animation: animation,
      );
}

/// Connects an [EasyDialogsController] to its [FlutterEasyDialogs.scope].
extension EasyDialogsControllerHost on EasyDialogsController {
  /// It is `null` if the controller is not used by any scope.
  IEasyOverlay? get host => _overlay;

  void attach(IEasyOverlay host) {
    _overlay = host;
    _isClosed = false;
  }

  void detach() {
    _close();
    _overlay = null;
  }
}

/// {@category Dialogs}
/// {@category Getting started}
/// Shortcuts for [EasyDialog].
extension EasyDialogsX on EasyDialog {
  /// {@macro easy_dialogs_controller.show}
  ///
  /// It is shown above the whole application, use [FlutterEasyDialogs.of] to
  /// show it in a [FlutterEasyDialogs.scope].
  EasyDialogHandle<T> show<T extends Object?>() =>
      FlutterEasyDialogs.show<T>(this);

  /// Hides the last show of this very dialog, the same way as
  /// [EasyDialogHandle.hide].
  ///
  /// If it was never shown, hides the dialog of the application with the same
  /// [EasyDialog.id], see [FlutterEasyDialogs.hide].
  Future<void> hide({
    bool instantly = false,
    Object? result,
  }) {
    final lastShow = _context?._presentation;

    if (lastShow == null) {
      return FlutterEasyDialogs.hide(
        id: id,
        instantly: instantly,
        result: result,
      );
    }

    return lastShow.dismiss(instantly: instantly, result: result);
  }

  /// Whether the last show of this very dialog is not over, the same as
  /// [EasyDialogHandle.isShown].
  ///
  /// If it was never shown, looks for the dialog of the application with the
  /// same [EasyDialog.id], see [FlutterEasyDialogs.isShown].
  bool get isShown =>
      _context?._presentation.isShown ?? FlutterEasyDialogs.isShown(id: id);

  /// Decorate this dialog with [decoration].
  ///
  /// Returns another dialog, it could be shown even if this one is shown.
  EasyDialog decorate(EasyDialogDecoration decoration) =>
      _copyWith(decoration: this.decoration.chained(decoration))
        .._context = null
        .._state = EasyDialogLifecycleState.created;

  /// {@macro easy_dialog_animation.fade}
  EasyDialog fade({Curve curve = EasyDialogAnimation.defaultCurve}) => decorate(
        EasyDialogAnimation.fade(curve: curve),
      );

  /// {@macro easy_dialog_animation.expansion}
  EasyDialog expansion({Curve curve = EasyDialogAnimation.defaultCurve}) =>
      decorate(
        EasyDialogAnimation.expansion(curve: curve),
      );

  /// {@macro easy_dialog_animation.bounce}
  EasyDialog bounce({Curve curve = EasyDialogAnimation.defaultCurve}) =>
      decorate(
        EasyDialogAnimation.bounce(curve: curve),
      );

  /// {@macro easy_dialog_animation.slideHorizontal}
  EasyDialog slideHorizontal({
    Curve curve = EasyDialogAnimation.defaultCurve,
    HorizontalSlideDirection direction = _SlideHorizontal._defaultDirection,
  }) {
    return decorate(
      EasyDialogAnimation.slideHorizontal(
        curve: curve,
        direction: direction,
      ),
    );
  }

  /// {@macro easy_dialog_animation.slideVertical}
  EasyDialog slideVertical({
    Curve curve = EasyDialogAnimation.defaultCurve,
    VerticalSlideDirection direction = _SlideVertical._defaultDirection,
  }) {
    return decorate(
      EasyDialogAnimation.slideVertical(
        curve: curve,
        direction: direction,
      ),
    );
  }

  /// {@macro easy_dialog_animation.blurBackground}
  EasyDialog blurBackground({
    Color backgroundColor = _BlurBackground._defaultBackgroundColor,
    Curve curve = EasyDialogAnimation.defaultCurve,
    double amount = _BlurBackground._defaultAmount,
  }) {
    return decorate(
      EasyDialogAnimation.blurBackground(
        backgroundColor: backgroundColor,
        curve: curve,
        amount: amount,
      ),
    );
  }

  /// {@macro easy_dialog_animation.fadeBackground}
  EasyDialog fadeBackground({
    Color backgroundColor = _FadeBackground._defaultBackgroundColor,
    double blur = _FadeBackground._defaultBlur,
    Curve curve = EasyDialogAnimation.defaultCurve,
  }) {
    return decorate(
      EasyDialogAnimation.fadeBackground(
        backgroundColor: backgroundColor,
        blur: blur,
        curve: curve,
      ),
    );
  }

  /// {@macro easy_dialog_dismiss.animatedTap}
  EasyDialog animatedTap({
    Duration duration = _AnimatedTap._defaultDuration,
    double pressScale = _AnimatedTap._defaultPressScale,
    Curve curve = _AnimatedTap._defaultCurve,
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    HitTestBehavior? behavior,
    bool instantly = false,
  }) {
    return decorate(
      EasyDialogDismiss.animatedTap(
        duration: duration,
        pressScale: pressScale,
        curve: curve,
        onDismissed: onDismissed,
        willDismiss: willDismiss,
        behavior: behavior,
        instantly: instantly,
      ),
    );
  }

  /// {@macro easy_dialog_dismiss.tap}
  EasyDialog tap({
    HitTestBehavior behavior = _Tap._defaultBehavior,
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    bool instantly = false,
  }) {
    return decorate(
      EasyDialogDismiss.tap(
        behavior: behavior,
        onDismissed: onDismissed,
        willDismiss: willDismiss,
        instantly: instantly,
      ),
    );
  }

  /// {@macro easy_dialog_dismiss.tapOutside}
  EasyDialog tapOutside({
    OnEasyDismissed? onDismissed,
    EasyWillDismiss? willDismiss,
    bool instantly = false,
  }) {
    return decorate(
      EasyDialogDismiss.tapOutside(
        onDismissed: onDismissed,
        willDismiss: willDismiss,
        instantly: instantly,
      ),
    );
  }

  /// {@macro easy_dialog_dismiss.swipe}
  EasyDialog swipe({
    DismissDirection direction = _Swipe._defaultDirection,
    OnEasyDismissed? onDismissed,
    Widget? background,
    Widget? secondaryBackground,
    VoidCallback? onResize,
    Duration? resizeDuration,
    Map<DismissDirection, double> dismissThresholds =
        _Swipe._defaultDismissThresholds,
    Duration movementDuration = _Swipe._defaultMovementDuration,
    double crossAxisEndOffset = _Swipe._defaultCrossAxisEndOffset,
    DragStartBehavior dragStartBehavior = _Swipe._defaultDragStartBehavior,
    HitTestBehavior behavior = _Swipe._defaultBehavior,
    DismissUpdateCallback? onUpdate,
    EasyWillDismiss? willDismiss,
    bool instantly = true,
  }) {
    return decorate(
      EasyDialogDismiss.swipe(
        direction: direction,
        onDismissed: onDismissed,
        background: background,
        secondaryBackground: secondaryBackground,
        onResize: onResize,
        resizeDuration: resizeDuration,
        dismissThresholds: dismissThresholds,
        movementDuration: movementDuration,
        crossAxisEndOffset: crossAxisEndOffset,
        dragStartBehavior: dragStartBehavior,
        behavior: behavior,
        onUpdate: onUpdate,
        willDismiss: willDismiss,
        instantly: instantly,
      ),
    );
  }

  EasyDialog draggable({
    Rect? bounds,
  }) {
    return decorate(_Draggable(bounds: bounds));
  }

  /// {@macro easy_dialog_decoration.avoidKeyboard}
  EasyDialog avoidKeyboard() =>
      decorate(const EasyDialogDecoration.avoidKeyboard());
}

/// {@category Getting started}
/// Shortcuts for [Widget].
extension EasyDialogWidgetX on Widget {
  PositionedDialog positioned({
    EasyDialogPosition position = PositionedDialog.defaultPosition,
    EasyDialogAnimationConfiguration animationConfiguration =
        PositionedDialog.defaultAnimationConfiguration,
    Duration? autoHideDuration = PositionedDialog.defaultAutoHideDuration,
    EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
    Object? id,
  }) {
    return PositionedDialog(
      content: this,
      position: position,
      decoration: decoration,
      animationConfiguration: animationConfiguration,
      autoHideDuration: autoHideDuration,
      id: id,
    );
  }

  TooltipDialog tooltip({
    required Object targetId,
    Alignment alignment = TooltipDialog.defaultAlignment,
    Offset offset = Offset.zero,
    EasyDialogAnimationConfiguration animationConfiguration =
        TooltipDialog.defaultAnimationConfiguration,
    Duration? autoHideDuration,
    EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
    Object? id,
  }) {
    return TooltipDialog(
      content: this,
      targetId: targetId,
      alignment: alignment,
      offset: offset,
      animationConfiguration: animationConfiguration,
      autoHideDuration: autoHideDuration,
      decoration: decoration,
      id: id,
    );
  }

  FullScreenDialog fullScreen({
    EasyDialogAnimationConfiguration animationConfiguration =
        FullScreenDialog.defaultAnimationConfiguration,
    Duration? autoHideDuration,
    FullScreenWillPopCallback? androidWillPop,
    EasyDialogDecoration decoration = const EasyDialogDecoration.none(),
    Object id = FullScreenDialog.defaultId,
  }) {
    return FullScreenDialog(
      content: this,
      id: id,
      androidWillPop: androidWillPop,
      animationConfiguration: animationConfiguration,
      decoration: decoration,
      autoHideDuration: autoHideDuration,
    );
  }
}
