import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/ui_strings.dart';

/// Battery-saver guide (Settings > Player).
///
/// Goal: ZEB Player keeps working when Battery saver is ON - every feature,
/// every screen, and later the MP3 / audio player and streaming too. Android
/// itself allows that for an app with a "playing" notification, but Xiaomi,
/// Huawei, Oppo, Vivo, Samsung, Tecno... add their own battery managers that
/// can stop background play. Those switches live in the phone's own settings,
/// so the app cannot change them silently: this screen shows the exact path for
/// the phone brand and opens the right system screen with one tap.
/// No permission is used and nothing is sent anywhere.

enum PhoneBrand { xiaomi, huawei, oppo, vivo, samsung, transsion, other }

/// Pure function (unit-tested): maps Build.MANUFACTURER / Build.BRAND to a brand.
PhoneBrand detectBrand(String manufacturer, [String brand = '']) {
  final m = '${manufacturer.toLowerCase()} ${brand.toLowerCase()}';
  bool has(List<String> k) => k.any(m.contains);
  if (has(['xiaomi', 'redmi', 'poco'])) return PhoneBrand.xiaomi;
  if (has(['huawei', 'honor'])) return PhoneBrand.huawei;
  if (has(['oppo', 'realme', 'oneplus'])) return PhoneBrand.oppo;
  if (has(['vivo', 'iqoo'])) return PhoneBrand.vivo;
  if (has(['samsung'])) return PhoneBrand.samsung;
  if (has(['tecno', 'infinix', 'itel', 'transsion']))
    return PhoneBrand.transsion;
  return PhoneBrand.other;
}

/// Guide text. Languages: en, ur, hi (anything else falls back to English).
class BatteryGuideText {
  static const langs = ['en', 'ur', 'hi'];

  static String _pick(Map<String, String> m, String lang) =>
      m[lang] ?? m['en']!;

  static String title(String l) => _pick(const {
        'en': 'Battery saver & background play',
        'ur': 'بیٹری سیور اور بیک گراؤنڈ پلے',
        'hi': 'बैटरी सेवर और बैकग्राउंड प्ले',
      }, l);

  static String tileSub(String l) => _pick(const {
        'en':
            'Sound stops when the screen is off (Xiaomi, Huawei, Oppo, Vivo…)? Open this guide.',
        'ur':
            'اسکرین بند ہونے پر آواز رک جائے (Xiaomi، Huawei، Oppo، Vivo…)؟ یہ گائیڈ کھولیں۔',
        'hi':
            'स्क्रीन बंद होने पर आवाज़ रुक जाए (Xiaomi, Huawei, Oppo, Vivo…)? यह गाइड खोलें।',
      }, l);

  static String intro(String l) => _pick(const {
        'en': 'ZEB Player is built to keep working when Battery saver is on: every feature stays available, '
            'it only uses lighter buffers and frame rate. Some phone brands add their own battery manager that can '
            'still close background play. Follow the steps for your phone once, and it keeps working.',
        'ur': 'ZEB Player اس طرح بنا ہے کہ بیٹری سیور لگا ہو تب بھی چلتا رہے: ہر فیچر موجود رہتا ہے، بس ایپ ہلکے بفر اور '
            'کم فریم ریٹ سے چلتی ہے۔ کچھ فون برانڈز کا اپنا بیٹری مینیجر بیک گراؤنڈ پلے بند کر سکتا ہے۔ اپنے فون کے '
            'مطابق نیچے کے مراحل ایک بار کر لیں، پھر ہمیشہ چلتا رہے گا۔',
        'hi': 'ZEB Player ऐसे बना है कि बैटरी सेवर चालू हो तब भी चलता रहे: हर फ़ीचर मौजूद रहता है, बस ऐप हल्के बफ़र और '
            'कम फ़्रेम रेट से चलती है। कुछ फ़ोन ब्रांड का अपना बैटरी मैनेजर बैकग्राउंड प्ले बंद कर सकता है। अपने फ़ोन के '
            'हिसाब से नीचे के स्टेप एक बार कर लें, फिर हमेशा चलता रहेगा।',
      }, l);

