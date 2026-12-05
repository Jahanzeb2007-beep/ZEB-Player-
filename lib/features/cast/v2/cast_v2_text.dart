const Map<String, Map<String, String>> castV2Text = {
  'en': {
    'cast': 'Cast',
    'connecting': 'Connecting…',
    'unsupported': 'Not supported by this TV',
    'good': 'Good',
    'risky': 'Limited compatibility',
    'bad': 'Likely incompatible',
    'browser_link': 'TV browser link',
    'no_tv': 'No compatible TV found',
  },
  'ur': {
    'cast': 'کاسٹ',
    'connecting': 'کنیکٹ ہو رہا ہے…',
    'unsupported': 'یہ سہولت اس ٹی وی پر دستیاب نہیں',
    'good': 'اچھا',
    'risky': 'محدود مطابقت',
    'bad': 'ممکنہ طور پر غیر مطابقت پذیر',
    'browser_link': 'ٹی وی براؤزر لنک',
    'no_tv': 'کوئی موزوں ٹی وی نہیں ملا',
  },
  'hi': {
    'cast': 'कास्ट',
    'connecting': 'कनेक्ट हो रहा है…',
    'unsupported': 'यह टीवी इसे सपोर्ट नहीं करता',
    'good': 'अच्छा',
    'risky': 'सीमित संगतता',
    'bad': 'संभवतः असंगत',
    'browser_link': 'टीवी ब्राउज़र लिंक',
    'no_tv': 'कोई संगत टीवी नहीं मिला',
  },
};
String castV2String(String key, {String language = 'en'}) =>
    castV2Text[language]?[key] ?? castV2Text['en']![key] ?? key;
