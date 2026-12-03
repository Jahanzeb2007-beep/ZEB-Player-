/// Text of the first-run pages (Welcome, Permission, All files, SD card, Theme).
/// Languages: en, ur, hi. Any other chosen language shows English on these pages
/// (the language picker and the rest of the app still use the chosen language).
class OnboardingText {
  static const langs = ['en', 'ur', 'hi'];

  static String code(String c) => langs.contains(c) ? c : 'en';
  static String _p(Map<String, String> m, String l) => m[code(l)] ?? m['en']!;

  static String welcome(String l) => _p(const {
        'en': 'Welcome to ZEB Player!',
        'ur': 'ZEB Player میں خوش آمدید!',
        'hi': 'ZEB Player में आपका स्वागत है!',
      }, l);
  static String skip(String l) =>
      _p(const {'en': 'SKIP', 'ur': 'چھوڑیں', 'hi': 'छोड़ें'}, l);
  static String next(String l) =>
      _p(const {'en': 'NEXT', 'ur': 'آگے', 'hi': 'आगे'}, l);
  static String done(String l) =>
      _p(const {'en': 'DONE', 'ur': 'مکمل', 'hi': 'पूरा'}, l);
  static String notNow(String l) =>
      _p(const {'en': 'NOT NOW', 'ur': 'ابھی نہیں', 'hi': 'अभी नहीं'}, l);
  static String ok(String l) =>
      _p(const {'en': 'OK', 'ur': 'ٹھیک ہے', 'hi': 'ठीक है'}, l);
  static String no(String l) =>
      _p(const {'en': 'NO', 'ur': 'نہیں', 'hi': 'नहीं'}, l);
  static String yes(String l) =>
      _p(const {'en': 'YES', 'ur': 'ہاں', 'hi': 'हाँ'}, l);

  // ---- Permission level page
  static String permTitle(String l) =>
      _p(const {'en': 'Permission', 'ur': 'اجازت', 'hi': 'अनुमति'}, l);
  static String permSub(String l) => _p(const {
        'en': 'ZEB Player needs your permission to access media on your device',
        'ur':
            'ZEB Player کو آپ کے فون کی میڈیا فائلیں دیکھنے کے لیے آپ کی اجازت چاہیے',
        'hi':
            'ZEB Player को आपके फ़ोन की मीडिया फ़ाइलें देखने के लिए आपकी अनुमति चाहिए',
      }, l);
  static String permNone(String l) => _p(const {
        'en':
            "You won't be able to auto-discover your media. You will be able to play only streams or network media.",
        'ur':
            'آپ کی ویڈیوز خود بخود نہیں ملیں گی۔ صرف اسٹریم یا نیٹ ورک میڈیا چلا سکیں گے۔',
        'hi':
            'आपकी वीडियो अपने आप नहीं मिलेंगी। सिर्फ़ स्ट्रीम या नेटवर्क मीडिया चला पाएँगे।',
      }, l);
  static String permMedia(String l) => _p(const {
        'en':
            'You will be able to auto-discover standard media files (videos and audio).',
        'ur': 'آپ کی عام میڈیا فائلیں (ویڈیو اور آڈیو) خود بخود مل جائیں گی۔',
        'hi': 'आपकी आम मीडिया फ़ाइलें (वीडियो और ऑडियो) अपने आप मिल जाएँगी।',
      }, l);
  static String permAll(String l) => _p(const {
        'en':
            'You will be able to auto-discover all your files to play all types of media, even unusual ones.',
        'ur':
            'آپ کی تمام فائلیں خود بخود مل جائیں گی، ہر طرح کی میڈیا، عجیب فارمیٹ والی بھی چلیں گی۔',
        'hi':
            'आपकी सारी फ़ाइलें अपने आप मिल जाएँगी, हर तरह की मीडिया, अजीब फ़ॉर्मेट वाली भी चलेंगी।',
      }, l);

  // ---- All files access page
  static String allTitle(String l) => _p(const {
        'en': 'Allow access to manage all files',
        'ur': 'تمام فائلوں کے انتظام کی اجازت دیں',
        'hi': 'सभी फ़ाइलें मैनेज करने की अनुमति दें',
      }, l);
  static String allBody(String l) => _p(const {
        'en':
            'To find every video on your phone, including unusual folders, ZEB Player needs "All files access". Tap OK: the phone settings open by themselves. Turn the switch on, then come back.',
        'ur':
            'فون کی ہر ویڈیو، عجیب فولڈرز سمیت، ڈھونڈنے کے لیے ZEB Player کو "All files access" چاہیے۔ ٹھیک ہے دبائیں: فون کی سیٹنگز خود کھل جائیں گی۔ سوئچ آن کر کے واپس آ جائیں۔',
        'hi':
            'फ़ोन की हर वीडियो, अजीब फ़ोल्डर समेत, ढूँढने के लिए ZEB Player को "All files access" चाहिए। ठीक है दबाएँ: फ़ोन की सेटिंग्स अपने आप खुल जाएँगी। स्विच चालू करके वापस आ जाएँ।',
      }, l);
  static String allGranted(String l) => _p(const {
        'en': 'All files access is ON. Thank you!',
        'ur': 'All files access آن ہو گیا۔ شکریہ!',
        'hi': 'All files access चालू हो गया। शुक्रिया!',
      }, l);
  static String allNotYet(String l) => _p(const {
        'en':
            'The switch is still off. You can turn it on later in the phone settings.',
        'ur': 'سوئچ ابھی بند ہے۔ آپ بعد میں فون کی سیٹنگز میں آن کر سکتے ہیں۔',
        'hi':
            'स्विच अभी बंद है। आप बाद में फ़ोन की सेटिंग्स में चालू कर सकते हैं।',
      }, l);

  // ---- SD card page / dialog
  static String sdTitle(String l) => _p(const {
        'en': 'New external storage detected',
        'ur': 'نئی ایکسٹرنل اسٹوریج ملی',
        'hi': 'नई एक्सटर्नल स्टोरेज मिली',
      }, l);
  static String sdBody(String l, String label) => _p({
        'en': 'Do you want ZEB Player to add "$label" to your media library?',
        'ur':
            'کیا آپ چاہتے ہیں کہ ZEB Player "$label" کو آپ کی میڈیا لائبریری میں شامل کرے؟',
        'hi':
            'क्या आप चाहते हैं कि ZEB Player "$label" को आपकी मीडिया लाइब्रेरी में जोड़े?',
      }, l);

  // ---- Theme page
  static String themeTitle(String l) => _p(const {
        'en': 'Make yourself at home',
        'ur': 'اپنا گھر سمجھیں',
        'hi': 'अपना घर समझें'
      }, l);
  static String themeSub(String l) => _p(const {
        'en':
            'ZEB Player can switch to dark mode automatically with the system setting',
        'ur': 'ZEB Player سسٹم کی سیٹنگ کے مطابق خود ڈارک موڈ پر جا سکتا ہے',
        'hi':
            'ZEB Player सिस्टम सेटिंग के हिसाब से अपने आप डार्क मोड पर जा सकता है',
      }, l);
}
