import 'package:flutter/widgets.dart';

/// [CompoundAnimation] for multiplying two provided animations.
class MultiplyAnimation({required super.first, required super.next})
    extends CompoundAnimation<double> {
  /// Creates an instance of [MultiplyAnimation].
  this;

  @override
  double get value => first.value * next.value;
}
