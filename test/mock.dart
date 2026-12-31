import 'package:flutter/material.dart';

class const FakeAnimation<T>(@override final T value) extends Animation<T> {
  @override
  AnimationStatus get status => AnimationStatus.completed;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}
}
