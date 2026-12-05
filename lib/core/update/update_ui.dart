import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/zeb_extra_text.dart';
import '../settings/settings_controller.dart';
import '../theme/zeb_theme.dart';
import 'update_service.dart';

String _mb(int bytes) =>
    bytes <= 0 ? '' : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

/// The small card that slides in at the top when the app opens and a new version exists.
/// It stays about 6 seconds, then goes away by itself, or at once when the user taps the cross.
class ZebUpdateBanner {
  ZebUpdateBanner._();

  static OverlayEntry? _entry;

  /// Called once after the home screen is on screen. Never blocks, never throws.
  static Future<void> runStartupCheck(
    BuildContext context,
    SettingsController settings,
  ) async {
    if (kZebStoreBuild || !settings.autoUpdateCheck) return;
    await Future<void>.delayed(const Duration(seconds: 4));
    if (!context.mounted) return;
    final ZebUpdateService s = ZebUpdateService.instance;
    await s.check();
    if (!context.mounted || !s.hasUpdate) return;
    _show(context);
  }

  static void _show(BuildContext context) {
    _entry?.remove();
    final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late final OverlayEntry entry;
    void close() {
      if (_entry == entry) {
        entry.remove();
        _entry = null;
      }
    }

    entry = OverlayEntry(
      builder: (BuildContext ctx) => _BannerCard(
        onClose: close,
        onUpdate: () {
          close();
          unawaited(showZebUpdateSheet(context));
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }
}

class _BannerCard extends StatefulWidget {
  const _BannerCard({required this.onClose, required this.onUpdate});
  final VoidCallback onClose;
  final VoidCallback onUpdate;

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard>
    with SingleTickerProviderStateMixin {
  static const Duration _stay = Duration(seconds: 6);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  )..forward();
  late final Animation<double> _in = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  Timer? _t;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _t = Timer(_stay, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_closing || !mounted) return;
    _closing = true;
    _t?.cancel();
    await _c.reverse();
    widget.onClose();
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ZebText t = ZebText.of(context);
    final ZebUpdateInfo? info = ZebUpdateService.instance.info;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: _in,
          builder: (BuildContext context, Widget? child) => Opacity(
            opacity: _in.value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - _in.value) * -40),
              child: child,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Material(
              elevation: 8,
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: <Color>[ZebColors.indigoDeep, ZebColors.indigo],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        12,
                        6,
                        10,
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.system_update_alt_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  t.t('updateAvailable'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                if (info != null)
                                  Text(
                                    '${t.t('newVersion')}: ${info.versionName}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 12.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onUpdate,
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: ZebColors.indigo,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            child: Text(
                              t.t('updateNow'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _dismiss,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                            tooltip: t.t('later'),
                          ),
                        ],
                      ),
                    ),
                    // A thin bar shows how long the card will stay.
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 1, end: 0),
                        duration: _stay,
                        builder: (BuildContext context, double v, _) =>
                            LinearProgressIndicator(
                              value: v,
                              minHeight: 3,
                              backgroundColor: Colors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet opened from the banner.
Future<void> showZebUpdateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext ctx) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ZebUpdatePanel(),
      ),
    ),
  );
}

/// The update status and the Update now button. Used by the sheet and by Settings > Software update.
class ZebUpdatePanel extends StatelessWidget {
  const ZebUpdatePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final ZebText t = ZebText.of(context);
    final ZebUpdateService s = ZebUpdateService.instance;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: s,
      builder: (BuildContext context, _) {
        final bool busy =
            s.state == ZebUpdateState.downloading ||
            s.state == ZebUpdateState.verifying ||
            s.state == ZebUpdateState.installing ||
            s.state == ZebUpdateState.checking;
        final String title = switch (s.state) {
          ZebUpdateState.checking => t.t('checking'),
          ZebUpdateState.upToDate => t.t('upToDate'),
          ZebUpdateState.downloading => t.t('downloading'),
          ZebUpdateState.verifying => t.t('verifying'),
          ZebUpdateState.installing => t.t('installing'),
          ZebUpdateState.needPermission => t.t('updateAvailable'),
          ZebUpdateState.error => t.t('softwareUpdate'),
          ZebUpdateState.available => t.t('updateAvailable'),
          ZebUpdateState.idle =>
            s.hasUpdate ? t.t('updateAvailable') : t.t('softwareUpdate'),
        };
        final ZebUpdateInfo? i = s.info;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  s.state == ZebUpdateState.upToDate
                      ? Icons.verified_rounded
                      : Icons.system_update_alt_rounded,
                  color: s.state == ZebUpdateState.upToDate
                      ? const Color(0xFF2E9E5B)
                      : cs.primary,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${t.t('installedVersion')}: ${s.installedName.isEmpty ? '…' : s.installedName}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (i != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                '${t.t('newVersion')}: ${i.versionName}${i.sizeBytes > 0 ? '  ·  ${t.t('size')}: ${_mb(i.sizeBytes)}' : ''}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (i.notes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  t.t('whatsNew'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  i.notes,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
            ],
            if (s.state == ZebUpdateState.downloading) ...<Widget>[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: s.progress > 0 ? s.progress : null,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${(s.progress * 100).round()}%',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
            if (s.state == ZebUpdateState.needPermission) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                t.t('allowInstall'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.primary,
                  height: 1.4,
                ),
              ),
            ],
            if (s.state == ZebUpdateState.error) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                switch (s.error) {
                  ZebUpdateError.network => t.t('noInternet'),
                  ZebUpdateError.badFile => t.t('badFile'),
                  _ => t.t('failed'),
                },
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.error, height: 1.4),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: s.hasUpdate
                  ? FilledButton.icon(
                      onPressed: busy ? null : s.downloadAndInstall,
                      icon: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(
                        t.t(
                          s.state == ZebUpdateState.error
                              ? 'tryAgain'
                              : 'updateNow',
                        ),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: busy ? null : s.check,
                      icon: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                      label: Text(
                        t.t(
                          s.state == ZebUpdateState.error
                              ? 'tryAgain'
                              : 'checkForUpdates',
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Settings > App and updates > Software update.
class ZebUpdatePage extends StatefulWidget {
  const ZebUpdatePage({super.key, required this.settings});
  final SettingsController settings;

  @override
  State<ZebUpdatePage> createState() => _ZebUpdatePageState();
}

class _ZebUpdatePageState extends State<ZebUpdatePage> {
  @override
  void initState() {
    super.initState();
    final ZebUpdateService s = ZebUpdateService.instance;
    unawaited(
      s.loadInstalled().then((_) {
        if (mounted) setState(() {});
      }),
    );
    if (!kZebStoreBuild) unawaited(s.check());
  }

  @override
  Widget build(BuildContext context) {
    final ZebText t = ZebText.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.t('softwareUpdate'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: ZebUpdatePanel(),
              ),
            ),
            const SizedBox(height: 10),
            ListenableBuilder(
              listenable: widget.settings,
              builder: (BuildContext context, _) => Card(
                child: SwitchListTile(
                  value: widget.settings.autoUpdateCheck,
                  onChanged: widget.settings.setAutoUpdateCheck,
                  title: Text(t.t('autoCheck')),
                  subtitle: Text(t.t('autoCheckSub')),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: Text(t.t('installHelpTitle')),
                shape: const Border(),
                collapsedShape: const Border(),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    t.t('installHelpBody'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
