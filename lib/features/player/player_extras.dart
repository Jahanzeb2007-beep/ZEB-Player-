import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Extra player options, kept only on this phone. Every default equals the old behaviour,
/// so nothing changes for anyone until they open "More player options".
class PlayerExtras {
  PlayerExtras._();
  static const _kHide = 'px_hide_secs';
  static const _kSeek = 'px_seek_secs';
  static const _kKids = 'px_kids_lock';
  static const _kDeint = 'px_deinterlace';
  static const _kTwoSpeed = 'px_two_finger_speed';
  static const _kPip = 'px_pip_layout';

  /// Buttons shown inside the Picture-in-Picture window:
  /// 'seek' = back / play-pause / forward, 'queue' = previous / play-pause / next,
  /// 'play' = play-pause only, 'none' = no buttons.
  static const List<String> pipChoices = <String>['seek', 'queue', 'play', 'none'];

  static const List<int> hideChoices = <int>[2, 4, 6, 10, 20, 0]; // 0 = never
  static const List<int> seekChoices = <int>[5, 10, 15, 20, 30, 60];

  static Future<int> hideSeconds() async =>
      (await SharedPreferences.getInstance()).getInt(_kHide) ?? 4;
  static Future<int> seekSeconds() async =>
      (await SharedPreferences.getInstance()).getInt(_kSeek) ?? 10;
  static Future<bool> kidsLock() async =>
      (await SharedPreferences.getInstance()).getBool(_kKids) ?? false;
  static Future<bool> deinterlace() async =>
      (await SharedPreferences.getInstance()).getBool(_kDeint) ?? false;
  static Future<bool> twoFingerSpeed() async =>
      (await SharedPreferences.getInstance()).getBool(_kTwoSpeed) ?? true;
  static Future<String> pipLayout() async {
    final String v =
        (await SharedPreferences.getInstance()).getString(_kPip) ?? 'seek';
    return pipChoices.contains(v) ? v : 'seek';
  }

  static Future<void> setHideSeconds(int v) async =>
      (await SharedPreferences.getInstance()).setInt(_kHide, v);
  static Future<void> setSeekSeconds(int v) async =>
      (await SharedPreferences.getInstance()).setInt(_kSeek, v);
  static Future<void> setKidsLock(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kKids, v);
  static Future<void> setDeinterlace(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kDeint, v);
  static Future<void> setTwoFingerSpeed(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kTwoSpeed, v);
  static Future<void> setPipLayout(String v) async =>
      (await SharedPreferences.getInstance()).setString(_kPip, v);
}

String _tr(BuildContext c, String en, String ur, String hi) {
  final String code = Localizations.localeOf(c).languageCode;
  return code == 'ur' ? ur : (code == 'hi' ? hi : en);
}

String _pipLabel(BuildContext c, String v) => switch (v) {
  'seek' => _tr(c, 'Back / Play / Forward', 'پیچھے / پلے / آگے', 'पीछे / प्ले / आगे'),
  'queue' => _tr(c, 'Previous / Next', 'پچھلی / اگلی', 'पिछला / अगला'),
  'play' => _tr(c, 'Play-pause only', 'صرف پلے پاز', 'सिर्फ़ प्ले-पॉज़'),
  _ => _tr(c, 'No buttons', 'کوئی بٹن نہیں', 'कोई बटन नहीं'),
};

/// Settings > Player > More player options.
class PlayerExtrasSettings extends StatefulWidget {
  const PlayerExtrasSettings({super.key});
  @override
  State<PlayerExtrasSettings> createState() => _PlayerExtrasSettingsState();
}

class _PlayerExtrasSettingsState extends State<PlayerExtrasSettings> {
  int hide = 4, seek = 10;
  bool kids = false, deint = false, twoSpeed = true, loaded = false;
  String pip = 'seek';

