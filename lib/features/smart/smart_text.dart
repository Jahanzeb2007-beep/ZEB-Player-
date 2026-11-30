/// All texts for the 4 smart features.
/// English is required. Urdu and Hindi are used when available;
/// any missing key falls back to English (see [SmartText.of]).
class SmartText {
  SmartText._();

  /// Returns the text for [key] in [lang] ('en', 'ur', 'hi'); falls back to English.
  static String of(String key, {String lang = 'en'}) {
    final Map<String, String> table = lang == 'ur'
        ? ur
        : lang == 'hi'
            ? hi
            : en;
    return table[key] ?? en[key] ?? key;
  }

  // English (all keys must exist here).
  static const Map<String, String> en = {
    // General permission screen.
    'permissionTitle': 'Permission Information',
    'notNow': 'Not now',
    'continue': 'Continue',
    'close': 'Close',
    'permissionDenied':
        'Permission was not granted. If you selected "Don’t ask again", you can enable this permission in your phone Settings. This feature will remain OFF until permission is granted.',

    // Sleep-Smart Playback.
    'sleepName': 'Sleep-Smart Playback',
    'sleepDescription':
        'Detect possible signs of sleep using movement, inactivity, microphone or front camera. Always asks before pausing a video.',
    'sleepLimit':
        'Sleep detection is an estimate, not a guaranteed sleep detector. It can make mistakes. ZEB Player always asks you before pausing. You can use motion and touch only, with no camera and no microphone.',

    // Noise-Adaptive Audio.
    'noiseName': 'Noise-Adaptive Audio',
    'noiseDescription':
        'Adjust supported audio effects according to surrounding noise to help make voices easier to hear.',
    'noiseLimit':
        'This cannot perfectly separate voices from music. It boosts the voice range and compresses sound. On the phone speaker the app also hears its own sound, so it works best with headphones.',

    // Replay-Loop Learning.
    'replayName': 'Replay-Loop Learning',
    'replayDescription':
        'Detect repeated backward seeks and save your replayed moments locally so you can find them again.',
    'replayLimit':
        'Replay detection uses playback position changes. It cannot understand the meaning or content of a scene.',

    // Mood-Sync Edge Glow.
    'glowName': 'Mood-Sync Edge Glow',
    'glowDescription':
        'Create a soft ambient light effect around the video using sampled edge colors.',
    'glowLimit':
        'Edge Glow samples colors from the displayed video area. Protected videos, older Android versions or full-screen video may not show the glow.',

    // Microphone permission explanation.
    'micTitle': 'Microphone Access',
    'micBullet1':
        'ZEB Player uses the microphone only inside the app to detect surrounding sound levels for sleep detection or adaptive audio.',
    'micBullet2':
        'The microphone is active only while a video is playing. It stops when the video is paused, the app goes into the background, or casting starts.',
    'micBullet3':
        'Nothing is recorded, saved or sent anywhere. Sound is processed on your phone and discarded immediately.',

    // Front camera permission explanation.
    'camTitle': 'Front Camera Access',
    'camBullet1':
        'ZEB Player uses the front camera only inside the app, only while a video is playing, to see if your eyes are closed.',
    'camBullet2':
        'No picture is taken, saved or sent. The camera stops when the video is paused, the app goes into the background, or casting starts.',
    'camBullet3':
        'Everything is processed on your phone and discarded instantly.',
  };

