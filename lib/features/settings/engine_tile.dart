import 'package:flutter/material.dart';

import '../../engines/player_engine.dart';

/// Lists the video engines this app can use. The app chooses and remembers the best engine
/// for every video by itself (see PlayerSettings), so this list is for information.
class EngineSettings extends StatelessWidget {
  const EngineSettings({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.memory),
          title: Text('Video engines'),
          subtitle: Text(
              'The app picks the best engine for each video automatically.'),
        ),
        for (final k in EngineKind.values)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline, size: 18),
            title: Text(k.name),
          ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.smart_display_outlined),
          title: Text('YouTube'),
          subtitle: SelectableText('https://youtube.com/@movexcinema'),
        ),
      ]);
}