  static String statusSaverOn(String l) => _pick(const {
        'en': 'Battery saver is ON right now.',
        'ur': 'اس وقت بیٹری سیور آن ہے۔',
        'hi': 'अभी बैटरी सेवर चालू है।',
      }, l);
  static String statusSaverOff(String l) => _pick(const {
        'en': 'Battery saver is off right now.',
        'ur': 'اس وقت بیٹری سیور بند ہے۔',
        'hi': 'अभी बैटरी सेवर बंद है।',
      }, l);
  static String statusFree(String l) => _pick(const {
        'en': 'ZEB Player: battery restriction is OFF (good).',
        'ur': 'ZEB Player: بیٹری کی پابندی ہٹی ہوئی ہے (ٹھیک ہے)۔',
        'hi': 'ZEB Player: बैटरी पाबंदी हटी हुई है (ठीक है)।',
      }, l);
  static String statusLimited(String l) => _pick(const {
        'en':
            'ZEB Player: battery is optimised/limited. Use the buttons below.',
        'ur':
            'ZEB Player: بیٹری آپٹیمائز/محدود ہے۔ نیچے والے بٹن استعمال کریں۔',
        'hi':
            'ZEB Player: बैटरी ऑप्टिमाइज़/सीमित है। नीचे के बटन इस्तेमाल करें।',
      }, l);

  static String btnBattery(String l) => _pick(const {
        'en': 'Open battery settings',
        'ur': 'بیٹری سیٹنگز کھولیں',
        'hi': 'बैटरी सेटिंग्स खोलें',
      }, l);
  static String btnAutostart(String l) => _pick(const {
        'en': 'Open Autostart / App launch',
        'ur': 'آٹو اسٹارٹ / ایپ لانچ کھولیں',
        'hi': 'ऑटोस्टार्ट / ऐप लॉन्च खोलें',
      }, l);
  static String btnAppInfo(String l) => _pick(const {
        'en': 'Open App info',
        'ur': 'ایپ انفو کھولیں',
        'hi': 'ऐप इन्फ़ो खोलें',
      }, l);
  static String notOnThisPhone(String l) => _pick(const {
        'en':
            'This screen is not available on your phone. Please follow the steps below.',
        'ur':
            'یہ اسکرین آپ کے فون پر نہیں ملی۔ براہِ کرم نیچے کے مراحل ہاتھ سے کریں۔',
        'hi':
            'यह स्क्रीन आपके फ़ोन पर नहीं मिली। कृपया नीचे के स्टेप हाथ से करें।',
      }, l);

  static String yourPhone(String l) => _pick(const {
        'en': 'Your phone',
        'ur': 'آپ کا فون',
        'hi': 'आपका फ़ोन',
      }, l);
  static String allBrands(String l) => _pick(const {
        'en': 'Other phone brands',
        'ur': 'دوسرے فون برانڈز',
        'hi': 'दूसरे फ़ोन ब्रांड',
      }, l);

  static String brandName(PhoneBrand b, String l) => switch (b) {
        PhoneBrand.xiaomi => 'Xiaomi / Redmi / POCO',
        PhoneBrand.huawei => 'Huawei / Honor',
        PhoneBrand.oppo => 'Oppo / Realme / OnePlus',
        PhoneBrand.vivo => 'Vivo / iQOO',
        PhoneBrand.samsung => 'Samsung',
        PhoneBrand.transsion => 'Tecno / Infinix / itel',
        PhoneBrand.other => _pick(const {
            'en': 'Other / stock Android',
            'ur': 'دیگر / اسٹاک اینڈرائیڈ',
            'hi': 'अन्य / स्टॉक एंड्रॉइड'
          }, l),
      };