  // Urdu. TODO: review before publishing.
  static const Map<String, String> ur = {
    'permissionTitle': 'اجازت کی معلومات',
    'notNow': 'ابھی نہیں',
    'continue': 'جاری رکھیں',
    'close': 'بند کریں',
    'permissionDenied':
        'اجازت نہیں ملی۔ اگر آپ نے دوبارہ اجازت نہ دینے کا انتخاب کیا ہے تو فون کی Settings میں جا کر اجازت فعال کریں۔ اجازت ملنے تک یہ فیچر بند رہے گا۔',
    'sleepName': 'سلیپ اسمارٹ پلے بیک',
    'sleepDescription':
        'حرکت، خاموشی، مائیکروفون یا فرنٹ کیمرے سے نیند کی ممکنہ علامات معلوم کریں۔ ویڈیو روکنے سے پہلے ہمیشہ آپ سے پوچھا جائے گا۔',
    'sleepLimit':
        'نیند کی شناخت صرف اندازہ ہے اور غلط بھی ہو سکتی ہے۔ ویڈیو روکنے سے پہلے ZEB Player آپ سے پوچھے گا۔ آپ صرف حرکت اور ٹچ استعمال کر سکتے ہیں، کیمرے اور مائیکروفون کے بغیر۔',
    'noiseName': 'شور کے مطابق آڈیو',
    'noiseDescription':
        'آس پاس کے شور کے مطابق آڈیو ایفیکٹس بدلیں تاکہ آواز بہتر سنائی دے۔',
    'noiseLimit':
        'یہ موسیقی اور انسانی آواز کو مکمل الگ نہیں کر سکتا۔ یہ آواز کی رینج بڑھاتا اور ساؤنڈ کو کمپریس کرتا ہے۔ فون کے اسپیکر پر ایپ اپنی ہی آواز بھی سنتی ہے، اس لیے ہیڈفون کے ساتھ بہتر کام کرتا ہے۔',
    'replayName': 'ری پلے لوپ لرننگ',
    'replayDescription':
        'بار بار پیچھے جا کر دیکھے گئے لمحات پہچانیں اور فون میں محفوظ کریں۔',
    'replayLimit':
        'ری پلے کی شناخت ویڈیو کی پوزیشن میں تبدیلی سے ہوتی ہے۔ یہ سین کا مطلب نہیں سمجھ سکتا۔',
    'glowName': 'موڈ سنک ایج گلو',
    'glowDescription':
        'ویڈیو کے کناروں کے رنگ لے کر اس کے گرد نرم روشنی کا اثر بنائیں۔',
    'glowLimit':
        'محفوظ ویڈیوز، پرانے اینڈرائیڈ یا فل اسکرین ویڈیو پر گلو نہیں دکھ سکتا۔',
    'micTitle': 'مائیکروفون کی اجازت',
    'micBullet1':
        'ZEB Player مائیکروفون صرف ایپ کے اندر استعمال کرتا ہے، تاکہ آس پاس کی آواز کی سطح معلوم کی جا سکے۔',
    'micBullet2':
        'مائیکروفون صرف ویڈیو چلنے کے دوران چالو رہتا ہے۔ ویڈیو رکنے، ایپ بیک گراؤنڈ میں جانے یا کاسٹنگ شروع ہونے پر بند ہو جاتا ہے۔',
    'micBullet3':
        'کچھ بھی ریکارڈ، محفوظ یا کہیں بھیجا نہیں جاتا۔ آواز آپ کے فون پر پروسیس ہو کر فوراً ختم کر دی جاتی ہے۔',
    'camTitle': 'فرنٹ کیمرے کی اجازت',
    'camBullet1':
        'ZEB Player فرنٹ کیمرہ صرف ایپ کے اندر اور صرف ویڈیو چلنے کے دوران استعمال کرتا ہے، تاکہ دیکھ سکے کہ آپ کی آنکھیں بند ہیں یا نہیں۔',
    'camBullet2':
        'کوئی تصویر لی، محفوظ یا بھیجی نہیں جاتی۔ ویڈیو رکنے، ایپ بیک گراؤنڈ میں جانے یا کاسٹنگ شروع ہونے پر کیمرہ بند ہو جاتا ہے۔',
    'camBullet3':
        'سب کچھ آپ کے فون پر پروسیس ہوتا ہے اور فوراً ختم کر دیا جاتا ہے۔',
  };

