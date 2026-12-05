import 'package:flutter/widgets.dart';

/// Extra texts (update system, About, Terms, Pakistan badge) in English, Urdu and Hindi.
/// Every other language shows English. Same approach as the privacy policy.
class ZebText {
  ZebText._(this._code);

  final String _code;

  static ZebText of(BuildContext context) =>
      ZebText._(Localizations.localeOf(context).languageCode);

  String t(String key) =>
      (_all[_code] ?? const <String, String>{})[key] ?? _all['en']![key] ?? key;

  static const Map<String, Map<String, String>>
  _all = <String, Map<String, String>>{
    'en': <String, String>{
      'softwareUpdate': 'Software update',
      'checkForUpdates': 'Check for updates',
      'checking': 'Checking…',
      'upToDate': 'You have the latest version',
      'updateAvailable': 'New version available',
      'updateNow': 'Update now',
      'whatsNew': 'What’s new',
      'downloading': 'Downloading…',
      'verifying': 'Verifying the file…',
      'installing': 'Opening the installer…',
      'allowInstall':
          'In the screen that opened, allow ZEB Player to install apps. Then come back and tap “Update now” again.',
      'noInternet':
          'Could not reach the update server. Check your internet and try again.',
      'badFile':
          'The downloaded file did not pass the safety check, so it was deleted. Please try again.',
      'failed': 'The update did not finish. Please try again.',
      'installHelpTitle': 'Install help',
      'installHelpBody':
          'If Android says “Blocked by Play Protect” or the install is cancelled: tap “More details”, then “Install anyway”. If it asks, allow “Install unknown apps” for ZEB Player. An update installs only when it is signed with the same developer key as the app already on your phone.',
      'tryAgain': 'Try again',
      'later': 'Later',
      'autoCheck': 'Check when the app opens',
      'autoCheckSub':
          'Looks for a new version a few seconds after the app opens. Nothing else is sent.',
      'installedVersion': 'Installed version',
      'newVersion': 'New version',
      'size': 'Size',
      'madeInPk': 'Made in Pakistan',
      'pkShort': 'Pakistan',
      'showPkBadge': 'Show Pakistan badge',
      'showPkBadgeSub': 'Shows the Pakistan flag badge at the top of the app.',
      'terms': 'Terms of use',
      'termsSub': 'The rules for using ZEB Player',
      'openSource': 'Open-source libraries',
      'openSourceSub': 'Licenses and credits of the components ZEB Player uses',
      'aboutApp': 'About ZEB Player',
      'tagline': 'Free. Private. Offline-first.',
      'whatItDoes': 'What ZEB Player does',
      'documents': 'Documents',
      'developer': 'Developer',
      'groupPlayback': 'Playback',
      'groupPersonal': 'Personalise',
      'groupPrivacy': 'Privacy and security',
      'groupApp': 'App and updates',
      'f1':
          'Plays almost every video and audio file. It uses several playback engines and picks the best one for each file by itself.',
      'f2':
          'Music player with queue, equalizer, synced lyrics, sleep timer and home-screen widgets.',
      'f3': 'Cast videos to a TV (Chromecast and other devices).',
      'f4': 'Plays online links and YouTube pages inside the app.',
      'f5':
          'Private Vault for hidden videos, protected by PIN, fingerprint and a Recovery Key.',
      'f6':
          'Video enhancement and smart features: Sleep-Smart Playback, Noise-Adaptive Audio, Replay-Loop Learning and Mood-Sync Edge Glow.',
      'f7':
          'Subtitles from files on your phone, gesture controls and background playback.',
      'f8':
          '96 languages, with right-to-left layout for Urdu, Arabic and more.',
      'f9': 'No ads, no account, and no analytics code of our own.',
    },
    'ur': <String, String>{
      'softwareUpdate': 'سافٹ ویئر اپڈیٹ',
      'checkForUpdates': 'اپڈیٹ چیک کریں',
      'checking': 'چیک ہو رہا ہے…',
      'upToDate': 'آپ کے پاس تازہ ترین ورژن ہے',
      'updateAvailable': 'نیا ورژن دستیاب ہے',
      'updateNow': 'ابھی اپڈیٹ کریں',
      'whatsNew': 'نیا کیا ہے',
      'downloading': 'ڈاؤنلوڈ ہو رہا ہے…',
      'verifying': 'فائل کی جانچ ہو رہی ہے…',
      'installing': 'انسٹالر کھل رہا ہے…',
      'allowInstall':
          'جو اسکرین کھلی ہے اس میں ZEB Player کو ایپس انسٹال کرنے کی اجازت دیں۔ پھر واپس آ کر دوبارہ “ابھی اپڈیٹ کریں” دبائیں۔',
      'noInternet':
          'اپڈیٹ سرور سے رابطہ نہیں ہو سکا۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔',
      'badFile':
          'ڈاؤنلوڈ کی ہوئی فائل حفاظتی جانچ میں پوری نہیں اتری، اس لیے مٹا دی گئی۔ براہِ کرم دوبارہ کوشش کریں۔',
      'failed': 'اپڈیٹ مکمل نہیں ہوئی۔ براہِ کرم دوبارہ کوشش کریں۔',
      'installHelpTitle': 'انسٹال میں مدد',
      'installHelpBody':
          'اگر اینڈرائیڈ “Play Protect نے بلاک کیا” دکھائے یا انسٹال کینسل ہو جائے تو “More details” دبائیں، پھر “Install anyway”۔ اگر اجازت مانگے تو ZEB Player کے لیے “نامعلوم ایپس انسٹال کریں” کی اجازت دیں۔ اپڈیٹ صرف اسی صورت انسٹال ہوتی ہے جب وہ فون پر موجود ایپ والی ہی ڈویلپر کی (سائننگ) سے سائن ہو۔',
      'tryAgain': 'دوبارہ کوشش کریں',
      'later': 'بعد میں',
      'autoCheck': 'ایپ کھلتے ہی چیک کریں',
      'autoCheckSub':
          'ایپ کھلنے کے چند سیکنڈ بعد نیا ورژن دیکھتی ہے۔ اس کے علاوہ کچھ نہیں بھیجا جاتا۔',
      'installedVersion': 'انسٹال شدہ ورژن',
      'newVersion': 'نیا ورژن',
      'size': 'سائز',
      'madeInPk': 'پاکستان میں بنی',
      'pkShort': 'پاکستان',
      'showPkBadge': 'پاکستان بیج دکھائیں',
      'showPkBadgeSub': 'ایپ کے اوپر پاکستان کے جھنڈے کا بیج دکھاتا ہے۔',
      'terms': 'استعمال کی شرائط',
      'termsSub': 'ZEB Player استعمال کرنے کے اصول',
      'openSource': 'اوپن سورس لائبریریاں',
      'openSourceSub': 'ZEB Player کے استعمال کردہ اجزا کے لائسنس اور کریڈٹس',
      'aboutApp': 'ZEB Player کے بارے میں',
      'tagline': 'مفت۔ نجی۔ آف لائن پہلے۔',
      'whatItDoes': 'ZEB Player کیا کرتا ہے',
      'documents': 'دستاویزات',
      'developer': 'ڈویلپر',
      'groupPlayback': 'پلے بیک',
      'groupPersonal': 'اپنی پسند',
      'groupPrivacy': 'رازداری اور حفاظت',
      'groupApp': 'ایپ اور اپڈیٹ',
      'f1':
          'تقریباً ہر ویڈیو اور آڈیو فائل چلاتا ہے۔ کئی پلے بیک انجن استعمال کرتا ہے اور ہر فائل کے لیے بہترین انجن خود چنتا ہے۔',
      'f2':
          'میوزک پلیئر: قطار، ایکولائزر، ہم وقت بول، سلیپ ٹائمر اور ہوم اسکرین ویجٹ۔',
      'f3': 'ویڈیو ٹی وی پر کاسٹ کریں (Chromecast اور دوسرے آلات)۔',
      'f4': 'آن لائن لنک اور YouTube صفحات ایپ کے اندر چلاتا ہے۔',
      'f5':
          'چھپی ہوئی ویڈیوز کے لیے پرائیویٹ والٹ، جو PIN، فنگر پرنٹ اور ریکوری کی سے محفوظ ہے۔',
      'f6':
          'ویڈیو بہتر بنانے اور سمارٹ فیچرز: Sleep-Smart Playback، Noise-Adaptive Audio، Replay-Loop Learning اور Mood-Sync Edge Glow۔',
      'f7': 'فون کی فائلوں سے سب ٹائٹل، اشاروں سے کنٹرول اور بیک گراؤنڈ پلے۔',
      'f8': '96 زبانیں، اردو، عربی وغیرہ کے لیے دائیں سے بائیں لے آؤٹ کے ساتھ۔',
      'f9': 'کوئی اشتہار یا اکاؤنٹ نہیں، اور ہمارا اپنا کوئی اینالیٹکس کوڈ نہیں۔',
    },
    'hi': <String, String>{
      'softwareUpdate': 'सॉफ़्टवेयर अपडेट',
      'checkForUpdates': 'अपडेट जाँचें',
      'checking': 'जाँच हो रही है…',
      'upToDate': 'आपके पास नवीनतम वर्ज़न है',
      'updateAvailable': 'नया वर्ज़न उपलब्ध है',
      'updateNow': 'अभी अपडेट करें',
      'whatsNew': 'नया क्या है',
      'downloading': 'डाउनलोड हो रहा है…',
      'verifying': 'फ़ाइल की जाँच हो रही है…',
      'installing': 'इंस्टॉलर खुल रहा है…',
      'allowInstall':
          'जो स्क्रीन खुली है उसमें ZEB Player को ऐप इंस्टॉल करने की अनुमति दें। फिर वापस आकर दोबारा “अभी अपडेट करें” दबाएँ।',
      'noInternet':
          'अपडेट सर्वर से संपर्क नहीं हो सका। इंटरनेट जाँचकर दोबारा कोशिश करें।',
      'badFile':
          'डाउनलोड की गई फ़ाइल सुरक्षा जाँच में पूरी नहीं उतरी, इसलिए हटा दी गई। कृपया दोबारा कोशिश करें।',
      'failed': 'अपडेट पूरा नहीं हुआ। कृपया दोबारा कोशिश करें।',
      'installHelpTitle': 'इंस्टॉल में मदद',
      'installHelpBody':
          'अगर एंड्रॉइड “Play Protect ने ब्लॉक किया” दिखाए या इंस्टॉल कैंसिल हो जाए तो “More details” दबाएँ, फिर “Install anyway”। अगर इजाज़त माँगे तो ZEB Player के लिए “अनजान ऐप्स इंस्टॉल करें” की इजाज़त दें। अपडेट तभी इंस्टॉल होता है जब वह फ़ोन में मौजूद ऐप वाली ही डेवलपर की (साइनिंग) से साइन हो।',
      'tryAgain': 'दोबारा कोशिश करें',
      'later': 'बाद में',
      'autoCheck': 'ऐप खुलते ही जाँचें',
      'autoCheckSub':
          'ऐप खुलने के कुछ सेकंड बाद नया वर्ज़न देखता है। इसके अलावा कुछ नहीं भेजा जाता।',
      'installedVersion': 'इंस्टॉल किया हुआ वर्ज़न',
      'newVersion': 'नया वर्ज़न',
      'size': 'साइज़',
      'madeInPk': 'पाकिस्तान में बना',
      'pkShort': 'पाकिस्तान',
      'showPkBadge': 'पाकिस्तान बैज दिखाएँ',
      'showPkBadgeSub': 'ऐप के ऊपर पाकिस्तान के झंडे का बैज दिखाता है।',
      'terms': 'उपयोग की शर्तें',
      'termsSub': 'ZEB Player इस्तेमाल करने के नियम',
      'openSource': 'ओपन-सोर्स लाइब्रेरी',
      'openSourceSub': 'ZEB Player के इस्तेमाल किए घटकों के लाइसेंस और क्रेडिट',
      'aboutApp': 'ZEB Player के बारे में',
      'tagline': 'मुफ़्त। निजी। ऑफ़लाइन पहले।',
      'whatItDoes': 'ZEB Player क्या करता है',
      'documents': 'दस्तावेज़',
      'developer': 'डेवलपर',
      'groupPlayback': 'प्लेबैक',
      'groupPersonal': 'अपनी पसंद',
      'groupPrivacy': 'गोपनीयता और सुरक्षा',
      'groupApp': 'ऐप और अपडेट',
      'f1':
          'लगभग हर वीडियो और ऑडियो फ़ाइल चलाता है। कई प्लेबैक इंजन इस्तेमाल करता है और हर फ़ाइल के लिए सबसे अच्छा इंजन ख़ुद चुनता है।',
      'f2':
          'म्यूज़िक प्लेयर: क़तार, इक्वलाइज़र, सिंक्ड बोल, स्लीप टाइमर और होम-स्क्रीन विजेट।',
      'f3': 'वीडियो टीवी पर कास्ट करें (Chromecast और दूसरे डिवाइस)।',
      'f4': 'ऑनलाइन लिंक और YouTube पेज ऐप के अंदर चलाता है।',
      'f5':
          'छिपे वीडियो के लिए प्राइवेट वॉल्ट, जो PIN, फ़िंगरप्रिंट और रिकवरी की से सुरक्षित है।',
      'f6':
          'वीडियो बेहतर बनाने और स्मार्ट फ़ीचर: Sleep-Smart Playback, Noise-Adaptive Audio, Replay-Loop Learning और Mood-Sync Edge Glow।',
      'f7': 'फ़ोन की फ़ाइलों से सबटाइटल, इशारों से कंट्रोल और बैकग्राउंड प्ले।',
      'f8': '96 भाषाएँ, उर्दू, अरबी आदि के लिए दाएँ-से-बाएँ लेआउट के साथ।',
      'f9': 'कोई विज्ञापन या अकाउंट नहीं, और हमारा अपना कोई एनालिटिक्स कोड नहीं।',
    },
  };
}
