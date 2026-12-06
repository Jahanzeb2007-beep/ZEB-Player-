import 'package:flutter/material.dart';

import 'legal_document_view.dart';

/// Privacy Policy of ZEB Player. Written in English, Urdu and Hindi; every other
/// language shows the English text.
///
/// Keep this text true to what the app really does. If a feature that sends data off the
/// phone is ever added, this file must be updated in the same release.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const String lastUpdated = '2026-12-05';

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final p = _policies[code] ?? _policies['en']!;
    return LegalDocumentView(
      title: p.title,
      updatedLabel: p.updated,
      updatedDate: lastUpdated,
      sections: p.sections,
    );
  }
}

class _Policy {
  const _Policy(this.title, this.updated, this.sections);
  final String title;
  final String updated;
  final List<(String, String)> sections;
}

const Map<String, _Policy> _policies = <String, _Policy>{
  'en': _Policy('Privacy Policy', 'Last updated', [
    (
      'About ZEB Player',
      'ZEB Player is a free, offline-first media player for Android. It plays the videos stored on your phone, lets you hide private videos in a PIN-protected Vault, and can play online links and cast to a TV when you choose to. It uses several playback engines so that more video files can be played.',
    ),
    (
      'In short',
      'ZEB Player is a free media player. It has no ads, no account, no sign-in, and no analytics or tracking code of its own. One Google component, ML Kit (see “Camera eye check”), sends technical data to Google. Your videos, settings and private files stay on your phone. Nothing is uploaded to the developer. Links you watch in Streaming are saved on your phone only, with their name and a small picture (taken from the video or the link’s own website); you can delete them any time.',
    ),
    (
      'What the app stores on your phone',
      'Your playback positions, settings (language, theme, player options) and the choices the app learns about how to play each video are stored only on your phone. Videos you hide in the Private Vault are encrypted (AES-256-GCM) inside the app’s private storage; the Vault database is encrypted with SQLCipher and its key is kept in the Android Keystore. Your PIN is never stored as plain text. Owner information, if you add it, is stored encrypted on the phone.',
    ),
    (
      'Permissions',
      'Video access (or storage access on older Android) lets the app list the videos on your phone and play them. On the first-run pages the app also asks, optionally, for “Allow access to manage all files” (Android 11 and newer) so it can find videos in unusual folders. You can say no, or turn it off later in Android settings; it is never used to upload anything. If you insert an SD card, the app asks whether to add it to your library. Notifications are used only to show the “playing” controls when background playback is on. Biometrics are optional and only unlock the Vault on your device; the app never receives your fingerprint or face data. Internet is used when you open an online video link or a YouTube page yourself, and for the update check described below. The microphone is asked for only if you switch on the optional microphone signal of Sleep-Smart Playback, or Noise-Adaptive Audio (Settings > Advanced). It is used only inside the app while a video is playing, measures loudness only, and nothing is recorded, saved or sent anywhere. Mood-Sync Edge Glow needs no permission: it only reads the colours of the video picture inside the app, on your phone.',
    ),
    (
      'Camera eye check (Google ML Kit)',
      'The camera is asked for only if you switch on the optional eye check of Sleep-Smart Playback. Pictures are processed on your phone by Google ML Kit and are not saved or uploaded. ML Kit itself sends Google technical data for diagnostics and usage analytics, such as device model, Android version, app package name and version, a per-installation identifier, performance figures and error codes. Details: https://developers.google.com/ml-kit/android-data-disclosure',
    ),
    (
      'Update check',
      'A few seconds after the app opens (you can turn this off in Settings > Software update) and when you tap “Check for updates”, the app downloads one small public file that states the newest version number. Nothing about you or your phone is sent except what any internet request contains (such as your IP address). If a newer version exists and you tap “Update now”, the app downloads the new APK from the developer’s public GitHub release, checks its safety code, and asks Android to install it; Android asks for your permission.',
    ),
    (
      'Online links and YouTube',
      'When you play a network link or open YouTube inside the app, your phone connects directly to that website or server, and their own privacy policy applies. ZEB Player does not collect or forward that information.',
    ),
    (
      'Sharing',
      'The developer does not sell or collect your personal data. The app contains no advertising code. The only third-party component that reports technical data is Google ML Kit, described under “Camera eye check”.',
    ),
    (
      'Private Vault and Recovery Key',
      'Only you can open the Vault. If you forget your PIN and also lose your Recovery Key and backups, nobody, including the developer, can recover the hidden videos. Please keep your Recovery Key safe and restore hidden videos before you uninstall the app or clear its data.',
    ),
    (
      'Open-source parts',
      'ZEB Player uses free and open-source components (for example Media3/ExoPlayer, libVLC, FFmpeg through media_kit, SQLCipher). Their licenses are listed inside the app.',
    ),
    (
      'Children',
      'The app does not knowingly collect any information from anyone, including children.',
    ),
    (
      'Your control',
      'You can delete everything the app stores by clearing the app’s data in Android settings or by uninstalling it.',
    ),
    (
      'Changes',
      'If the app’s behaviour changes, this policy will be updated in the app before the new version is released.',
    ),
  ]),
  'ur': _Policy('رازداری کی پالیسی', 'آخری تازہ کاری', [
    (
      'خلاصہ',
      'ZEB Player ایک مفت میڈیا پلیئر ہے۔ اس میں کوئی اشتہار، اکاؤنٹ یا سائن اِن نہیں، اور اس کا اپنا کوئی اینالیٹکس یا ٹریکنگ کوڈ نہیں۔ گوگل کا ایک جزو ML Kit (دیکھیں “کیمرے سے آنکھوں کی جانچ”) گوگل کو تکنیکی ڈیٹا بھیجتا ہے۔ آپ کی ویڈیوز، سیٹنگز اور نجی فائلیں آپ کے فون ہی میں رہتی ہیں۔ ڈویلپر کو کچھ اپلوڈ نہیں ہوتا۔ اسٹریمنگ میں جو لنک آپ دیکھتے ہیں وہ نام اور چھوٹی تصویر (ویڈیو یا لنک کی اپنی ویب سائٹ سے) کے ساتھ صرف آپ کے فون میں محفوظ ہوتے ہیں؛ آپ انہیں کبھی بھی ہٹا سکتے ہیں۔',
    ),
    (
      'ایپ آپ کے فون پر کیا محفوظ کرتی ہے',
      'ویڈیو چلانے کی جگہ، سیٹنگز (زبان، تھیم، پلیئر کے آپشن) اور ہر ویڈیو کو بہترین طریقے سے چلانے کے بارے میں ایپ کے سیکھے ہوئے انتخاب صرف آپ کے فون پر محفوظ ہوتے ہیں۔ جو ویڈیوز آپ پرائیویٹ والٹ میں چھپاتے ہیں وہ ایپ کی نجی اسٹوریج میں AES-256-GCM سے انکرپٹ ہوتی ہیں۔ والٹ کا ڈیٹا بیس SQLCipher سے انکرپٹ ہے اور اس کی کلید Android Keystore میں رہتی ہے۔ آپ کا PIN سادہ متن کی صورت میں کبھی محفوظ نہیں ہوتا۔ اونر کی معلومات، اگر آپ ڈالیں، فون پر انکرپٹ ہو کر محفوظ ہوتی ہیں۔',
    ),
    (
      'اجازتیں',
      'ویڈیو تک رسائی (پرانے اینڈرائیڈ پر اسٹوریج کی رسائی) سے ایپ آپ کے فون کی ویڈیوز کی فہرست بناتی اور انہیں چلاتی ہے۔ نوٹیفکیشن صرف تب استعمال ہوتے ہیں جب بیک گراؤنڈ پلے آن ہو۔ بایومیٹرکس اختیاری ہیں اور صرف آپ کے فون پر والٹ کھولتے ہیں؛ ایپ کو آپ کی انگلی یا چہرے کا ڈیٹا کبھی نہیں ملتا۔ انٹرنیٹ تب استعمال ہوتا ہے جب آپ خود کوئی آن لائن ویڈیو لنک یا YouTube صفحہ کھولیں، اور نیچے بیان کی گئی اپڈیٹ کی جانچ کے لیے۔',
    ),
    (
      'کیمرے سے آنکھوں کی جانچ (Google ML Kit)',
      'کیمرے کی اجازت صرف تب مانگی جاتی ہے جب آپ Sleep-Smart Playback کی اختیاری آنکھوں کی جانچ آن کریں۔ تصویریں آپ کے فون پر ہی Google ML Kit سے پرکھی جاتی ہیں اور نہ محفوظ ہوتی ہیں نہ اپلوڈ۔ ML Kit خود تشخیص اور استعمال کے تجزیے کے لیے گوگل کو تکنیکی ڈیٹا بھیجتا ہے، جیسے فون کا ماڈل، اینڈرائیڈ ورژن، ایپ کا پیکیج نام اور ورژن، ہر انسٹالیشن کی شناخت، کارکردگی کے اعداد اور ایرر کوڈ۔ تفصیل: https://developers.google.com/ml-kit/android-data-disclosure',
    ),
    (
      'اپڈیٹ کی جانچ',
      'ایپ کھلنے کے چند سیکنڈ بعد (جسے آپ سیٹنگز > سافٹ ویئر اپڈیٹ میں بند کر سکتے ہیں) اور جب آپ “اپڈیٹ چیک کریں” دبائیں، ایپ ایک چھوٹی سی عوامی فائل ڈاؤنلوڈ کرتی ہے جس میں تازہ ترین ورژن نمبر لکھا ہوتا ہے۔ آپ یا آپ کے فون کے بارے میں اس کے سوا کچھ نہیں بھیجا جاتا جو کوئی بھی انٹرنیٹ درخواست ساتھ لے جاتی ہے (جیسے IP ایڈریس)۔ اگر نیا ورژن موجود ہو اور آپ “ابھی اپڈیٹ کریں” دبائیں تو ایپ ڈویلپر کی عوامی GitHub ریلیز سے نیا APK ڈاؤنلوڈ کرتی ہے، اس کا حفاظتی کوڈ جانچتی ہے اور اینڈرائیڈ سے انسٹال کرنے کو کہتی ہے؛ اینڈرائیڈ آپ سے اجازت مانگتا ہے۔',
    ),
    (
      'آن لائن لنک اور YouTube',
      'جب آپ نیٹ ورک لنک چلاتے یا ایپ کے اندر YouTube کھولتے ہیں تو آپ کا فون براہِ راست اسی ویب سائٹ یا سرور سے جڑتا ہے اور ان کی اپنی پرائیویسی پالیسی لاگو ہوتی ہے۔ ZEB Player وہ معلومات نہ جمع کرتا ہے نہ آگے بھیجتا ہے۔',
    ),
    (
      'شیئرنگ',
      'ڈویلپر آپ کا ذاتی ڈیٹا نہ بیچتا ہے اور نہ جمع کرتا ہے۔ ایپ میں اشتہارات کا کوئی کوڈ نہیں۔ تکنیکی ڈیٹا بھیجنے والا واحد بیرونی جزو Google ML Kit ہے، جس کی تفصیل “کیمرے سے آنکھوں کی جانچ” میں ہے۔',
    ),
    (
      'پرائیویٹ والٹ اور ریکوری کی',
      'والٹ صرف آپ ہی کھول سکتے ہیں۔ اگر آپ PIN بھول جائیں اور ریکوری کی اور بیک اپ بھی کھو دیں تو ڈویلپر سمیت کوئی بھی چھپی ہوئی ویڈیوز واپس نہیں لا سکتا۔ براہِ کرم ریکوری کی محفوظ رکھیں، اور ایپ ان انسٹال کرنے یا اس کا ڈیٹا صاف کرنے سے پہلے چھپی ویڈیوز واپس بحال کر لیں۔',
    ),
    (
      'اوپن سورس حصے',
      'ZEB Player مفت اور اوپن سورس اجزا استعمال کرتا ہے (مثلاً Media3/ExoPlayer، libVLC، media_kit کے ذریعے FFmpeg، SQLCipher)۔ ان کے لائسنس ایپ کے اندر درج ہیں۔',
    ),
    (
      'بچے',
      'ایپ جان بوجھ کر کسی سے، بشمول بچوں کے، کوئی معلومات جمع نہیں کرتی۔',
    ),
    (
      'آپ کا اختیار',
      'ایپ جو کچھ محفوظ کرتی ہے وہ سب اینڈرائیڈ سیٹنگز میں ایپ کا ڈیٹا صاف کر کے یا ایپ ان انسٹال کر کے مٹایا جا سکتا ہے۔',
    ),
    (
      'تبدیلیاں',
      'اگر ایپ کا طرزِ عمل بدلا تو نیا ورژن جاری ہونے سے پہلے یہ پالیسی ایپ میں اپ ڈیٹ کر دی جائے گی۔',
    ),
  ]),
  'hi': _Policy('गोपनीयता नीति', 'अंतिम अपडेट', [
    (
      'संक्षेप में',
      'ZEB Player एक मुफ़्त मीडिया प्लेयर है। इसमें कोई विज्ञापन, अकाउंट या साइन-इन नहीं, और इसका अपना कोई एनालिटिक्स या ट्रैकिंग कोड नहीं है। गूगल का एक घटक ML Kit (देखें “कैमरे से आँखों की जाँच”) गूगल को तकनीकी डेटा भेजता है। आपके वीडियो, सेटिंग्स और निजी फ़ाइलें आपके फ़ोन में ही रहती हैं। डेवलपर को कुछ अपलोड नहीं होता। Streaming में जो लिंक आप देखते हैं वे नाम और छोटी तस्वीर (वीडियो या लिंक की अपनी वेबसाइट से) के साथ सिर्फ़ आपके फ़ोन में सेव होते हैं; आप उन्हें कभी भी हटा सकते हैं।',
    ),
    (
      'ऐप आपके फ़ोन पर क्या सेव करता है',
      'वीडियो चलाने की जगह, सेटिंग्स (भाषा, थीम, प्लेयर विकल्प) और हर वीडियो को सबसे अच्छे ढंग से चलाने के बारे में ऐप के सीखे हुए चुनाव सिर्फ़ आपके फ़ोन पर सेव होते हैं। जो वीडियो आप प्राइवेट वॉल्ट में छिपाते हैं वे ऐप की निजी स्टोरेज में AES-256-GCM से एन्क्रिप्ट रहते हैं। वॉल्ट का डेटाबेस SQLCipher से एन्क्रिप्टेड है और उसकी कुंजी Android Keystore में रहती है। आपका PIN साधारण टेक्स्ट में कभी सेव नहीं होता। ओनर की जानकारी, अगर आप डालें, फ़ोन पर एन्क्रिप्ट होकर सेव होती है।',
    ),
    (
      'अनुमतियाँ',
      'वीडियो एक्सेस (पुराने एंड्रॉइड पर स्टोरेज एक्सेस) से ऐप आपके फ़ोन के वीडियो की सूची बनाता और उन्हें चलाता है। नोटिफ़िकेशन सिर्फ़ तब इस्तेमाल होते हैं जब बैकग्राउंड प्ले चालू हो। बायोमेट्रिक वैकल्पिक है और सिर्फ़ आपके फ़ोन पर वॉल्ट खोलता है; ऐप को आपकी उँगली या चेहरे का डेटा कभी नहीं मिलता। इंटरनेट तब इस्तेमाल होता है जब आप ख़ुद कोई ऑनलाइन वीडियो लिंक या YouTube पेज खोलें, और नीचे बताई गई अपडेट की जाँच के लिए।',
    ),
    (
      'कैमरे से आँखों की जाँच (Google ML Kit)',
      'कैमरे की अनुमति सिर्फ़ तब माँगी जाती है जब आप Sleep-Smart Playback की वैकल्पिक आँखों की जाँच चालू करें। तस्वीरें आपके फ़ोन पर ही Google ML Kit से परखी जाती हैं और न सेव होती हैं, न अपलोड। ML Kit ख़ुद जाँच-पड़ताल और उपयोग विश्लेषण के लिए गूगल को तकनीकी डेटा भेजता है, जैसे फ़ोन का मॉडल, एंड्रॉइड वर्ज़न, ऐप का पैकेज नाम और वर्ज़न, हर इंस्टॉलेशन की पहचान, प्रदर्शन के आँकड़े और एरर कोड। विवरण: https://developers.google.com/ml-kit/android-data-disclosure',
    ),
    (
      'अपडेट की जाँच',
      'ऐप खुलने के कुछ सेकंड बाद (जिसे आप सेटिंग्स > सॉफ़्टवेयर अपडेट में बंद कर सकते हैं) और जब आप “अपडेट जाँचें” दबाएँ, ऐप एक छोटी-सी सार्वजनिक फ़ाइल डाउनलोड करता है जिसमें सबसे नया वर्ज़न नंबर लिखा होता है। आपके या आपके फ़ोन के बारे में इसके सिवा कुछ नहीं भेजा जाता जो कोई भी इंटरनेट अनुरोध साथ ले जाता है (जैसे IP पता)। अगर नया वर्ज़न मौजूद हो और आप “अभी अपडेट करें” दबाएँ तो ऐप डेवलपर की सार्वजनिक GitHub रिलीज़ से नया APK डाउनलोड करता है, उसका सुरक्षा कोड जाँचता है और एंड्रॉइड से इंस्टॉल करने को कहता है; एंड्रॉइड आपसे अनुमति माँगता है।',
    ),
    (
      'ऑनलाइन लिंक और YouTube',
      'जब आप नेटवर्क लिंक चलाते या ऐप के अंदर YouTube खोलते हैं तो आपका फ़ोन सीधे उसी वेबसाइट या सर्वर से जुड़ता है और उनकी अपनी गोपनीयता नीति लागू होती है। ZEB Player वह जानकारी न इकट्ठा करता है, न आगे भेजता है।',
    ),
    (
      'साझा करना',
      'डेवलपर आपका निजी डेटा न बेचता है और न इकट्ठा करता है। ऐप में विज्ञापन का कोई कोड नहीं है। तकनीकी डेटा भेजने वाला अकेला बाहरी घटक Google ML Kit है, जिसका विवरण “कैमरे से आँखों की जाँच” में है।',
    ),
    (
      'प्राइवेट वॉल्ट और रिकवरी की',
      'वॉल्ट सिर्फ़ आप ही खोल सकते हैं। अगर आप PIN भूल जाएँ और रिकवरी की व बैकअप भी खो दें तो डेवलपर समेत कोई भी छिपे हुए वीडियो वापस नहीं ला सकता। कृपया रिकवरी की सुरक्षित रखें, और ऐप अनइंस्टॉल करने या उसका डेटा साफ़ करने से पहले छिपे वीडियो बहाल कर लें।',
    ),
    (
      'ओपन-सोर्स हिस्से',
      'ZEB Player मुफ़्त और ओपन-सोर्स घटक इस्तेमाल करता है (जैसे Media3/ExoPlayer, libVLC, media_kit के ज़रिए FFmpeg, SQLCipher)। उनके लाइसेंस ऐप के अंदर दिए गए हैं।',
    ),
    (
      'बच्चे',
      'ऐप जानबूझकर किसी से, बच्चों समेत, कोई जानकारी इकट्ठा नहीं करता।',
    ),
    (
      'आपका नियंत्रण',
      'ऐप जो कुछ सेव करता है वह सब एंड्रॉइड सेटिंग्स में ऐप का डेटा साफ़ करके या ऐप अनइंस्टॉल करके मिटाया जा सकता है।',
    ),
    (
      'बदलाव',
      'अगर ऐप का व्यवहार बदला तो नया वर्ज़न जारी होने से पहले यह नीति ऐप में अपडेट कर दी जाएगी।',
    ),
  ]),
};
