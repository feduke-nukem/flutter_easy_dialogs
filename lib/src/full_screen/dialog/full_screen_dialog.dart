import 'dart:async';

import 'package:flutter_easy_dialogs/src/core/core.dart';

typedef FullScreenWillPopCallback = FutureOr<bool> Function();

/// Dialog that is intended to cover the entire screen.
final class FullScreenDialog({
  required super.content,
  super.id = defaultId,

  /// Callback that is invoked when the user presses the back button or makes
  /// the back gesture on Android.
  ///
  /// The dialog is hidden if it returns `true`.
  ///
  /// If it is `null`, they do the same as a tap outside. The dialog stays on the
  /// screen if it has no [EasyDialogDismiss.tapOutside].
  final FullScreenWillPopCallback? androidWillPop,
  super.animationConfiguration = defaultAnimationConfiguration,
  super.decoration,
  super.autoHideDuration,
}) extends EasyDialog implements AndroidBackTarget {
  static const defaultId = '\$fullScreenDialog';

  static const defaultAnimationConfiguration =
      EasyDialogAnimationConfiguration.bounded(
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 300),
      );

  /// Creates an instance of [FullScreenDialog].
  this;

  @override
  Future<void> onAndroidPop() async {
    // The same dialog could be shown again before the answer.
    final context = this.context;

    if (androidWillPop == null) {
      return context.dismissAsTapOutside(this);
    }

    if (!await context.confirmDismiss(androidWillPop)) {
      return;
    }

    context.finishDismiss(
      onDismissed: context
          .getDecorationOfExactType<EasyDialogDismiss>()
          ?.onDismissed,
    );
  }

  @override
  EasyDialog clone() {
    return FullScreenDialog(
      content: content,
      id: id,
      androidWillPop: androidWillPop,
      animationConfiguration: animationConfiguration,
      decoration: decoration,
      autoHideDuration: autoHideDuration,
    );
  }
}