  /// Steps per brand. Menu names differ a little between phone versions;
  /// the buttons above open the closest system screen.
  static List<String> steps(PhoneBrand b, String l) => switch (b) {
        PhoneBrand.xiaomi => _pickList(const {
            'en': [
              'Settings > Apps > Manage apps > ZEB Player > turn Autostart ON.',
              'Same page: Battery saver (or "Battery") > choose "No restrictions".',
              'Open Recent apps, press and hold the ZEB Player card, tap the lock icon (keeps it from being cleared).',
            ],
            'ur': [
              'Settings > Apps > Manage apps > ZEB Player > Autostart آن کریں۔',
              'اسی صفحے پر Battery saver (یا Battery) > "No restrictions" چنیں۔',
              'Recent apps کھولیں، ZEB Player کارڈ کو دبائے رکھیں اور لاک کا نشان دبائیں (تاکہ صاف نہ ہو)۔',
            ],
            'hi': [
              'Settings > Apps > Manage apps > ZEB Player > Autostart चालू करें।',
              'उसी पेज पर Battery saver (या Battery) > "No restrictions" चुनें।',
              'Recent apps खोलें, ZEB Player कार्ड को दबाए रखें और लॉक आइकन दबाएँ (ताकि साफ़ न हो)।',
            ],
          }, l),
        PhoneBrand.huawei => _pickList(const {
            'en': [
              'Settings > Battery > App launch > ZEB Player > switch to "Manage manually".',
              'Turn ON: Auto-launch, Secondary launch, Run in background.',
              'Recent apps: lock the ZEB Player card (padlock icon).',
            ],
            'ur': [
              'Settings > Battery > App launch > ZEB Player > "Manage manually" کریں۔',
              'یہ تینوں آن کریں: Auto-launch، Secondary launch، Run in background۔',
              'Recent apps میں ZEB Player کارڈ لاک کر دیں (تالے کا نشان)۔',
            ],
            'hi': [
              'Settings > Battery > App launch > ZEB Player > "Manage manually" करें।',
              'ये तीनों चालू करें: Auto-launch, Secondary launch, Run in background।',
              'Recent apps में ZEB Player कार्ड लॉक कर दें (ताले का निशान)।',
            ],
          }, l),
        PhoneBrand.oppo => _pickList(const {
            'en': [
              'Settings > Battery > App battery management (or More battery settings) > ZEB Player > allow Background activity.',
              'Settings > Apps > Auto launch (or App management > ZEB Player) > turn Auto-launch ON.',
              'Recent apps: lock the ZEB Player card.',
            ],
            'ur': [
              'Settings > Battery > App battery management (یا More battery settings) > ZEB Player > Background activity کی اجازت دیں۔',
              'Settings > Apps > Auto launch (یا App management > ZEB Player) > Auto-launch آن کریں۔',
              'Recent apps میں ZEB Player کارڈ لاک کر دیں۔',
            ],
            'hi': [
              'Settings > Battery > App battery management (या More battery settings) > ZEB Player > Background activity की अनुमति दें।',
              'Settings > Apps > Auto launch (या App management > ZEB Player) > Auto-launch चालू करें।',
              'Recent apps में ZEB Player कार्ड लॉक कर दें।',
            ],
          }, l),
        PhoneBrand.vivo => _pickList(const {
            'en': [
              'Settings > Battery > Background power consumption management > ZEB Player > "Allow high background power consumption".',
              'iManager (or Settings) > App manager > Autostart > turn ZEB Player ON.',
              'Recent apps: lock the ZEB Player card.',
            ],
            'ur': [
              'Settings > Battery > Background power consumption management > ZEB Player > "Allow high background power consumption"۔',
              'iManager (یا Settings) > App manager > Autostart > ZEB Player آن کریں۔',
              'Recent apps میں ZEB Player کارڈ لاک کر دیں۔',
            ],
            'hi': [
              'Settings > Battery > Background power consumption management > ZEB Player > "Allow high background power consumption"।',
              'iManager (या Settings) > App manager > Autostart > ZEB Player चालू करें।',
              'Recent apps में ZEB Player कार्ड लॉक कर दें।',
            ],
          }, l),
        PhoneBrand.samsung => _pickList(const {
            'en': [
              'Settings > Battery (or Battery and device care) > Background usage limits.',
              'Open "Never sleeping apps" > add ZEB Player.',
              'Make sure ZEB Player is NOT in "Sleeping apps" or "Deep sleeping apps".',
            ],
            'ur': [
              'Settings > Battery (یا Battery and device care) > Background usage limits۔',
              '"Never sleeping apps" کھولیں > ZEB Player شامل کریں۔',
              'دیکھ لیں کہ ZEB Player "Sleeping apps" یا "Deep sleeping apps" میں نہ ہو۔',
            ],
            'hi': [
              'Settings > Battery (या Battery and device care) > Background usage limits।',
              '"Never sleeping apps" खोलें > ZEB Player जोड़ें।',
              'देख लें कि ZEB Player "Sleeping apps" या "Deep sleeping apps" में न हो।',
            ],
          }, l),
        PhoneBrand.transsion => _pickList(const {
            'en': [
              'Settings > Apps > ZEB Player > Battery > choose "No restrictions" (or "Unrestricted").',
              'Phone Master (or Settings > Battery) > Autostart / App launch > turn ZEB Player ON.',
              'Recent apps: lock the ZEB Player card.',
            ],
            'ur': [
              'Settings > Apps > ZEB Player > Battery > "No restrictions" (یا "Unrestricted") چنیں۔',
              'Phone Master (یا Settings > Battery) > Autostart / App launch > ZEB Player آن کریں۔',
              'Recent apps میں ZEB Player کارڈ لاک کر دیں۔',
            ],
            'hi': [
              'Settings > Apps > ZEB Player > Battery > "No restrictions" (या "Unrestricted") चुनें।',
              'Phone Master (या Settings > Battery) > Autostart / App launch > ZEB Player चालू करें।',
              'Recent apps में ZEB Player कार्ड लॉक कर दें।',
            ],
          }, l),
        PhoneBrand.other => _pickList(const {
            'en': [
              'Settings > Apps > ZEB Player > Battery > choose "Unrestricted" (or "Don\'t optimise").',
              'If your phone has "Autostart", "Background activity" or "App launch" settings, allow them for ZEB Player.',
              'Recent apps: lock the ZEB Player card if your phone offers it.',
            ],
            'ur': [
              'Settings > Apps > ZEB Player > Battery > "Unrestricted" (یا "Don\'t optimise") چنیں۔',
              'اگر فون میں "Autostart"، "Background activity" یا "App launch" کی سیٹنگ ہو تو ZEB Player کے لیے اجازت دیں۔',
              'اگر فون میں سہولت ہو تو Recent apps میں ZEB Player کارڈ لاک کر دیں۔',
            ],
            'hi': [
              'Settings > Apps > ZEB Player > Battery > "Unrestricted" (या "Don\'t optimise") चुनें।',
              'अगर फ़ोन में "Autostart", "Background activity" या "App launch" सेटिंग हो तो ZEB Player के लिए अनुमति दें।',
              'अगर फ़ोन में सुविधा हो तो Recent apps में ZEB Player कार्ड लॉक कर दें।',
            ],
          }, l),
      };

