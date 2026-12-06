import 'package:flutter/material.dart';

import 'share_controller.dart';
import 'share_discovery.dart';
import 'share_models.dart';
import 'share_native.dart';
import 'share_text.dart';

/// ZEB Share: send videos, music and photos to another phone, or receive them.
class ShareScreen extends StatefulWidget {
  const ShareScreen(
      {super.key, this.initial = const <({String uri, String name})>[]});

  /// Files already chosen (for example from the long-press menu of a video).
  final List<({String uri, String name})> initial;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen>
    with SingleTickerProviderStateMixin {
  final ShareController c = ShareController();
  late final TabController tabs = TabController(length: 2, vsync: this);
  final TextEditingController pinText = TextEditingController();

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    () async {
      await c.init();
      await c.addPicked(widget.initial);
      await c.startSearching();
    }();
  }

  void _onChange() {
    if (c.pendingOffer != null && tabs.index != 1) tabs.animateTo(1);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    c.dispose();
    tabs.dispose();
    pinText.dispose();
    super.dispose();
  }

  String _t(String k) => ShareText.of(context, k);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('title')),
        bottom: TabBar(controller: tabs, tabs: <Widget>[
          Tab(icon: const Icon(Icons.upload_rounded), text: _t('send')),
          Tab(icon: const Icon(Icons.download_rounded), text: _t('receive')),
        ]),
      ),
      body: TabBarView(
          controller: tabs, children: <Widget>[_sendTab(), _receiveTab()]),
    );
  }

  // ------------------------------------------------------------ send

  Widget _sendTab() {
    final ShareProgress? p = c.progress;
    return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
      if (p != null && !c.receiving) _progressCard(p),
      Text(_t('noFiles'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: <Widget>[
        ActionChip(
            avatar: const Icon(Icons.movie_outlined, size: 18),
            label: Text(_t('pickVideos')),
            onPressed: c.busy ? null : () => c.pick('video')),
        ActionChip(
            avatar: const Icon(Icons.music_note_outlined, size: 18),
            label: Text(_t('pickMusic')),
            onPressed: c.busy ? null : () => c.pick('audio')),
        ActionChip(
            avatar: const Icon(Icons.photo_outlined, size: 18),
            label: Text(_t('pickPhotos')),
            onPressed: c.busy ? null : () => c.pick('image')),
      ]),
      if (c.files.isNotEmpty) ...<Widget>[
        const SizedBox(height: 8),
        Text(
            '${c.files.length} ${_t('files')} · ${ShareText.bytes(c.totalBytes)}',
            style: Theme.of(context).textTheme.bodySmall),
        for (final ShareFile f in c.files)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.insert_drive_file_outlined),
            title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(ShareText.bytes(f.size)),
            trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: c.busy ? null : () => c.removeFile(f)),
          ),
      ],
      const Divider(height: 32),
      Text(_t('nearby'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (c.devices.isEmpty)
        Row(children: <Widget>[
          const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Expanded(child: Text(_t('searching'))),
        ]),
      for (final ShareDevice d in c.devices)
        Card(
          child: ListTile(
            leading: const Icon(Icons.smartphone),
            title: Text(d.name),
            subtitle: Text(d.address.address),
            trailing: const Icon(Icons.chevron_right),
            enabled: c.files.isNotEmpty && !c.busy,
            onTap: () => _askPinAndSend(d),
          ),
        ),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(children: <Widget>[
                  const Icon(Icons.bolt),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(_t('direct'),
                          style: Theme.of(context).textTheme.titleSmall)),
                ]),
                Text(_t('directSub'),
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: c.directBusy
                      ? null
                      : () => c.startDirect(asReceiver: false),
                  child: Text(_t('direct')),
                ),
                if (c.peers.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(_t('p2pTapPeer'),
                      style: Theme.of(context).textTheme.bodySmall),
                  for (final P2pPeer peer in c.peers)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.wifi_tethering),
                      title: Text(peer.name.isEmpty ? peer.address : peer.name),
                      onTap: c.directBusy ? null : () => c.connectPeer(peer),
                    ),
                ],
              ]),
        ),
      ),
      const SizedBox(height: 8),
      Text(_t('plainNote'), style: Theme.of(context).textTheme.bodySmall),
    ]);
  }

  Future<void> _askPinAndSend(ShareDevice d) async {
    pinText.clear();
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(d.name),
        content: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          Text(_t('enterPin')),
          const SizedBox(height: 12),
          TextField(
            controller: pinText,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, letterSpacing: 8),
          ),
        ]),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(_t('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(_t('connect'))),
        ],
      ),
    );
    if (go == true && pinText.text.trim().length >= 4) {
      await c.send(d, pinText.text);
    }
  }

  // ------------------------------------------------------------ receive

  Widget _receiveTab() {
    final ShareProgress? p = c.progress;
    final ShareOffer? o = c.pendingOffer;
    return ListView(padding: const EdgeInsets.all(16), children: <Widget>[
      if (!c.receiving) ...<Widget>[
        FilledButton.icon(
            onPressed: () => c.startReceiving(direct: false),
            icon: const Icon(Icons.wifi),
            label: Text(_t('startReceive'))),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
            onPressed: () => c.startReceiving(direct: true),
            icon: const Icon(Icons.bolt),
            label: Text(_t('direct'))),
        const SizedBox(height: 8),
        Text(_t('directSub'), style: Theme.of(context).textTheme.bodySmall),
      ] else ...<Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: <Widget>[
              Text(c.deviceName,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(_t('yourPin')),
              Text('${c.pin.substring(0, 3)} ${c.pin.substring(3)}',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      letterSpacing: 4, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(_t('pinHint'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
              if (c.addresses.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                    '${_t('yourAddress')}: ${c.addresses.join(' · ')}:${c.port}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
              if (c.p2p?.connected ?? false) ...<Widget>[
                const SizedBox(height: 8),
                Chip(
                    avatar: const Icon(Icons.bolt, size: 16),
                    label: Text(_t('p2pOn'))),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 8),
        if (o != null)
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('${o.senderName} ${_t('wantsToSend')}',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                        '${o.files.length} ${_t('files')} · ${ShareText.bytes(o.totalBytes)}'),
                    for (final ShareFile f in o.files.take(4))
                      Text('• ${f.name}',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (o.files.length > 4) Text('+${o.files.length - 4}'),
                    const SizedBox(height: 8),
                    Row(children: <Widget>[
                      FilledButton(
                          onPressed: () => c.answerOffer(true),
                          child: Text(_t('accept'))),
                      const SizedBox(width: 8),
                      OutlinedButton(
                          onPressed: () => c.answerOffer(false),
                          child: Text(_t('decline'))),
                    ]),
                  ]),
            ),
          )
        else if (p == null ||
            p.phase == SharePhase.idle ||
            p.phase == SharePhase.waiting)
          Row(children: <Widget>[
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Text(_t('waiting')),
          ]),
        if (p != null &&
            p.phase != SharePhase.idle &&
            p.phase != SharePhase.waiting)
          _progressCard(p),
        const SizedBox(height: 12),
        OutlinedButton(
            onPressed: c.stopReceiving, child: Text(_t('stopReceive'))),
      ],
    ]);
  }

  // ------------------------------------------------------------ progress

  Widget _progressCard(ShareProgress p) {
    String status;
    switch (p.phase) {
      case SharePhase.connecting:
        status =
            p.retries > 0 ? '${_t('retry')} (${p.retries})' : _t('connecting');
      case SharePhase.authenticating:
        status = _t('auth');
      case SharePhase.paused:
        status = _t('paused');
      case SharePhase.done:
        status = _t('done');
      case SharePhase.failed:
      case SharePhase.cancelled:
        status = ShareText.error(context, p.error?.code ?? 'other');
      default:
        status = _t('sending');
    }
    final bool running = !p.finished;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(status, style: Theme.of(context).textTheme.titleMedium),
              if (p.peerName.isNotEmpty)
                Text(p.peerName, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: p.phase == SharePhase.connecting ||
                          p.phase == SharePhase.authenticating
                      ? null
                      : p.fraction,
                  minHeight: 8),
              const SizedBox(height: 8),
              Text(
                  '${ShareText.bytes(p.doneBytes)} / ${ShareText.bytes(p.totalBytes)}  ·  ${p.filesDone}/${p.filesTotal}'),
              if (running && p.speedBps > 0)
                Text(
                    '${ShareText.bytes(p.speedBps.round())}/s  ·  ${ShareText.duration(p.etaSeconds)} ${_t('eta')}  ·  ${p.streams}x'),
              if (p.currentName.isNotEmpty && running)
                Text(p.currentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              if (p.phase == SharePhase.done)
                Text(_t('savedIn'),
                    style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Row(children: <Widget>[
                if (running && !c.receiving)
                  OutlinedButton(
                      onPressed: c.pauseResume,
                      child: Text(p.phase == SharePhase.paused
                          ? _t('resume')
                          : _t('pause'))),
                if (running) ...<Widget>[
                  const SizedBox(width: 8),
                  TextButton(onPressed: c.cancel, child: Text(_t('cancel')))
                ],
                if (!running)
                  TextButton(
                      onPressed: c.clearFinished, child: const Text('OK')),
              ]),
            ]),
      ),
    );
  }
}
