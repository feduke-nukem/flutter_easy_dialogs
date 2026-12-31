import 'dart:ui';

import 'package:flutter/material.dart';

/// Full screen blur widget.
class const EasyFullScreenBlur({
  /// Amount of blur applied to the background.
  required final double blur,

  /// Amount of opacity applied to the background.
  required final double opacity,

  /// Presented child below.
  required final Widget child,

  /// Background color.
  final Color? backgroundColor,
  super.key,
}) extends StatelessWidget {
  /// Creates an instance of [EasyFullScreenBlur].
  this;

  @override
  Widget build(BuildContext context) {
    final double sigmaX = blur, sigmaY = blur;

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: opacity,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigmaX, sigmaY: sigmaY),
              child: backgroundColor != null
                  ? ColoredBox(color: backgroundColor!)
                  : null,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