  // Hindi. TODO: review before publishing.
  static const Map<String, String> hi = {
    'permissionTitle': 'अनुमति की जानकारी',
    'notNow': 'अभी नहीं',
    'continue': 'जारी रखें',
    'close': 'बंद करें',
    'permissionDenied':
        'अनुमति नहीं मिली। यदि आपने दोबारा अनुमति न देने का विकल्प चुना है, तो फोन की Settings में जाकर अनुमति चालू करें। अनुमति मिलने तक यह फीचर बंद रहेगा।',
    'sleepName': 'स्लीप-स्मार्ट प्लेबैक',
    'sleepDescription':
        'हलचल, निष्क्रियता, माइक्रोफोन या फ्रंट कैमरे से नींद के संभावित संकेत पहचानें। वीडियो रोकने से पहले हमेशा आपसे पूछा जाएगा।',
    'sleepLimit':
        'नींद की पहचान सिर्फ अंदाज़ा है और गलत भी हो सकती है। वीडियो रोकने से पहले ZEB Player आपसे पूछेगा। आप केवल हलचल और टच चुन सकते हैं, कैमरे और माइक्रोफोन के बिना।',
    'noiseName': 'नॉइज़-अडेप्टिव ऑडियो',
    'noiseDescription':
        'आसपास के शोर के अनुसार ऑडियो इफेक्ट बदलें ताकि आवाज़ बेहतर सुनाई दे।',
    'noiseLimit':
        'यह संगीत और आवाज़ को पूरी तरह अलग नहीं कर सकता। यह आवाज़ की रेंज बढ़ाता है और साउंड को कंप्रेस करता है। फोन स्पीकर पर ऐप अपनी ही आवाज़ भी सुनता है, इसलिए हेडफोन के साथ बेहतर काम करता है।',
    'replayName': 'रीप्ले-लूप लर्निंग',
    'replayDescription':
        'बार-बार पीछे जाकर देखे गए पलों को पहचानें और फोन में सेव करें।',
    'replayLimit':
        'रीप्ले की पहचान वीडियो की पोजीशन में बदलाव से होती है। यह सीन का अर्थ नहीं समझ सकता।',
    'glowName': 'मूड-सिंक एज ग्लो',
    'glowDescription':
        'वीडियो के किनारों के रंग लेकर उसके चारों ओर हल्की रोशनी का असर बनाएं।',
    'glowLimit':
        'सुरक्षित वीडियो, पुराने एंड्रॉइड या फुल-स्क्रीन वीडियो पर ग्लो नहीं दिख सकता।',
    'micTitle': 'माइक्रोफोन की अनुमति',
    'micBullet1':
        'ZEB Player माइक्रोफोन केवल ऐप के अंदर इस्तेमाल करता है, ताकि आसपास की आवाज़ का स्तर पता चल सके।',
    'micBullet2':
        'माइक्रोफोन केवल वीडियो चलने के दौरान चालू रहता है। वीडियो रुकने, ऐप बैकग्राउंड में जाने या कास्टिंग शुरू होने पर बंद हो जाता है।',
    'micBullet3':
        'कुछ भी रिकॉर्ड, सेव या कहीं भेजा नहीं जाता। आवाज़ आपके फोन पर प्रोसेस होकर तुरंत हटा दी जाती है।',
    'camTitle': 'फ्रंट कैमरे की अनुमति',
    'camBullet1':
        'ZEB Player फ्रंट कैमरा केवल ऐप के अंदर और केवल वीडियो चलने के दौरान इस्तेमाल करता है, ताकि देख सके कि आपकी आंखें बंद हैं या नहीं।',
    'camBullet2':
        'कोई तस्वीर ली, सेव या भेजी नहीं जाती। वीडियो रुकने, ऐप बैकग्राउंड में जाने या कास्टिंग शुरू होने पर कैमरा बंद हो जाता है।',
    'camBullet3':
        'सब कुछ आपके फोन पर प्रोसेस होता है और तुरंत हटा दिया जाता है।',
  };
}
