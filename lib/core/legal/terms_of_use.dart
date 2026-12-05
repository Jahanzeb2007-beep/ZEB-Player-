import 'package:flutter/material.dart';

/// Terms of Use of ZEB Player (English, Urdu, Hindi; every other language shows English).
/// Keep it true to what the app really does, like the privacy policy.
class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  static const String lastUpdated = '2026-12-04';

  @override
  Widget build(BuildContext context) {
    final String code = Localizations.localeOf(context).languageCode;
    final _Terms p = _terms[code] ?? _terms['en']!;
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: <Widget>[
            Text('ZEB Player', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text('${p.updated}: $lastUpdated', style: text.bodySmall),
            const SizedBox(height: 16),
            for (final (String, String) s in p.sections) ...<Widget>[
              Text(s.$1, style: text.titleMedium),
              const SizedBox(height: 6),
              Text(s.$2, style: text.bodyMedium?.copyWith(height: 1.5)),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

class _Terms {
  const _Terms(this.title, this.updated, this.sections);
  final String title;
  final String updated;
  final List<(String, String)> sections;
}

const Map<String, _Terms> _terms = <String, _Terms>{
  'en': _Terms('Terms of use', 'Last updated', <(String, String)>[
    (
      'Using the app',
      'By installing or using ZEB Player you agree to these terms. If you do not agree, please do not use the app. ZEB Player is free for personal use.',
    ),
    (
      'Your files and content',
      'ZEB Player only plays files you choose. It does not provide, host or sell any movies, music or other content. You are responsible for having the right to play and cast the files and links you use. Your files stay on your phone.',
    ),
    (
      'Online links and YouTube',
      'When you open an online link or a YouTube page, that website’s own terms and privacy policy apply. YouTube videos play in YouTube’s own official embedded player.',
    ),
    (
      'Private Vault',
      'You alone control the Vault PIN and the Recovery Key. If you lose both, nobody, including the developer, can bring back hidden videos. Keep your Recovery Key safe.',
    ),
    (
      'Updates',
      'The app can look for a new version and, only after you tap “Update now” and allow the installation on your phone, download and install it. You can turn the automatic check off in Settings > Software update. Updates are checked against a safety code before Android is asked to install them.',
    ),
    (
      'Fair use',
      'Please do not copy, resell or re-publish the app under another name, and do not use it for anything illegal. Open-source parts inside the app stay under their own licenses, which are listed in Settings > About > Open-source libraries.',
    ),
    (
      'No warranty',
      'The app is provided “as is”. The developer works to keep it reliable, but cannot promise that every file will play on every phone or that the app will always be free of errors. To the extent the law allows, the developer is not responsible for losses caused by using the app.',
    ),
    (
      'Changes',
      'These terms may change when the app changes. The new text will be in the app before the new version is released.',
    ),
    ('Contact', 'Developer: Muhammad Jahanzeb. YouTube: @movexcinema.'),
  ]),
  'ur': _Terms('استعمال کی شرائط', 'آخری تازہ کاری', <(String, String)>[
    (
      'ایپ کا استعمال',
      'ZEB Player انسٹال یا استعمال کرنے کا مطلب ہے کہ آپ ان شرائط سے متفق ہیں۔ اگر متفق نہیں تو براہِ کرم ایپ استعمال نہ کریں۔ ZEB Player ذاتی استعمال کے لیے مفت ہے۔',
    ),
    (
      'آپ کی فائلیں اور مواد',
      'ZEB Player صرف وہی فائلیں چلاتا ہے جو آپ چنتے ہیں۔ یہ کوئی فلم، موسیقی یا دوسرا مواد فراہم، ہوسٹ یا فروخت نہیں کرتا۔ جو فائلیں اور لنک آپ چلاتے یا کاسٹ کرتے ہیں انہیں چلانے کا حق ہونا آپ کی ذمہ داری ہے۔ آپ کی فائلیں آپ کے فون ہی میں رہتی ہیں۔',
    ),
    (
      'آن لائن لنک اور YouTube',
      'جب آپ آن لائن لنک یا YouTube صفحہ کھولتے ہیں تو اس ویب سائٹ کی اپنی شرائط اور پرائیویسی پالیسی لاگو ہوتی ہے۔ YouTube کی ویڈیوز YouTube کے اپنے سرکاری ایمبیڈڈ پلیئر میں چلتی ہیں۔',
    ),
    (
      'پرائیویٹ والٹ',
      'والٹ کا PIN اور ریکوری کی صرف آپ کے اختیار میں ہیں۔ اگر دونوں کھو جائیں تو ڈویلپر سمیت کوئی بھی چھپی ہوئی ویڈیوز واپس نہیں لا سکتا۔ ریکوری کی محفوظ رکھیں۔',
    ),
    (
      'اپڈیٹ',
      'ایپ نیا ورژن تلاش کر سکتی ہے، اور صرف اس وقت جب آپ “ابھی اپڈیٹ کریں” دبائیں اور فون پر انسٹال کی اجازت دیں، اسے ڈاؤنلوڈ اور انسٹال کرتی ہے۔ خودکار چیک آپ سیٹنگز > سافٹ ویئر اپڈیٹ میں بند کر سکتے ہیں۔ انسٹال کے لیے اینڈرائیڈ کو دینے سے پہلے اپڈیٹ کو حفاظتی کوڈ سے جانچا جاتا ہے۔',
    ),
    (
      'منصفانہ استعمال',
      'براہِ کرم ایپ کی نقل، دوبارہ فروخت یا کسی دوسرے نام سے اشاعت نہ کریں اور اسے کسی غیر قانونی کام کے لیے استعمال نہ کریں۔ ایپ میں شامل اوپن سورس حصے اپنے اپنے لائسنس کے تحت ہیں جو سیٹنگز > ہمارے بارے میں > اوپن سورس لائبریریاں میں درج ہیں۔',
    ),
    (
      'کوئی ضمانت نہیں',
      'ایپ “جیسی ہے” کی بنیاد پر دی جاتی ہے۔ ڈویلپر اسے قابلِ اعتماد رکھنے کی کوشش کرتا ہے، لیکن یہ وعدہ نہیں کر سکتا کہ ہر فائل ہر فون پر چلے گی یا ایپ ہمیشہ خرابی سے پاک ہوگی۔ قانون جتنی اجازت دے، ڈویلپر ایپ کے استعمال سے ہونے والے نقصان کا ذمہ دار نہیں۔',
    ),
    (
      'تبدیلیاں',
      'ایپ بدلنے پر یہ شرائط بدل سکتی ہیں۔ نیا ورژن جاری ہونے سے پہلے نیا متن ایپ میں آ جائے گا۔',
    ),
    ('رابطہ', 'ڈویلپر: Muhammad Jahanzeb۔ YouTube: @movexcinema۔'),
  ]),
  'hi': _Terms('उपयोग की शर्तें', 'अंतिम अपडेट', <(String, String)>[
    (
      'ऐप का उपयोग',
      'ZEB Player इंस्टॉल या इस्तेमाल करने का मतलब है कि आप इन शर्तों से सहमत हैं। सहमत न हों तो कृपया ऐप इस्तेमाल न करें। ZEB Player निजी उपयोग के लिए मुफ़्त है।',
    ),
    (
      'आपकी फ़ाइलें और सामग्री',
      'ZEB Player सिर्फ़ वही फ़ाइलें चलाता है जो आप चुनते हैं। यह कोई फ़िल्म, संगीत या दूसरी सामग्री न देता है, न होस्ट करता है, न बेचता है। जो फ़ाइलें और लिंक आप चलाते या कास्ट करते हैं उन्हें चलाने का अधिकार होना आपकी ज़िम्मेदारी है। आपकी फ़ाइलें आपके फ़ोन में ही रहती हैं।',
    ),
    (
      'ऑनलाइन लिंक और YouTube',
      'जब आप ऑनलाइन लिंक या YouTube पेज खोलते हैं तो उस वेबसाइट की अपनी शर्तें और गोपनीयता नीति लागू होती है। YouTube वीडियो YouTube के अपने आधिकारिक एम्बेडेड प्लेयर में चलते हैं।',
    ),
    (
      'प्राइवेट वॉल्ट',
      'वॉल्ट का PIN और रिकवरी की सिर्फ़ आपके नियंत्रण में हैं। दोनों खो जाएँ तो डेवलपर समेत कोई भी छिपे वीडियो वापस नहीं ला सकता। रिकवरी की सुरक्षित रखें।',
    ),
    (
      'अपडेट',
      'ऐप नया वर्ज़न खोज सकता है, और सिर्फ़ तब जब आप “अभी अपडेट करें” दबाएँ और फ़ोन पर इंस्टॉल की अनुमति दें, उसे डाउनलोड और इंस्टॉल करता है। ऑटोमैटिक जाँच आप सेटिंग्स > सॉफ़्टवेयर अपडेट में बंद कर सकते हैं। एंड्रॉइड को देने से पहले अपडेट को सुरक्षा कोड से जाँचा जाता है।',
    ),
    (
      'उचित उपयोग',
      'कृपया ऐप की नक़ल, दोबारा बिक्री या किसी और नाम से प्रकाशन न करें और इसे किसी ग़ैर-क़ानूनी काम में इस्तेमाल न करें। ऐप में शामिल ओपन-सोर्स हिस्से अपने-अपने लाइसेंस के तहत हैं, जो सेटिंग्स > About > ओपन-सोर्स लाइब्रेरी में दिए हैं।',
    ),
    (
      'कोई वारंटी नहीं',
      'ऐप “जैसा है” के आधार पर दिया जाता है। डेवलपर इसे भरोसेमंद रखने की कोशिश करता है, पर यह वादा नहीं कर सकता कि हर फ़ाइल हर फ़ोन पर चलेगी या ऐप हमेशा त्रुटि-मुक्त रहेगा। क़ानून जितनी अनुमति दे, डेवलपर ऐप के इस्तेमाल से हुए नुक़सान का ज़िम्मेदार नहीं।',
    ),
    (
      'बदलाव',
      'ऐप बदलने पर ये शर्तें बदल सकती हैं। नया वर्ज़न जारी होने से पहले नया टेक्स्ट ऐप में आ जाएगा।',
    ),
    ('संपर्क', 'डेवलपर: Muhammad Jahanzeb। YouTube: @movexcinema।'),
  ]),
};
