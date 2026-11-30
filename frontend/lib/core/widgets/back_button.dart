
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Automatically goes back, or opens the fallback route.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.fallbackRoute = '/dashboard',
    this.color = const Color(0xFF173B63),
    this.iconSize = 26,
    this.tooltip = 'Go back',
  });

  final String fallbackRoute;
  final Color color;
  final double iconSize;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        Icons.arrow_back_rounded,
        color: color,
        size: iconSize,
      ),
      tooltip: tooltip,
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackRoute);
        }
      },
    );
  }
}
