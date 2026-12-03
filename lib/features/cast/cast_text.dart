/// Text of the Cast screens. Languages: en, ur, hi (any other language shows English here,
/// like the first-run pages).
class CastText {
  static String _p(Map<String, String> m, String l) => m[l] ?? m['en']!;
  static String _n(String s, String name) => s.replaceAll('{name}', name);

  static String title(String l) => _p(const {
        'en': 'Cast to TV',
        'ur': 'ٹی وی پر کاسٹ کریں',
        'hi': 'टीवी पर कास्ट करें'
      }, l);
  static String scanning(String l) => _p(const {
        'en': 'Looking for TVs on your Wi-Fi…',
        'ur': 'آپ کے وائی فائی پر ٹی وی تلاش ہو رہے ہیں…',
        'hi': 'आपके वाई-फ़ाई पर टीवी ढूँढे जा रहे हैं…',
      }, l);
  static String rescan(String l) => _p(const {
        'en': 'Search again',
        'ur': 'دوبارہ تلاش کریں',
        'hi': 'दोबारा ढूँढें'
      }, l);
  static String noneFound(String l) => _p(const {
        'en': 'No TV found yet.',
        'ur': 'ابھی تک کوئی ٹی وی نہیں ملا۔',
        'hi': 'अभी तक कोई टीवी नहीं मिला।',
      }, l);
  static String tips(String l) => _p(const {
        'en':
            '• Phone and TV must be on the SAME Wi-Fi.\n• Turn the TV on (not deep standby).\n• Turn off VPN on the phone.\n• Some routers block device discovery ("AP isolation" / "client isolation"): switch it off, or type the TV address below.',
        'ur':
            '• فون اور ٹی وی ایک ہی وائی فائی پر ہوں۔\n• ٹی وی آن ہو (گہری سٹینڈ بائی میں نہ ہو)۔\n• فون پر VPN بند کریں۔\n• کچھ راؤٹر ڈیوائس ڈھونڈنے سے روکتے ہیں ("AP isolation" / "client isolation")؛ اسے بند کریں، یا نیچے ٹی وی کا ایڈریس لکھیں۔',
        'hi':
            '• फ़ोन और टीवी एक ही वाई-फ़ाई पर हों।\n• टीवी चालू हो (गहरे स्टैंडबाय में नहीं)।\n• फ़ोन पर VPN बंद करें।\n• कुछ राउटर डिवाइस ढूँढने से रोकते हैं ("AP isolation" / "client isolation"); उसे बंद करें, या नीचे टीवी का एड्रेस लिखें।',
      }, l);
  static String enterIp(String l) => _p(const {
        'en': 'Type TV address (IP)',
        'ur': 'ٹی وی کا ایڈریس (IP) لکھیں',
        'hi': 'टीवी का एड्रेस (IP) लिखें'
      }, l);
  static String ipHint(String l) => _p(const {
        'en': 'e.g. 192.168.1.25',
        'ur': 'مثلاً 192.168.1.25',
        'hi': 'जैसे 192.168.1.25'
      }, l);
  static String cancel(String l) =>
      _p(const {'en': 'Cancel', 'ur': 'منسوخ', 'hi': 'रद्द करें'}, l);
  static String connect(String l) =>
      _p(const {'en': 'Connect', 'ur': 'جوڑیں', 'hi': 'जोड़ें'}, l);
  static String speaker(String l) =>
      _p(const {'en': 'Speaker', 'ur': 'اسپیکر', 'hi': 'स्पीकर'}, l);

  // Connection status line
  static String stIdle(String l) => _p(const {
        'en': 'Not connected',
        'ur': 'جڑا ہوا نہیں',
        'hi': 'जुड़ा नहीं है'
      }, l);
  static String stConnecting(String l, String n) => _n(
      _p(const {
        'en': 'Connecting to {name}…',
        'ur': '{name} سے جڑ رہا ہے…',
        'hi': '{name} से जुड़ रहा है…',
      }, l),
      n);
  static String stConnected(String l, String n) => _n(
      _p(const {
        'en': 'Connected to {name}',
        'ur': '{name} سے جڑ گیا',
        'hi': '{name} से जुड़ गया',
      }, l),
      n);
  static String stReconnecting(String l, String n) => _n(
      _p(const {
        'en': 'Connection lost. Reconnecting to {name}…',
        'ur': 'رابطہ ٹوٹ گیا۔ {name} سے دوبارہ جڑ رہا ہے…',
        'hi': 'कनेक्शन टूट गया। {name} से दोबारा जुड़ रहा है…',
      }, l),
      n);

