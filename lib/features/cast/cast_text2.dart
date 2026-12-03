/// Extra Cast texts (advanced features, DLNA). Languages: en, ur, hi; others show English.
class CastText2 {
  static String _p(Map<String, String> m, String l) => m[l] ?? m['en']!;

  static String advanced(String l) => _p(const {
        'en': 'Advanced',
        'ur': 'ایڈوانس',
        'hi': 'एडवांस',
      }, l);
  static String sendSubs(String l) => _p(const {
        'en': 'Send phone subtitles to TV',
        'ur': 'فون کے سب ٹائٹل ٹی وی پر بھیجیں',
        'hi': 'फ़ोन के सब टाइटल टीवी पर भेजें',
      }, l);
  static String sendSubsHelp(String l) => _p(const {
        'en':
            'Uses the subtitles made offline on this phone (English, Urdu or Hindi). The video restarts on the TV at the same second.',
        'ur':
            'فون پر آف لائن بنے سب ٹائٹل استعمال ہوتے ہیں (کوئی بھی زبان، ترجمہ بھی)۔ ویڈیو ٹی وی پر اسی سیکنڈ سے دوبارہ شروع ہوتی ہے۔',
        'hi':
            'फ़ोन पर ऑफ़लाइन बने सब टाइटल इस्तेमाल होते हैं (कोई भी ज़ुबान, अनुवाद भी)। वीडियो टीवी पर उसी सेकंड से दोबारा शुरू होता है।',
      }, l);
  static String noPhoneSubs(String l) => _p(const {
        'en':
            'No subtitles on the phone yet. Tap the CC button in the player first.',
        'ur': 'فون پر ابھی کوئی سب ٹائٹل نہیں۔ پہلے پلیئر میں CC بٹن دبائیں۔',
        'hi': 'फ़ोन पर अभी कोई सब टाइटल नहीं। पहले प्लेयर में CC बटन दबाएँ।',
      }, l);
  static String sent(String l) => _p(const {
        'en': 'Subtitles sent to the TV',
        'ur': 'سب ٹائٹل ٹی وی پر بھیج دیے',
        'hi': 'सब टाइटल टीवी पर भेज दिए',
      }, l);
  static String sendFailed(String l) => _p(const {
        'en': 'Could not send subtitles',
        'ur': 'سب ٹائٹل نہیں بھیجے جا سکے',
        'hi': 'सब टाइटल नहीं भेजे जा सके',
      }, l);
  static String styleTitle(String l) => _p(const {
        'en': 'Subtitle look on the TV',
        'ur': 'ٹی وی پر سب ٹائٹل کا انداز',
        'hi': 'टीवी पर सब टाइटल का अंदाज़',
      }, l);
  static String size(String l) =>
      _p(const {'en': 'Size', 'ur': 'سائز', 'hi': 'साइज़'}, l);
  static String textColor(String l) => _p(
      const {'en': 'Text colour', 'ur': 'لفظوں کا رنگ', 'hi': 'अक्षरों का रंग'},
      l);
  static String background(String l) =>
      _p(const {'en': 'Background', 'ur': 'پس منظر', 'hi': 'बैकग्राउंड'}, l);
  static String white(String l) =>
      _p(const {'en': 'White', 'ur': 'سفید', 'hi': 'सफ़ेद'}, l);
  static String yellow(String l) =>
      _p(const {'en': 'Yellow', 'ur': 'پیلا', 'hi': 'पीला'}, l);
  static String cyan(String l) =>
      _p(const {'en': 'Cyan', 'ur': 'آسمانی', 'hi': 'आसमानी'}, l);
  static String green(String l) =>
      _p(const {'en': 'Green', 'ur': 'سبز', 'hi': 'हरा'}, l);
  static String bgNone(String l) =>
      _p(const {'en': 'None', 'ur': 'کوئی نہیں', 'hi': 'कोई नहीं'}, l);
  static String bgDim(String l) =>
      _p(const {'en': 'Soft', 'ur': 'ہلکا', 'hi': 'हल्का'}, l);
  static String bgSolid(String l) =>
      _p(const {'en': 'Solid', 'ur': 'گہرا', 'hi': 'गहरा'}, l);
  static String audioTrack(String l) => _p(
      const {'en': 'Audio track', 'ur': 'آڈیو ٹریک', 'hi': 'ऑडियो ट्रैक'}, l);
  static String dlnaNote(String l) => _p(const {
        'en':
            'Connected through DLNA: the video plays on the TV. Subtitle and audio-track options need a Chromecast TV.',
        'ur':
            'DLNA کے ذریعے جڑا ہے: ویڈیو ٹی وی پر چلتی ہے۔ سب ٹائٹل اور آڈیو ٹریک کے آپشن Chromecast ٹی وی پر چلتے ہیں۔',
        'hi':
            'DLNA से जुड़ा है: वीडियो टीवी पर चलता है। सब टाइटल और ऑडियो ट्रैक के विकल्प Chromecast टीवी पर चलते हैं।',
      }, l);
  static String rokuNote(String l) => _p(const {
        'en':
            'Connected to Roku: play, pause, stop and volume work. Seeking skips in steps of about 10 seconds. A Roku cannot show phone subtitles. If it does not connect, on the Roku set Settings > System > Advanced system settings > Control by mobile apps > Network access to Default or Permissive.',
        'ur':
            'Roku سے جڑا ہے: چلانا، روکنا، بند کرنا اور آواز چلتے ہیں۔ آگے پیچھے جانا تقریباً 10 سیکنڈ کے قدموں میں ہوتا ہے۔ Roku فون کے سب ٹائٹل نہیں دکھا سکتا۔ اگر نہ جڑے تو Roku میں Settings > System > Advanced system settings > Control by mobile apps > Network access کو Default یا Permissive کریں۔',
        'hi':
            'Roku से जुड़ा है: चलाना, रोकना, बंद करना और आवाज़ चलते हैं। आगे-पीछे जाना लगभग 10 सेकंड के क़दमों में होता है। Roku फ़ोन के सब टाइटल नहीं दिखा सकता। न जुड़े तो Roku में Settings > System > Advanced system settings > Control by mobile apps > Network access को Default या Permissive करें।',
      }, l);
  static String dlnaTag(String l) =>
      _p(const {'en': 'DLNA', 'ur': 'DLNA', 'hi': 'DLNA'}, l);

