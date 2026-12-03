import 'package:flutter/material.dart';

import 'cast_v2_models.dart';
import 'cast_v2_text.dart';

/// A plain list of TVs (name + address). Its empty state ("No compatible TV found")
/// is used by the Cast sheet when the search found nothing.
class CastV2Panel extends StatelessWidget {
  const CastV2Panel({
    super.key,
    required this.devices,
    this.onSelect,
    this.language = 'en',
    this.showTitle = true,
  });

  final List<TvDevice> devices;
  final ValueChanged<TvDevice>? onSelect;
  final String language;

  /// The Cast sheet already has its own title, so it turns this off.
  final bool showTitle;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (showTitle)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(castV2String('cast', language: language),
                    style: Theme.of(context).textTheme.titleLarge),
              ),
            for (final d in devices)
              ListTile(
                title: Text(d.name),
                subtitle: Text(d.host ?? d.protocol?.name ?? ''),
                onTap: onSelect == null ? null : () => onSelect!(d),
              ),
            if (devices.isEmpty)
              ListTile(title: Text(castV2String('no_tv', language: language))),
          ],
        ),
      );
}
