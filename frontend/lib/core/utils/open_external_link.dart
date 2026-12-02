import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_toast.dart';

Future<void> openExternalLink(
    BuildContext context,
    String rawUrl,
    ) async {
  final uri = Uri.tryParse(rawUrl.trim());

  if (uri == null ||
      (uri.scheme != 'http' &&
          uri.scheme != 'https') ||
      uri.host.isEmpty) {
    AppToast.error('Invalid link.');
    return;
  }

  try {
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      AppToast.error('Could not open link.');
    }
  } catch (_) {
    if (context.mounted) {
      AppToast.error('Could not open link.');
    }
  }
}