import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/player_engine.dart';

class EngineSettings extends StatefulWidget {
  const EngineSettings({super.key});
  @override
  State<EngineSettings> createState() => _EngineSettingsState();
}

class _EngineSettingsState extends State<EngineSettings> {
  int selected = 0;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) { if (mounted) setState(() => selected = p.getInt('engine') ?? 0); });
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final k in EngineKind.values)
          RadioListTile<int>(
            title: Text(k.label),
            value: k.index,
            groupValue: selected,
            onChanged: (v) async {
              setState(() => selected = v!);
              (await SharedPreferences.getInstance()).setInt('engine', v!);
            },
          ),
        const ListTile(title: Text('YouTube'), subtitle: SelectableText('https://youtube.com/@movexcinema')),
      ]);
}
