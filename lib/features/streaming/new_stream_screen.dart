import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'channels_screen.dart';
import 'stream_history.dart';
import 'stream_opener.dart';
import 'streaming_strings.dart';

/// The body of the Network tab: paste a link, play it. Place it where HomeScreen now shows
/// the "coming soon" message (no Scaffold of its own, HomeScreen already has one).
class NewStreamScreen extends StatefulWidget {
  const NewStreamScreen({super.key});

  @override
  State<NewStreamScreen> createState() => _NewStreamScreenState();
}

class _NewStreamScreenState extends State<NewStreamScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _status;
  String? _error;
  List<String> _recent = const [];

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final list = await StreamHistory.load();
    if (mounted) setState(() => _recent = list);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.trim().isNotEmpty && mounted) {
      setState(() {
        _controller.text = text.trim();
        _error = null;
      });
    }
  }

  Future<void> _play([String? raw]) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final s = StreamingStrings.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _status = s.t('checking');
    });
    String? error;
    try {
      error = await StreamOpener.openRaw(
        context,
        raw ?? _controller.text,
        onStatus: (v) {
          if (mounted) setState(() => _status = v);
        },
      );
    } catch (_) {
      error = s.t('errOffline');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = null;
      _error = error;
    });
    _loadRecent();
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(s.t('title'), style: text.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          enabled: !_busy,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          minLines: 1,
          maxLines: 3,
          autocorrect: false,
          enableSuggestions: false,
          onSubmitted: (_) => _play(),
          decoration: InputDecoration(
            hintText: s.t('hint'),
            prefixIcon: const Icon(Icons.link),
            suffixIcon: IconButton(
              tooltip: s.t('paste'),
              icon: const Icon(Icons.content_paste),
              onPressed: _busy ? null : _paste,
            ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _play,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.play_arrow),
                label: Text(_busy ? (_status ?? s.t('checking')) : s.t('play')),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ChannelsScreen())),
              icon: const Icon(Icons.live_tv),
              label: Text(s.t('channels')),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 20, color: scheme.error),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(_error!,
                      style: text.bodyMedium?.copyWith(color: scheme.error))),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Text(s.t('youtubeNote'),
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        if (_recent.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text(s.t('recent'), style: text.titleMedium)),
              TextButton(
                onPressed: () async {
                  await StreamHistory.clear();
                  _loadRecent();
                },
                child: Text(s.t('clear')),
              ),
            ],
          ),
          for (final url in _recent)
            Dismissible(
              key: ValueKey(url),
              onDismissed: (_) async {
                await StreamHistory.remove(url);
                _loadRecent();
              },
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history),
                title: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: _busy
                    ? null
                    : () {
                        _controller.text = url;
                        _play(url);
                      },
              ),
            ),
        ],
      ],
    );
  }
}
