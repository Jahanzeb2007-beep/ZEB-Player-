import 'package:flutter/widgets.dart';

/// English / Urdu / Hindi texts of ZEB Share.
class ShareText {
  ShareText._();

  static const Map<String, List<String>> _m = <String, List<String>>{
    'title': <String>['ZEB Share', 'زیب شیئر', 'ज़ेब शेयर'],
    'send': <String>['Send', 'بھیجیں', 'भेजें'],
    'receive': <String>['Receive', 'وصول کریں', 'पाएँ'],
    'pickVideos': <String>['Videos', 'ویڈیوز', 'वीडियो'],
    'pickMusic': <String>['Music', 'موسیقی', 'संगीत'],
    'pickPhotos': <String>['Photos', 'تصاویر', 'फ़ोटो'],
    'noFiles': <String>[
      'Choose what to send',
      'بھیجنے کے لیے فائلیں چنیں',
      'भेजने के लिए फ़ाइलें चुनें'
    ],
    'files': <String>['files', 'فائلیں', 'फ़ाइलें'],
    'nearby': <String>['Phones nearby', 'قریبی فون', 'पास के फ़ोन'],
    'searching': <String>[
      'Looking for phones... ask the other person to open Receive.',
      'فون تلاش ہو رہے ہیں... دوسرے شخص سے "وصول کریں" کھولنے کو کہیں۔',
      'फ़ोन ढूँढ रहे हैं... दूसरे व्यक्ति से "पाएँ" खोलने को कहें।'
    ],
    'direct': <String>[
      'Fast direct link (Wi-Fi Direct)',
      'تیز براہِ راست لنک (Wi-Fi Direct)',
      'तेज़ सीधा लिंक (Wi-Fi Direct)'
    ],
    'directSub': <String>[
      'No router or internet needed. Best speed.',
      'راؤٹر یا انٹرنیٹ کی ضرورت نہیں۔ بہترین رفتار۔',
      'राउटर या इंटरनेट नहीं चाहिए। सबसे तेज़।'
    ],
    'enterPin': <String>[
      'Enter the PIN shown on the other phone',
      'دوسرے فون پر دکھایا گیا PIN لکھیں',
      'दूसरे फ़ोन पर दिखा PIN डालें'
    ],
    'connect': <String>[
      'Connect and send',
      'جوڑیں اور بھیجیں',
      'जोड़ें और भेजें'
    ],
    'cancel': <String>['Cancel', 'منسوخ', 'रद्द करें'],
    'pause': <String>['Pause', 'روکیں', 'रोकें'],
    'resume': <String>['Resume', 'جاری رکھیں', 'जारी रखें'],
    'startReceive': <String>[
      'Start receiving',
      'وصول کرنا شروع کریں',
      'पाना शुरू करें'
    ],
    'stopReceive': <String>['Stop', 'بند کریں', 'बंद करें'],
    'yourPin': <String>['Your PIN', 'آپ کا PIN', 'आपका PIN'],
    'pinHint': <String>[
      'Tell this PIN to the sender. It changes every time.',
      'یہ PIN بھیجنے والے کو بتائیں۔ ہر بار نیا بنتا ہے۔',
      'यह PIN भेजने वाले को बताएँ। हर बार नया बनता है।'
    ],
    'waiting': <String>[
      'Waiting for a sender...',
      'بھیجنے والے کا انتظار...',
      'भेजने वाले का इंतज़ार...'
    ],
    'wantsToSend': <String>[
      'wants to send',
      'بھیجنا چاہتا ہے',
      'भेजना चाहता है'
    ],
    'accept': <String>['Accept', 'قبول کریں', 'स्वीकार करें'],
    'decline': <String>['Decline', 'رد کریں', 'मना करें'],
    'connecting': <String>['Connecting...', 'جڑ رہا ہے...', 'जुड़ रहा है...'],
    'auth': <String>[
      'Checking PIN...',
      'PIN کی جانچ...',
      'PIN जाँच रहे हैं...'
    ],
    'sending': <String>[
      'Transferring',
      'منتقل ہو رہا ہے',
      'ट्रांसफ़र हो रहा है'
    ],
    'paused': <String>['Paused', 'رکا ہوا', 'रुका हुआ'],
    'done': <String>[
      'Done! Everything arrived.',
      'مکمل! سب کچھ پہنچ گیا۔',
      'हो गया! सब पहुँच गया।'
    ],
    'savedIn': <String>[
      'Saved in the "ZEB Share" folder.',
      '"ZEB Share" فولڈر میں محفوظ ہوا۔',
      '"ZEB Share" फ़ोल्डर में सेव हुआ।'
    ],
    'retry': <String>[
      'Connection lost, trying again',
      'کنکشن ٹوٹا، دوبارہ کوشش',
      'कनेक्शन टूटा, फिर कोशिश'
    ],
    'eta': <String>['left', 'باقی', 'बाकी'],
    'e_auth': <String>['Wrong PIN.', 'غلط PIN۔', 'गलत PIN।'],
    'e_locked': <String>[
      'Too many wrong PINs. Wait one minute.',
      'بہت زیادہ غلط PIN۔ ایک منٹ رکیں۔',
      'बहुत ज़्यादा गलत PIN। एक मिनट रुकें।'
    ],
    'e_busy': <String>[
      'The other phone is busy with another transfer.',
      'دوسرا فون کسی اور منتقلی میں مصروف ہے۔',
      'दूसरा फ़ोन किसी और ट्रांसफ़र में व्यस्त है।'
    ],
    'e_rejected': <String>[
      'The other phone declined.',
      'دوسرے فون نے انکار کیا۔',
      'दूसरे फ़ोन ने मना कर दिया।'
    ],
    'e_space': <String>[
      'Not enough free space on the other phone.',
      'دوسرے فون میں جگہ کم ہے۔',
      'दूसरे फ़ोन में जगह कम है।'
    ],
    'e_network': <String>[
      'Connection lost. Stay close and try again.',
      'کنکشن ٹوٹ گیا۔ قریب رہیں اور دوبارہ کوشش کریں۔',
      'कनेक्शन टूट गया। पास रहें और फिर कोशिश करें।'
    ],
    'e_timeout': <String>[
      'The other phone did not answer.',
      'دوسرے فون نے جواب نہیں دیا۔',
      'दूसरे फ़ोन ने जवाब नहीं दिया।'
    ],
    'e_io': <String>[
      'A file could not be read or saved.',
      'فائل پڑھی یا محفوظ نہیں ہو سکی۔',
      'फ़ाइल पढ़ी या सेव नहीं हो सकी।'
    ],
    'e_cancelled': <String>['Cancelled.', 'منسوخ ہوا۔', 'रद्द हुआ।'],
    'e_other': <String>[
      'Transfer failed.',
      'منتقلی ناکام رہی۔',
      'ट्रांसफ़र नहीं हो सका।'
    ],
    'manual': <String>['Connect by address', 'پتے سے جوڑیں', 'पते से जोड़ें'],
    'yourAddress': <String>['This phone', 'یہ فون', 'यह फ़ोन'],
    'plainNote': <String>[
      'On a shared Wi-Fi the transfer is not encrypted. Use the direct link for private files.',
      'مشترکہ Wi-Fi پر منتقلی خفیہ نہیں ہوتی۔ نجی فائلوں کے لیے براہِ راست لنک استعمال کریں۔',
      'साझा Wi-Fi पर ट्रांसफ़र एन्क्रिप्टेड नहीं होता। निजी फ़ाइलों के लिए सीधा लिंक इस्तेमाल करें।'
    ],
    'menu': <String>[
      'Send with ZEB Share',
      'زیب شیئر سے بھیجیں',
      'ज़ेब शेयर से भेजें'
    ],
    'settingsSub': <String>[
      'Send videos to another phone, fast, without internet',
      'انٹرنیٹ کے بغیر دوسرے فون پر تیزی سے ویڈیو بھیجیں',
      'बिना इंटरनेट दूसरे फ़ोन पर तेज़ी से वीडियो भेजें'
    ],
    'p2pOn': <String>[
      'Direct link ready',
      'براہِ راست لنک تیار',
      'सीधा लिंक तैयार'
    ],
    'p2pTapPeer': <String>[
      'Pick the other phone, then accept the invitation on it.',
      'دوسرا فون چنیں، پھر اس پر دعوت قبول کریں۔',
      'दूसरा फ़ोन चुनें, फिर उस पर आमंत्रण स्वीकार करें।'
    ],
  };

  static String of(BuildContext c, String key) {
    final List<String>? v = _m[key];
    if (v == null) return key;
    final String code = Localizations.localeOf(c).languageCode;
    return code == 'ur' ? v[1] : (code == 'hi' ? v[2] : v[0]);
  }

  static String error(BuildContext c, String code) {
    const Set<String> known = <String>{
      'auth',
      'locked',
      'busy',
      'rejected',
      'space',
      'network',
      'timeout',
      'io',
      'cancelled'
    };
    return of(c, known.contains(code) ? 'e_$code' : 'e_other');
  }

  static String bytes(int b) {
    const List<String> u = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double v = b.toDouble();
    int i = 0;
    while (v >= 1024 && i < u.length - 1) {
      v /= 1024;
      i++;
    }
    return '${v.toStringAsFixed(i == 0 ? 0 : (v >= 100 ? 0 : 1))} ${u[i]}';
  }

  static String duration(int s) {
    if (s >= 3600) return '${s ~/ 3600}h ${(s % 3600) ~/ 60}m';
    if (s >= 60) return '${s ~/ 60}m ${s % 60}s';
    return '${s}s';
  }
}