  // Player state
  static String sending(String l) => _p(const {
        'en': 'Sending the video to the TV…',
        'ur': 'ویڈیو ٹی وی کو بھیجی جا رہی ہے…',
        'hi': 'वीडियो टीवी को भेजा जा रहा है…'
      }, l);
  static String playing(String l) => _p(const {
        'en': 'Playing on TV',
        'ur': 'ٹی وی پر چل رہی ہے',
        'hi': 'टीवी पर चल रही है'
      }, l);
  static String paused(String l) => _p(const {
        'en': 'Paused on TV',
        'ur': 'ٹی وی پر رکی ہوئی ہے',
        'hi': 'टीवी पर रुकी है'
      }, l);
  static String buffering(String l) => _p(const {
        'en': 'TV is buffering…',
        'ur': 'ٹی وی بفر کر رہا ہے…',
        'hi': 'टीवी बफ़र कर रहा है…'
      }, l);
  static String finished(String l) =>
      _p(const {'en': 'Finished', 'ur': 'ختم ہو گئی', 'hi': 'पूरी हो गई'}, l);
  static String ready(String l) => _p(const {
        'en': 'Choose a video to cast',
        'ur': 'کاسٹ کرنے کے لیے ویڈیو چنیں',
        'hi': 'कास्ट करने के लिए वीडियो चुनें'
      }, l);
  static String volume(String l) => _p(
      const {'en': 'TV volume', 'ur': 'ٹی وی کی آواز', 'hi': 'टीवी की आवाज़'},
      l);
  static String subtitles(String l) => _p(const {
        'en': 'Subtitles on TV',
        'ur': 'ٹی وی پر سب ٹائٹل',
        'hi': 'टीवी पर सबटाइटल'
      }, l);
  static String stop(String l) => _p(const {
        'en': 'Stop casting',
        'ur': 'کاسٹ بند کریں',
        'hi': 'कास्ट बंद करें'
      }, l);
  static String changeTv(String l) => _p(const {
        'en': 'Choose another TV',
        'ur': 'دوسرا ٹی وی چنیں',
        'hi': 'दूसरा टीवी चुनें'
      }, l);
  static String openSettings(String l) => _p(const {
        'en': 'Open settings',
        'ur': 'سیٹنگز کھولیں',
        'hi': 'सेटिंग्स खोलें'
      }, l);
  static String tryAgain(String l) => _p(const {
        'en': 'Try again',
        'ur': 'دوبارہ کوشش کریں',
        'hi': 'फिर कोशिश करें'
      }, l);

