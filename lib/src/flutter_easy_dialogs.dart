import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_host.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_provider.dart';
import 'package:flutter_easy_dialogs/src/core/widget/overlay_scope.dart';
import 'package:flutter_easy_dialogs/src/tooltip/tooltip.dart';

/// {@category Dialogs}
/// {@category Getting started}
/// {@category Migration guide from 2.x to 3.x}
/// {@category FAQ}
/// Wrapper for providing an easy use of different custom dialogs.
///
/// There is a single one for the whole application, see [builder]. The static
/// methods and [EasyDialogsX.show] always use it.
///
/// See also:
///
/// * [FlutterEasyDialogs.scope] for the dialogs of a page or a widget.
final class FlutterEasyDialogs extends StatelessWidget {
  /// Child widget.
  final Widget child;

  final EasyDialogsController? _controller;
  final bool _isScope;

  /// Creates an instance of [FlutterEasyDialogs].
  const FlutterEasyDialogs({required this.child, super.key})
    : _controller = null,
      _isScope = false;

  /// {@template flutter_easy_dialogs.scope}
  /// Separate dialogs of a page or its part.
  ///
  /// They are shown above the [child] and removed with it, a page that is
  /// opened above covers them. The same [EasyDialog.id] could be used in
  /// different scopes.
  ///
  /// Use [of] or your own [EasyDialogsController] to show them. The scope does
  /// not dispose it, and only one scope could use it at the same time.
  ///
  /// To share a scope between several pages, wrap their nested [Navigator]
  /// with it.
  ///
  /// It has to be below [FlutterEasyDialogs] of the application and takes all
  /// the available space, so set the size of a small [child] outside of it.
  /// {@endtemplate}
  const FlutterEasyDialogs.scope({
    required this.child,
    EasyDialogsController? controller,
    super.key,
  }) : _controller = controller,
       _isScope = true;

  /// The controller of the closest [FlutterEasyDialogs.scope] or of the whole
  /// application if there is no scope above the [context].
  ///
  /// The [context] is not rebuilt when the controller of the scope is replaced,
  /// so call it right before a dialog is shown.
  ///
  /// Throws an error if there is no [FlutterEasyDialogs] at all.
  static EasyDialogsController of(BuildContext context) {
    final controller = maybeOf(context);

    if (controller == null) {
      throw FlutterError(
        'FlutterEasyDialogs.of() was called with a context that is not below '
        'FlutterEasyDialogs',
      );
    }

    return controller;
  }

  /// The same as [of], but returns `null` if there is no [FlutterEasyDialogs].
  static EasyDialogsController? maybeOf(BuildContext context) =>
      OverlayHostScope.maybeOf(context)?.controller;

  /// The controller of the whole application.
  ///
  /// Throws an error if [FlutterEasyDialogs] is not in the widget tree yet, see
  /// [builder].
  static EasyDialogsController get controller {
    final provider = OverlayProvider.stateKey.currentState;

    if (provider == null) {
      throw FlutterError(
        'FlutterEasyDialogs is not in the widget tree. '
        'Add MaterialApp(builder: FlutterEasyDialogs.builder()) and show the '
        'dialogs after the first frame.',
      );
    }

    return provider.controller;
  }

  /// {@macro easy_dialogs_controller.show}
  static EasyDialogHandle<T> show<T extends Object?>(EasyDialog dialog) =>
      controller.show<T>(dialog);

  /// {@macro easy_dialogs_controller.hide}
  static Future<void> hide({
    required Object id,
    bool instantly = false,
    Object? result,
  }) {
    return controller.hide(id: id, instantly: instantly, result: result);
  }

  /// {@macro easy_dialogs_controller.get}
  static EasyDialog get(Object id) => controller.get(id);

  /// {@macro easy_dialogs_controller.hideWhere}
  static Future<void> hideWhere<T extends EasyDialog>(
    bool Function(T dialog) test, {
    bool instantly = false,
  }) {
    return controller.hideWhere<T>(test, instantly: instantly);
  }

  /// {@macro easy_dialogs_controller.isShown}
  static bool isShown({required Object id}) => controller.isShown(id: id);

  /// For using in [MaterialApp.builder].
  static const builder = _builder;

  static TransitionBuilder _builder() =>
      (context, child) =>
          FlutterEasyDialogs(child: child ?? const SizedBox.shrink());

  @override
  Widget build(BuildContext context) => TooltipTargetsScope(
    child: _isScope
        ? OverlayScope(controller: _controller, child: child)
        : OverlayProvider(key: OverlayProvider.stateKey, child: child),
  );
}
