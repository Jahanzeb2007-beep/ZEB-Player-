import 'package:flutter/widgets.dart';

/// Texts of the streaming screens in English, Urdu and Hindi (other languages fall back to
/// English). Kept in this module so no existing translation file has to change.
class StreamingStrings {
  StreamingStrings._(this._code);

  final String _code;

  static StreamingStrings of(BuildContext context) =>
      StreamingStrings._(Localizations.localeOf(context).languageCode);

  String t(String key) {
    final lang = _all[_code] ?? _all['en']!;
    return lang[key] ?? _all['en']![key] ?? key;
  }

  static const Map<String, Map<String, String>> _all = {
    'en': {
      'title': 'New stream',
      'hint': 'Paste a video link',
      'paste': 'Paste',
      'play': 'Play',
      'checking': 'Checking the link…',
      'channels': 'Channels',
      'recent': 'Recent',
      'clear': 'Clear',
      'errEmpty': 'Paste a link first.',
      'errNoLink': 'No video link was found in this text.',
      'errBlocked': 'This kind of link is not allowed in ZEB Player.',
      'errNotVideo': 'This link is a web page or a file, not a video.',
      'errTimeout': 'The server did not answer in time.',
      'errOffline': 'Cannot reach the server. Check your internet.',
      'errDenied':
          'The server refused access (a login or permission is needed).',
      'errGone': 'This link no longer exists.',
      'errServer': 'The server has a problem. Try again later.',
      'errTls': 'The secure connection to this server failed.',
      'errYoutube': 'Use the link of one single YouTube video.',
      'youtubeNote': 'YouTube plays in its own official player inside ZEB.',
      'channelList': 'Channel list',
      'search': 'Search',
      'all': 'All',
      'noChannels': 'No channels are available right now.',
      'noChannelsHelp':
          'Only channels with a working, official stream are shown. You can always paste your own link.',
      'checkingChannels': 'Checking which channels work…',
      'aboutTitle': 'About channels',
      'aboutBody':
          'ZEB Player shows only channels that publish an official free stream. Channels without permission are blocked and never appear here. ZEB does not host any video; it only plays the links you open.',
      'ok': 'OK',
    },
    'ur': {
      'title': 'نئی سٹریم',
      'hint': 'ویڈیو کا لنک پیسٹ کریں',
      'paste': 'پیسٹ',
      'play': 'چلائیں',
      'checking': 'لنک چیک ہو رہا ہے…',
      'channels': 'چینلز',
      'recent': 'حالیہ',
      'clear': 'صاف کریں',
      'errEmpty': 'پہلے لنک پیسٹ کریں۔',
      'errNoLink': 'اس متن میں ویڈیو کا لنک نہیں ملا۔',
      'errBlocked': 'اس قسم کا لنک ZEB Player میں اجازت یافتہ نہیں ہے۔',
      'errNotVideo': 'یہ لنک ویب پیج یا فائل کا ہے، ویڈیو کا نہیں۔',
      'errTimeout': 'سرور نے وقت پر جواب نہیں دیا۔',
      'errOffline': 'سرور تک رسائی نہیں ہو رہی۔ انٹرنیٹ چیک کریں۔',
      'errDenied': 'سرور نے رسائی سے انکار کر دیا (لاگ اِن یا اجازت درکار ہے)۔',
      'errGone': 'یہ لنک اب موجود نہیں ہے۔',
      'errServer': 'سرور میں مسئلہ ہے۔ بعد میں کوشش کریں۔',
      'errTls': 'اس سرور سے محفوظ کنکشن ناکام ہو گیا۔',
      'errYoutube': 'یوٹیوب کی کسی ایک ویڈیو کا لنک استعمال کریں۔',
      'youtubeNote': 'یوٹیوب ZEB کے اندر اپنے سرکاری پلیئر میں چلتا ہے۔',
      'channelList': 'چینلز کی فہرست',
      'search': 'تلاش',
      'all': 'سب',
      'noChannels': 'ابھی کوئی چینل دستیاب نہیں ہے۔',
      'noChannelsHelp':
          'صرف وہ چینل دکھائے جاتے ہیں جن کی سرکاری سٹریم چل رہی ہو۔ آپ اپنا لنک ہمیشہ پیسٹ کر سکتے ہیں۔',
      'checkingChannels': 'دیکھا جا رہا ہے کہ کون سے چینل چل رہے ہیں…',
      'aboutTitle': 'چینلز کے بارے میں',
      'aboutBody':
          'ZEB Player صرف وہ چینل دکھاتا ہے جو اپنی سرکاری مفت سٹریم خود فراہم کرتے ہیں۔ بغیر اجازت والے چینل بلاک ہیں اور یہاں کبھی نظر نہیں آتے۔ ZEB کوئی ویڈیو ہوسٹ نہیں کرتا، صرف وہ لنک چلاتا ہے جو آپ کھولیں۔',
      'ok': 'ٹھیک ہے',
    },
    'hi': {
      'title': 'नई स्ट्रीम',
      'hint': 'वीडियो का लिंक पेस्ट करें',
      'paste': 'पेस्ट',
      'play': 'चलाएँ',
      'checking': 'लिंक जाँचा जा रहा है…',
      'channels': 'चैनल',
      'recent': 'हाल के',
      'clear': 'साफ़ करें',
      'errEmpty': 'पहले लिंक पेस्ट करें।',
      'errNoLink': 'इस टेक्स्ट में वीडियो का लिंक नहीं मिला।',
      'errBlocked': 'इस तरह का लिंक ZEB Player में अनुमत नहीं है।',
      'errNotVideo': 'यह लिंक वेब पेज या फाइल का है, वीडियो का नहीं।',
      'errTimeout': 'सर्वर ने समय पर जवाब नहीं दिया।',
      'errOffline': 'सर्वर तक पहुँच नहीं हो रही। इंटरनेट जाँचें।',
      'errDenied': 'सर्वर ने पहुँच से मना कर दिया (लॉगिन या अनुमति चाहिए)।',
      'errGone': 'यह लिंक अब मौजूद नहीं है।',
      'errServer': 'सर्वर में समस्या है। बाद में कोशिश करें।',
      'errTls': 'इस सर्वर से सुरक्षित कनेक्शन विफल रहा।',
      'errYoutube': 'YouTube के किसी एक वीडियो का लिंक इस्तेमाल करें।',
      'youtubeNote': 'YouTube, ZEB के अंदर अपने आधिकारिक प्लेयर में चलता है।',
      'channelList': 'चैनलों की सूची',
      'search': 'खोजें',
      'all': 'सभी',
      'noChannels': 'अभी कोई चैनल उपलब्ध नहीं है।',
      'noChannelsHelp':
          'सिर्फ़ वही चैनल दिखते हैं जिनकी आधिकारिक स्ट्रीम चल रही हो। आप अपना लिंक हमेशा पेस्ट कर सकते हैं।',
      'checkingChannels': 'देखा जा रहा है कि कौन से चैनल चल रहे हैं…',
      'aboutTitle': 'चैनलों के बारे में',
      'aboutBody':
          'ZEB Player सिर्फ़ वही चैनल दिखाता है जो अपनी आधिकारिक मुफ़्त स्ट्रीम खुद देते हैं। बिना अनुमति वाले चैनल ब्लॉक हैं और यहाँ कभी नहीं दिखते। ZEB कोई वीडियो होस्ट नहीं करता, सिर्फ़ वही लिंक चलाता है जो आप खोलें।',
      'ok': 'ठीक है',
    },
  };
}