  @override
  void initState() {
    super.initState();
    () async {
      final int h = await PlayerExtras.hideSeconds();
      final int s = await PlayerExtras.seekSeconds();
      final bool k = await PlayerExtras.kidsLock();
      final bool d = await PlayerExtras.deinterlace();
      final bool ts = await PlayerExtras.twoFingerSpeed();
      final String pl = await PlayerExtras.pipLayout();
      if (mounted) {
        setState(() {
          hide = h;
          seek = s;
          kids = k;
          deint = d;
          twoSpeed = ts;
          pip = pl;
          loaded = true;
        });
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _tr(context, 'Hide controls after', 'کنٹرولز چھپنے کا وقت',
              'कंट्रोल छिपने का समय'),
          style: tt.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final int v in PlayerExtras.hideChoices)
              ChoiceChip(
                label: Text(
                  v == 0
                      ? _tr(context, 'Never', 'کبھی نہیں', 'कभी नहीं')
                      : '$v s',
                ),
                selected: hide == v,
                onSelected: (_) {
                  setState(() => hide = v);
                  PlayerExtras.setHideSeconds(v);
                },
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          _tr(context, 'Seek step (double-tap, keys, remote)',
              'سیک کا وقفہ (ڈبل ٹیپ، کیز، ریموٹ)',
              'सीक की दूरी (डबल-टैप, कीज़, रिमोट)'),
          style: tt.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final int v in PlayerExtras.seekChoices)
              ChoiceChip(
                label: Text('$v s'),
                selected: seek == v,
                onSelected: (_) {
                  setState(() => seek = v);
                  PlayerExtras.setSeekSeconds(v);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_tr(context, 'Kids lock', 'بچوں کا لاک', 'किड्स लॉक')),
          subtitle: Text(
            _tr(
              context,
              'When the screen is locked, a child tapping does nothing: unlock needs a long press on the lock icon.',
              'اسکرین لاک ہو تو بچے کے ٹچ سے کچھ نہیں ہوگا: کھولنے کے لیے لاک آئیکن کو دبائے رکھنا ہوگا۔',
              'स्क्रीन लॉक होने पर बच्चे के टच से कुछ नहीं होगा: खोलने के लिए लॉक आइकन को दबाए रखना होगा।',
            ),
          ),
          value: kids,
          onChanged: (bool v) {
            setState(() => kids = v);
            PlayerExtras.setKidsLock(v);
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            _tr(context, 'Deinterlace', 'ڈی انٹرلیس', 'डी-इंटरलेस'),
          ),
          subtitle: Text(
            _tr(
              context,
              'Removes comb lines from old TV and DVD video. Works with the FFmpeg / mpv engines; applies to the next video you open.',
              'پرانی ٹی وی اور ڈی وی ڈی ویڈیو کی کنگھی نما لکیریں ہٹاتا ہے۔ FFmpeg / mpv انجن میں کام کرتا ہے؛ اگلی کھولی ہوئی ویڈیو پر لاگو ہوگا۔',
              'पुराने TV और DVD वीडियो की कंघी जैसी लाइनें हटाता है। FFmpeg / mpv इंजन में काम करता है; अगला वीडियो खोलने पर लागू होगा।',
            ),
          ),
          value: deint,
          onChanged: (bool v) {
            setState(() => deint = v);
            PlayerExtras.setDeinterlace(v);
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            _tr(
              context,
              'Two-finger speed',
              'دو انگلیوں سے رفتار',
              'दो उंगलियों से स्पीड',
            ),
          ),
          subtitle: Text(
            _tr(
              context,
              'Slide two fingers up or down together to change the playback speed. Pinching still zooms.',
              'دو انگلیاں ساتھ اوپر یا نیچے سرکائیں تو پلے بیک کی رفتار بدلتی ہے۔ چٹکی سے زوم پہلے کی طرح چلتا ہے۔',
              'दो उंगलियाँ साथ ऊपर या नीचे सरकाएँ तो प्लेबैक स्पीड बदलती है। चुटकी से ज़ूम पहले की तरह चलता है।',
            ),
          ),
          value: twoSpeed,
          onChanged: (bool v) {
            setState(() => twoSpeed = v);
            PlayerExtras.setTwoFingerSpeed(v);
          },
        ),
        const SizedBox(height: 12),
        Text(
          _tr(
            context,
            'Picture-in-Picture buttons',
            'پکچر اِن پکچر کے بٹن',
            'पिक्चर-इन-पिक्चर के बटन',
          ),
          style: tt.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final String v in PlayerExtras.pipChoices)
              ChoiceChip(
                label: Text(_pipLabel(context, v)),
                selected: pip == v,
                onSelected: (_) {
                  setState(() => pip = v);
                  PlayerExtras.setPipLayout(v);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _tr(
            context,
            'Keyboard and TV remote: Space / OK = play-pause, Left / Right = seek, Up / Down = volume, M = mute.',
            'کی بورڈ اور ٹی وی ریموٹ: اسپیس / OK = پلے پاز، بائیں / دائیں = سیک، اوپر / نیچے = والیوم، M = میوٹ۔',
            'कीबोर्ड और TV रिमोट: Space / OK = प्ले-पॉज़, बाएँ / दाएँ = सीक, ऊपर / नीचे = वॉल्यूम, M = म्यूट।',
          ),
          style: tt.bodySmall,
        ),
      ],
    );
  }
}

/// Keys used by the player for keyboard / DPAD control.
bool isPlayPauseKey(LogicalKeyboardKey k) =>
    k == LogicalKeyboardKey.space ||
    k == LogicalKeyboardKey.mediaPlayPause ||
    k == LogicalKeyboardKey.mediaPlay ||
    k == LogicalKeyboardKey.mediaPause;