  static List<String> _pickList(Map<String, List<String>> m, String l) =>
      m[l] ?? m['en']!;
}

class BatteryGuideScreen extends StatefulWidget {
  const BatteryGuideScreen({super.key});
  @override
  State<BatteryGuideScreen> createState() => _BatteryGuideScreenState();
}

class _BatteryGuideScreenState extends State<BatteryGuideScreen>
    with WidgetsBindingObserver {
  static const _sys = MethodChannel('zeb/system');
  PhoneBrand brand = PhoneBrand.other;
  bool? saverOn, unrestricted;
  String? note;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from the system screen: refresh the status line.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final m = await _sys.invokeMethod<Map<dynamic, dynamic>>('batteryInfo');
      if (!mounted || m == null) return;
      setState(() {
        brand =
            detectBrand('${m['manufacturer'] ?? ''}', '${m['brand'] ?? ''}');
        saverOn = m['powerSave'] == true;
        unrestricted = m['unrestricted'] == true;
      });
    } catch (_) {}
  }

  Future<void> _open(String method, String lang) async {
    bool ok = false;
    try {
      ok = await _sys.invokeMethod<bool>(method) ?? false;
    } catch (_) {}
    if (mounted)
      setState(() => note = ok ? null : BatteryGuideText.notOnThisPhone(lang));
  }

  Widget _brandCard(PhoneBrand b, String l, {bool open = false}) => Card(
        child: ExpansionTile(
          initiallyExpanded: open,
          title: Text(BatteryGuideText.brandName(b, l)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, s) in BatteryGuideText.steps(b, l).indexed)
              Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${i + 1}. $s')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final code = UiStrings.of(context).locale.languageCode;
    final l = BatteryGuideText.langs.contains(code) ? code : 'en';
    final rtl = l == 'ur';
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(BatteryGuideText.title(l))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(BatteryGuideText.intro(l)),
          const SizedBox(height: 12),
          if (saverOn != null)
            Text(saverOn!
                ? BatteryGuideText.statusSaverOn(l)
                : BatteryGuideText.statusSaverOff(l)),
          if (unrestricted != null)
            Text(unrestricted!
                ? BatteryGuideText.statusFree(l)
                : BatteryGuideText.statusLimited(l)),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.battery_saver),
            label: Text(BatteryGuideText.btnBattery(l)),
            onPressed: () => _open('openBatterySettings', l),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.play_circle_outline),
            label: Text(BatteryGuideText.btnAutostart(l)),
            onPressed: () => _open('openAutostart', l),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.info_outline),
            label: Text(BatteryGuideText.btnAppInfo(l)),
            onPressed: () => _open('openAppSettings', l),
          ),
          if (note != null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(note!,
                    style: const TextStyle(color: Colors.orangeAccent))),
          const SizedBox(height: 16),
          Text(BatteryGuideText.yourPhone(l),
              style: Theme.of(context).textTheme.titleMedium),
          _brandCard(brand, l, open: true),
          const SizedBox(height: 8),
          Text(BatteryGuideText.allBrands(l),
              style: Theme.of(context).textTheme.titleMedium),
          for (final b in PhoneBrand.values)
            if (b != brand) _brandCard(b, l),
        ]),
      ),
    );
  }
}
