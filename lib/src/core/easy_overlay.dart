// ignore_for_file: prefer-match-file-name

import 'package:flutter/widgets.dart';

import 'core.dart';

/// {@category Overlay}
/// {@category Custom}
/// Controller for manipulating overlay with the dialogs.
///
/// It shows the [OverlayEntry] of a dialog.
///
/// It extends the [TickerProvider] interface,
/// which is used for providing animation tickers.
///
/// It is involved to be used for creating [AnimationController]
/// by [EasyDialogsController].
abstract interface class IEasyOverlay implements TickerProvider {
  /// Inserts the [entry] into an [OverlayState].
  ///
  /// The controller removes and disposes it. Removing throws if the [entry] was
  /// not inserted, so a fake in the tests has to insert it as well.
  void insert(OverlayEntry entry);
}