  // ---- every TV: Kodi and "TV web browser"
  static String browserBtn(String l) => _p(const {
        'en': 'Any TV with a web browser',
        'ur': 'ویب براؤزر والا کوئی بھی ٹی وی',
        'hi': 'वेब ब्राउज़र वाला कोई भी टीवी',
      }, l);
  static String browserOpen(String l) => _p(const {
        'en': 'On the TV, open the web browser and type this address:',
        'ur': 'ٹی وی پر ویب براؤزر کھولیں اور یہ ایڈریس لکھیں:',
        'hi': 'टीवी पर वेब ब्राउज़र खोलें और यह एड्रेस लिखें:',
      }, l);
  static String browserHelp(String l) => _p(const {
        'en':
            'The phone and the TV must be on the same Wi-Fi. Nothing is installed on the TV. This works on smart TVs, set-top boxes and open-source systems that have a browser.',
        'ur':
            'فون اور ٹی وی ایک ہی وائی فائی پر ہوں۔ ٹی وی پر کچھ انسٹال نہیں ہوتا۔ یہ اسمارٹ ٹی وی، سیٹ ٹاپ باکس اور ایسے اوپن سورس سسٹم پر چلتا ہے جن میں براؤزر ہو۔',
        'hi':
            'फ़ोन और टीवी एक ही वाई-फ़ाई पर हों। टीवी पर कुछ इंस्टॉल नहीं होता। यह स्मार्ट टीवी, सेट-टॉप बॉक्स और ऐसे ओपन-सोर्स सिस्टम पर चलता है जिनमें ब्राउज़र हो।',
      }, l);
  static String browserWaiting(String l) => _p(const {
        'en': 'Waiting for the TV to open the address…',
        'ur': 'ٹی وی کے ایڈریس کھولنے کا انتظار ہے…',
        'hi': 'टीवी के एड्रेस खोलने का इंतज़ार है…',
      }, l);
  static String kodiBtn(String l) => _p(const {
        'en': 'Kodi / LibreELEC / OSMC (by address)',
        'ur': 'Kodi / LibreELEC / OSMC (ایڈریس سے)',
        'hi': 'Kodi / LibreELEC / OSMC (एड्रेस से)',
      }, l);
  static String kodiTitle(String l) => _p(const {
        'en': 'Kodi address',
        'ur': 'Kodi کا ایڈریس',
        'hi': 'Kodi का एड्रेस',
      }, l);
  static String kodiHint(String l) => _p(const {
        'en': 'e.g. 192.168.1.30 or 192.168.1.30:8080',
        'ur': 'مثلاً 192.168.1.30 یا 192.168.1.30:8080',
        'hi': 'जैसे 192.168.1.30 या 192.168.1.30:8080',
      }, l);
  static String kodiHelp(String l) => _p(const {
        'en':
            'In Kodi turn on: Settings > Services > Control > Allow remote control via HTTP.',
        'ur':
            'Kodi میں آن کریں: Settings > Services > Control > Allow remote control via HTTP۔',
        'hi':
            'Kodi में चालू करें: Settings > Services > Control > Allow remote control via HTTP।',
      }, l);
  static String speed(String l) =>
      _p(const {'en': 'Speed', 'ur': 'رفتار', 'hi': 'रफ़्तार'}, l);
  static String speedNo(String l) => _p(const {
        'en': 'This TV does not accept speed changes.',
        'ur': 'یہ ٹی وی رفتار بدلنا قبول نہیں کرتا۔',
        'hi': 'यह टीवी रफ़्तार बदलना स्वीकार नहीं करता।',
      }, l);
  static String kodiNote(String l) => _p(const {
        'en':
            'Connected to Kodi: play, pause, seek, volume and subtitles work. Subtitle style and speed are Chromecast only.',
        'ur':
            'Kodi سے جڑا ہے: چلانا، روکنا، آگے پیچھے، آواز اور سب ٹائٹل چلتے ہیں۔ سب ٹائٹل کا انداز اور رفتار صرف Chromecast پر ہیں۔',
        'hi':
            'Kodi से जुड़ा है: चलाना, रोकना, आगे-पीछे, आवाज़ और सब टाइटल चलते हैं। सब टाइटल का अंदाज़ और रफ़्तार सिर्फ़ Chromecast पर हैं।',
      }, l);
  static String browserTag(String l) =>
      _p(const {'en': 'Browser', 'ur': 'براؤزر', 'hi': 'ब्राउज़र'}, l);
}
