import 'package:flutter/material.dart';
import '../types.dart';

class VendyFullscreenRoute extends PageRouteBuilder<void> {
  VendyFullscreenRoute({
    required Widget child,
    SlideDirection direction = SlideDirection.up,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, widget) {
            final begin = _offsetFor(direction);
            final tween = Tween(begin: begin, end: Offset.zero)
                .chain(CurveTween(curve: Curves.easeOutCubic));
            return SlideTransition(
                position: animation.drive(tween), child: widget);
          },
        );

  static Offset _offsetFor(SlideDirection d) => switch (d) {
        SlideDirection.up => const Offset(0, 1),
        SlideDirection.down => const Offset(0, -1),
        SlideDirection.left => const Offset(1, 0),
        SlideDirection.right => const Offset(-1, 0),
      };
}