  // Errors
  static String errPermission(String l) => _p(const {
        'en':
            'Android needs the "Nearby devices" permission to find TVs. Allow it in the app settings.',
        'ur':
            'ٹی وی تلاش کرنے کے لیے اینڈرائیڈ کو "Nearby devices" کی اجازت چاہیے۔ ایپ سیٹنگز میں اجازت دیں۔',
        'hi':
            'टीवी ढूँढने के लिए एंड्रॉयड को "Nearby devices" की अनुमति चाहिए। ऐप सेटिंग्स में अनुमति दें।',
      }, l);
  static String errNoWifi(String l) => _p(const {
        'en':
            'No Wi-Fi found. Connect the phone to the same Wi-Fi as the TV (or turn on the phone hotspot for the TV).',
        'ur':
            'وائی فائی نہیں ملا۔ فون کو ٹی وی والے وائی فائی سے جوڑیں (یا ٹی وی کے لیے فون کا ہاٹ اسپاٹ آن کریں)۔',
        'hi':
            'वाई-फ़ाई नहीं मिला। फ़ोन को टीवी वाले वाई-फ़ाई से जोड़ें (या टीवी के लिए फ़ोन का हॉटस्पॉट चालू करें)।',
      }, l);
  static String errTimeout(String l) => _p(const {
        'en':
            'The TV did not answer. Check that it is on and on the same Wi-Fi.',
        'ur':
            'ٹی وی نے جواب نہیں دیا۔ دیکھیں کہ وہ آن ہے اور اسی وائی فائی پر ہے۔',
        'hi':
            'टीवी ने जवाब नहीं दिया। देखें कि वह चालू है और उसी वाई-फ़ाई पर है।',
      }, l);
  static String errLost(String l) => _p(const {
        'en': 'Connection to the TV was lost.',
        'ur': 'ٹی وی سے رابطہ ٹوٹ گیا۔',
        'hi': 'टीवी से कनेक्शन टूट गया।',
      }, l);
  static String errUnsupported(String l) => _p(const {
        'en':
            'The TV could not play this file. Its format is not supported by the Chromecast.',
        'ur':
            'ٹی وی یہ فائل نہیں چلا سکا۔ کروم کاسٹ اس فارمیٹ کو سپورٹ نہیں کرتا۔',
        'hi':
            'टीवी यह फ़ाइल नहीं चला सका। क्रोमकास्ट इस फ़ॉर्मेट को सपोर्ट नहीं करता।',
      }, l);
  static String errNotFile(String l) => _p(const {
        'en': 'This video cannot be sent to a TV (no file path or web link).',
        'ur':
            'یہ ویڈیو ٹی وی کو نہیں بھیجی جا سکتی (فائل کا راستہ یا ویب لنک نہیں ہے)۔',
        'hi':
            'यह वीडियो टीवी को नहीं भेजा जा सकता (फ़ाइल का रास्ता या वेब लिंक नहीं है)।',
      }, l);
  static String errGeneric(String l) => _p(const {
        'en': 'Casting failed. Try again.',
        'ur': 'کاسٹ نہیں ہو سکی۔ دوبارہ کوشش کریں۔',
        'hi': 'कास्ट नहीं हो सका। फिर कोशिश करें।',
      }, l);

  // Format warnings (before casting)
  static String warnBad(String l) => _p(const {
        'en': 'This file will probably NOT play on a Chromecast:',
        'ur': 'یہ فائل کروم کاسٹ پر غالباً نہیں چلے گی:',
        'hi': 'यह फ़ाइल क्रोमकास्ट पर शायद नहीं चलेगी:',
      }, l);
  static String warnRisky(String l) => _p(const {
        'en': 'This file may not play on every TV:',
        'ur': 'یہ فائل ہر ٹی وی پر نہیں چل سکتی:',
        'hi': 'यह फ़ाइल हर टीवी पर नहीं चल सकती:',
      }, l);
  static String note(String l, String key) => switch (key) {
        'container' => _p(const {
            'en': 'file type (container)',
            'ur': 'فائل کی قسم (کنٹینر)',
            'hi': 'फ़ाइल का प्रकार (कंटेनर)'
          }, l),
        'video' => _p(const {
            'en': 'video codec',
            'ur': 'ویڈیو کوڈیک',
            'hi': 'वीडियो कोडेक'
          }, l),
        'audio' => _p(const {
            'en': 'audio codec (AC3 / DTS)',
            'ur': 'آڈیو کوڈیک (AC3 / DTS)',
            'hi': 'ऑडियो कोडेक (AC3 / DTS)'
          }, l),
        'hdr' => _p(
            const {'en': 'HDR video', 'ur': 'HDR ویڈیو', 'hi': 'HDR वीडियो'},
            l),
        'size' => _p(const {
            'en': '4K size (needs a 4K Chromecast)',
            'ur': '4K سائز (4K کروم کاسٹ چاہیے)',
            'hi': '4K साइज़ (4K क्रोमकास्ट चाहिए)'
          }, l),
        _ => key,
      };
}
