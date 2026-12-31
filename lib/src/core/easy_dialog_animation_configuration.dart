import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/src/core/easy_dialogs_controller.dart';

/// {@category Dialogs}
/// {@category Migration guide from 2.x to 3.x}
/// {@template easy_dialog_animation_configuration}
/// Configuration of [EasyDialogAnimation].
///
/// This is typically used to configure the [Animation]
/// that is created by [EasyDialogsController] which implies to drive any
/// kind of animations that can be applied to the dialog.
/// {@endtemplate}
sealed class const EasyDialogAnimationConfiguration() {
  /// @nodoc
  this;

  /// See [AnimationController].
  const factory EasyDialogAnimationConfiguration.bounded({
    double? startValue,
    Duration duration,
    Duration reverseDuration,
    double lowerBound,
    double upperBound,
  }) = AnimationConfigurationBounded;

  /// See [AnimationController.unbounded].
  const factory EasyDialogAnimationConfiguration.unbounded({
    double startValue,
    Duration duration,
    Duration reverseDuration,
  }) = AnimationConfigurationUnbounded;

  /// Create configuration using an [AnimationController].
  ///
  /// * The [willDispose] is whether the controller should be disposed by
  /// [EasyDialogsController] when the dialog is dismissed. If several dialogs
  /// use the controller, the last one of them disposes it.
  ///
  /// * The [willForward] is whether the controller should be started by
  /// [EasyDialogsController] when the dialog is intended to be shown.
  ///
  /// * The [willReverse] is whether the controller should be reversed by
  /// [EasyDialogsController] when the dialog is intended to be dismissed.
  const factory EasyDialogAnimationConfiguration.withController(
    AnimationController controller, {
    bool willForward,
    bool willReverse,
    bool willDispose,
  }) = AnimationConfigurationWithController;

  /// @nodoc
  bool get willForward => true;

  /// @nodoc
  bool get willReverse => true;

  /// @nodoc
  bool get willDispose => true;

  /// @nodoc
  AnimationController createController(TickerProvider vsync);
}

final class const AnimationConfigurationWithController(
  final AnimationController controller, {
  @override final bool willForward = false,
  @override final bool willReverse = false,
  @override final bool willDispose = false,
}) extends EasyDialogAnimationConfiguration {
  @override
  AnimationController createController(TickerProvider vsync) => controller;
}

sealed class const AnimationConfigurationWithoutController()
    extends EasyDialogAnimationConfiguration;

final class const AnimationConfigurationBounded({
  double? startValue,
  final Duration duration = const Duration(milliseconds: 350),
  Duration? reverseDuration,
  final double lowerBound = 0.0,
  final double upperBound = 1.0,
}) extends AnimationConfigurationWithoutController {
  final Duration reverseDuration;
  final double startValue;
  this
    : this.startValue = startValue ?? lowerBound,
      this.reverseDuration = reverseDuration ?? duration,
      assert(upperBound >= lowerBound);

  @override
  AnimationController createController(TickerProvider vsync) =>
      AnimationController(
        value: startValue,
        duration: duration,
        reverseDuration: reverseDuration,
        lowerBound: lowerBound,
        upperBound: upperBound,
        vsync: vsync,
      );
}

final class const AnimationConfigurationUnbounded({
  final double startValue = 0.0,
  final Duration duration = const Duration(milliseconds: 350),
  Duration? reverseDuration,
}) extends AnimationConfigurationWithoutController {
  final Duration reverseDuration;
  this : this.reverseDuration = reverseDuration ?? duration;

  @override
  AnimationController createController(TickerProvider vsync) =>
      AnimationController.unbounded(
        value: startValue,
        duration: duration,
        reverseDuration: reverseDuration,
        vsync: vsync,
      );
}
