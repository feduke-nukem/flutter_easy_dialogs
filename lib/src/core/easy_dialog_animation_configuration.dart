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
sealed class EasyDialogAnimationConfiguration {
  /// @nodoc
  const EasyDialogAnimationConfiguration();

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

final class AnimationConfigurationWithController
    extends EasyDialogAnimationConfiguration {
  final AnimationController controller;
  @override
  final bool willForward;
  @override
  final bool willReverse;
  @override
  final bool willDispose;

  const AnimationConfigurationWithController(
    this.controller, {
    this.willForward = false,
    this.willReverse = false,
    this.willDispose = false,
  });

  @override
  AnimationController createController(TickerProvider vsync) => controller;
}

sealed class AnimationConfigurationWithoutController
    extends EasyDialogAnimationConfiguration {
  const AnimationConfigurationWithoutController();
}

final class AnimationConfigurationBounded
    extends AnimationConfigurationWithoutController {
  final Duration duration;
  final Duration reverseDuration;
  final double startValue;
  final double lowerBound;
  final double upperBound;

  const AnimationConfigurationBounded({
    double? startValue,
    Duration duration = const Duration(milliseconds: 350),
    Duration? reverseDuration,
    this.lowerBound = 0.0,
    this.upperBound = 1.0,
  })  : this.startValue = startValue ?? lowerBound,
        this.duration = duration,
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

final class AnimationConfigurationUnbounded
    extends AnimationConfigurationWithoutController {
  final Duration duration;
  final Duration reverseDuration;
  final double startValue;

  const AnimationConfigurationUnbounded({
    this.startValue = 0.0,
    Duration duration = const Duration(milliseconds: 350),
    Duration? reverseDuration,
  })  : this.duration = duration,
        this.reverseDuration = reverseDuration ?? duration;

  @override
  AnimationController createController(TickerProvider vsync) =>
      AnimationController.unbounded(
        value: startValue,
        duration: duration,
        reverseDuration: reverseDuration,
        vsync: vsync,
      );
}
