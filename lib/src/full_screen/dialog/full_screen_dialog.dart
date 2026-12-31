import 'dart:async';

import 'package:flutter_easy_dialogs/src/core/core.dart';

typedef FullScreenWillPopCallback = FutureOr<bool> Function();

/// Dialog that is intended to cover the entire screen.
final class FullScreenDialog extends EasyDialog implements AndroidBackTarget {
  static const defaultId = '\$fullScreenDialog';

  static const defaultAnimationConfiguration =
      EasyDialogAnimationConfiguration.bounded(
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 300),
      );

  /// Callback that is invoked when the user presses the back button or makes
  /// the back gesture on Android.
  final FullScreenWillPopCallback? androidWillPop;

  /// Creates an instance of [FullScreenDialog].
  FullScreenDialog({
    required super.content,
    super.id = defaultId,
    this.androidWillPop,
    super.animationConfiguration = defaultAnimationConfiguration,
    super.decoration,
    super.autoHideDuration,
  });

  @override
  Future<void> onAndroidPop() async {
    if (androidWillPop == null) {
      return;
    }

    // The same dialog could be shown again before the answer.
    final context = this.context;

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
