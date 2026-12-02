import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FormPopScope extends StatelessWidget {
  const FormPopScope({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;

        final shouldLeave = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Leave this page?'),
            content: const Text(
              'Unsaved changes may be lost. Do you want to go back?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Stay'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Go Back'),
              ),
            ],
          ),
        );

        if (shouldLeave == true && context.mounted) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else if (context.canPop()) {
            context.pop();
          }
        }
      },
      child: child,
    );
  }
}
