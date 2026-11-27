import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engines/player_engine.dart';
import '../player/player_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<Video>> videos = load();
  String query = '';

  Future<List<Video>> load() async {
    final rows = await const MethodChannel('zeb/media').invokeListMethod<Map>('videos');
    return [for (final r in rows ?? <Map>[]) Video(r)];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Video>>(
        future: videos,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) {
            return Center(child: FilledButton(onPressed: () => setState(() { videos = load(); }), child: const Text('Allow video access')));
          }
          final list = s.data!.where((v) => v.name.toLowerCase().contains(query)).toList();
          return Column(children: [
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search)),
              onChanged: (t) => setState(() => query = t.toLowerCase()),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) => ListTile(
                  leading: const Icon(Icons.movie),
                  title: Text(list[i].name, maxLines: 2),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(video: list[i]))),
                ),
              ),
            ),
          ]);
        },
      );
}
