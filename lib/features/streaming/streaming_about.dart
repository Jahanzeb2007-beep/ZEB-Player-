import 'package:flutter/material.dart';

import 'streaming_strings.dart';

/// The statement that builds trust: only channels with an official free stream are shown.
/// Also add this text to the app's About page (see docs/STREAMING_INTEGRATION.md).
Future<void> showChannelLicenseNote(BuildContext context) {
  final s = StreamingStrings.of(context);
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(s.t('aboutTitle')),
      content: Text(s.t('aboutBody')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.t('ok')),
        ),
      ],
    ),
  );
}

/// A ready-made tile for the About / Settings page.
class ChannelLicenseTile extends StatelessWidget {
  const ChannelLicenseTile({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    return ListTile(
      leading: const Icon(Icons.verified_user_outlined),
      title: Text(s.t('aboutTitle')),
      subtitle: Text(s.t('aboutBody')),
    );
  }
}
