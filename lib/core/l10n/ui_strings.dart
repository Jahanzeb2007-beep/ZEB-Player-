import 'package:flutter/widgets.dart';

/// Player and library texts (M2). Same idea as [AppStrings]: a map compiled into the
/// app, no files, no network. A language without an entry shows English.
///
/// To translate another language add one entry to [_tr] (same keys, same order as
/// [kUiKeys]). Nothing else needs to change.
const List<String> kUiKeys = <String>[
  'subtitles', 'audioStudio', 'speed', 'sleepTimer', 'timerOff', 'abSetA', 'abSetB',
  'abClear', 'childLock', 'mediaInfo', 'pip', 'subsOn', 'subsOff', 'cannotPlay',
  'enlarged', 'original', 'sleepPaused', 'minShort', 'search', 'allowAccess',
  'noVideos', 'videosCount', 'sdAndStorage',
    'sec', 'newRecKey', 'newRecKeySub', 'changePin', 'changePinSub', 'privacy', 'privacySub', 'appLock', 'appLockSub', 'bioUnlock', 'bioUnlockSub', 'playerH', 'swipeSeek', 'swipeBright', 'swipeVol', 'dtap', 'pinch', 'autoPip', 'bgPlay', 'subsH', 'showSubs', 'subBg', 'textSize', 'playbackH', 'playbackAuto', 'playbackAutoSub', 'resetB', 'volBoost', 'hideVault', 'hiddenOk', 'privateVault', 'noHidden', 'restoreGallery', 'vbackup', 'vrestore', 'vrecovery', 'vkeys', 'appLocked', 'unlockB', 'hideFailed', 'appLockedSub',
];

const List<String> _en = <String>[
  'Subtitles', 'Audio Studio', 'Speed', 'Sleep timer', 'Timer off', 'A-B repeat: set A', 'A-B repeat: set B',
  'A-B repeat: clear', 'Child lock', 'Media info', 'Picture-in-picture', 'Subtitles on', 'Subtitles off', 'Cannot play this video',
  'Screen enlarged', 'Original size', 'Sleep timer: paused', 'min', 'Search', 'Allow video access',
  'No videos found', '{n} videos', 'Storage',
    'Security', 'New Recovery Key', 'Replace your existing Recovery Key. The old key will stop working.', 'Change PIN', 'Update the PIN used to protect your Vault.', 'Privacy Policy', 'How ZEB Player treats your data', 'App Lock', 'Require your Vault PIN or biometrics when reopening ZEB Player.', 'Biometric Vault Unlock', 'Use an enrolled device biometric; PIN remains available.', 'Player', 'Swipe to seek', 'Swipe left side for brightness', 'Swipe right side for volume', 'Double tap: 10 seconds back / forward', 'Pinch to zoom', 'Picture-in-picture when leaving the app', 'Keep playing in background', 'Subtitles (local files only)', 'Show subtitles when available', 'Dark background behind text', 'Text size', 'Playback', 'Playback is automatic', 'ZEB picks and remembers the best way to play each video.', 'Reset', 'Volume boost', 'Hide in Vault', 'Video hidden in the Private Vault.', 'Private Vault', 'No hidden videos yet', 'Restore to Gallery', 'Create encrypted backup', 'Restore backup from folder', 'Create / rotate recovery phrase', 'Recover keys from backup', 'ZEB Player is locked', 'Unlock', 'Could not hide this video.', 'Unlock with your Vault PIN or enabled biometrics to continue.',
];

final Map<String, List<String>> _tr = <String, List<String>>{
  'ur': ['سب ٹائٹلز', 'آڈیو اسٹوڈیو', 'رفتار', 'سلیپ ٹائمر', 'ٹائمر بند', 'A-B دہرائیں: A لگائیں', 'A-B دہرائیں: B لگائیں',
    'A-B دہرائیں: ختم کریں', 'چائلڈ لاک', 'ویڈیو کی معلومات', 'پکچر ان پکچر', 'سب ٹائٹلز آن', 'سب ٹائٹلز آف', 'یہ ویڈیو نہیں چل سکی',
    'اسکرین بڑی ہو گئی', 'اصل سائز', 'سلیپ ٹائمر: روک دیا', 'منٹ', 'تلاش', 'ویڈیوز تک رسائی دیں',
    'کوئی ویڈیو نہیں ملی', '{n} ویڈیوز', 'اسٹوریج',
    'سیکیورٹی', 'نئی ریکوری کی', 'موجودہ ریکوری کی بدلیں۔ پرانی کی کام کرنا بند کر دے گی۔', 'PIN بدلیں', 'وہ PIN اپ ڈیٹ کریں جو آپ کے والٹ کی حفاظت کرتا ہے۔', 'رازداری کی پالیسی', 'ZEB Player آپ کے ڈیٹا کے ساتھ کیا کرتا ہے', 'ایپ لاک', 'ZEB Player دوبارہ کھولنے پر والٹ PIN یا بایومیٹرک مانگیں۔', 'بایومیٹرک والٹ ان لاک', 'فون میں درج بایومیٹرک استعمال کریں؛ PIN پھر بھی موجود رہے گا۔', 'پلیئر', 'سیک کرنے کے لیے سوائپ', 'برائٹنس کے لیے بائیں طرف سوائپ', 'آواز کے لیے دائیں طرف سوائپ', 'ڈبل ٹیپ: 10 سیکنڈ پیچھے / آگے', 'زوم کے لیے پنچ', 'ایپ سے نکلتے وقت پکچر ان پکچر', 'بیک گراؤنڈ میں چلتا رہے', 'سب ٹائٹلز (صرف مقامی فائلیں)', 'دستیاب ہوں تو سب ٹائٹلز دکھائیں', 'متن کے پیچھے گہرا پس منظر', 'متن کا سائز', 'پلے بیک', 'پلے بیک خودکار ہے', 'ZEB ہر ویڈیو کے لیے بہترین طریقہ چن کر یاد رکھتا ہے۔', 'ری سیٹ', 'آواز بڑھائیں', 'والٹ میں چھپائیں', 'ویڈیو پرائیویٹ والٹ میں چھپا دی گئی۔', 'پرائیویٹ والٹ', 'ابھی کوئی چھپی ویڈیو نہیں', 'گیلری میں واپس بھیجیں', 'انکرپٹڈ بیک اپ بنائیں', 'فولڈر سے بیک اپ بحال کریں', 'ریکوری فریز بنائیں / بدلیں', 'بیک اپ سے کلیدیں بحال کریں', 'ZEB Player لاک ہے', 'ان لاک', 'یہ ویڈیو چھپائی نہیں جا سکی۔', 'جاری رکھنے کے لیے والٹ PIN یا فعال بایومیٹرک سے ان لاک کریں۔',
],
  'hi': ['सबटाइटल', 'ऑडियो स्टूडियो', 'गति', 'स्लीप टाइमर', 'टाइमर बंद', 'A-B दोहराएँ: A सेट करें', 'A-B दोहराएँ: B सेट करें',
    'A-B दोहराएँ: हटाएँ', 'चाइल्ड लॉक', 'वीडियो जानकारी', 'पिक्चर-इन-पिक्चर', 'सबटाइटल चालू', 'सबटाइटल बंद', 'यह वीडियो नहीं चल सका',
    'स्क्रीन बड़ी हुई', 'असली आकार', 'स्लीप टाइमर: रोका गया', 'मिनट', 'खोजें', 'वीडियो की अनुमति दें',
    'कोई वीडियो नहीं मिला', '{n} वीडियो', 'स्टोरेज',
    'सुरक्षा', 'नई रिकवरी की', 'मौजूदा रिकवरी की बदलें। पुरानी की काम करना बंद कर देगी।', 'PIN बदलें', 'वह PIN अपडेट करें जो आपके वॉल्ट की सुरक्षा करता है।', 'गोपनीयता नीति', 'ZEB Player आपके डेटा के साथ क्या करता है', 'ऐप लॉक', 'ZEB Player दोबारा खोलने पर वॉल्ट PIN या बायोमेट्रिक माँगें।', 'बायोमेट्रिक वॉल्ट अनलॉक', 'फ़ोन में दर्ज बायोमेट्रिक इस्तेमाल करें; PIN फिर भी उपलब्ध रहेगा।', 'प्लेयर', 'सीक करने के लिए स्वाइप', 'ब्राइटनेस के लिए बाएँ तरफ़ स्वाइप', 'आवाज़ के लिए दाएँ तरफ़ स्वाइप', 'डबल टैप: 10 सेकंड पीछे / आगे', 'ज़ूम के लिए पिंच', 'ऐप से बाहर जाते समय पिक्चर-इन-पिक्चर', 'बैकग्राउंड में चलता रहे', 'सबटाइटल (सिर्फ़ लोकल फ़ाइलें)', 'उपलब्ध होने पर सबटाइटल दिखाएँ', 'टेक्स्ट के पीछे गहरा बैकग्राउंड', 'टेक्स्ट का आकार', 'प्लेबैक', 'प्लेबैक अपने-आप होता है', 'ZEB हर वीडियो के लिए सबसे अच्छा तरीका चुनकर याद रखता है।', 'रीसेट', 'आवाज़ बढ़ाएँ', 'वॉल्ट में छिपाएँ', 'वीडियो प्राइवेट वॉल्ट में छिपा दिया गया।', 'प्राइवेट वॉल्ट', 'अभी कोई छिपा वीडियो नहीं', 'गैलरी में वापस भेजें', 'एन्क्रिप्टेड बैकअप बनाएँ', 'फ़ोल्डर से बैकअप बहाल करें', 'रिकवरी फ़्रेज़ बनाएँ / बदलें', 'बैकअप से कुंजियाँ बहाल करें', 'ZEB Player लॉक है', 'अनलॉक', 'यह वीडियो छिपाया नहीं जा सका।', 'जारी रखने के लिए वॉल्ट PIN या चालू बायोमेट्रिक से अनलॉक करें।',
],
  'ar': ['الترجمة', 'استوديو الصوت', 'السرعة', 'مؤقت النوم', 'إيقاف المؤقت', 'تكرار A-B: تحديد A', 'تكرار A-B: تحديد B',
    'تكرار A-B: مسح', 'قفل الأطفال', 'معلومات الوسائط', 'نافذة عائمة', 'الترجمة مفعّلة', 'الترجمة متوقفة', 'تعذّر تشغيل هذا الفيديو',
    'تم تكبير الشاشة', 'الحجم الأصلي', 'مؤقت النوم: تم الإيقاف', 'د', 'بحث', 'السماح بالوصول إلى الفيديو',
    'لم يتم العثور على فيديوهات', '{n} فيديو', 'التخزين',
    'الأمان', 'مفتاح استرداد جديد', 'استبدل مفتاح الاسترداد الحالي. سيتوقف المفتاح القديم عن العمل.', 'تغيير الرقم السري', 'حدّث الرقم السري الذي يحمي خزنتك.', 'سياسة الخصوصية', 'كيف يتعامل ZEB Player مع بياناتك', 'قفل التطبيق', 'اطلب الرقم السري للخزنة أو البصمة عند إعادة فتح ZEB Player.', 'فتح الخزنة بالبصمة', 'استخدم بصمة الجهاز المسجّلة؛ يبقى الرقم السري متاحًا.', 'المشغّل', 'اسحب للتقديم', 'اسحب على الجانب الأيسر للسطوع', 'اسحب على الجانب الأيمن للصوت', 'نقر مزدوج: 10 ثوانٍ للخلف / للأمام', 'قرص للتكبير', 'نافذة عائمة عند مغادرة التطبيق', 'استمر بالتشغيل في الخلفية', 'الترجمة (الملفات المحلية فقط)', 'إظهار الترجمة عند توفرها', 'خلفية داكنة خلف النص', 'حجم النص', 'التشغيل', 'التشغيل تلقائي', 'يختار ZEB أفضل طريقة لتشغيل كل فيديو ويتذكرها.', 'إعادة ضبط', 'تعزيز الصوت', 'إخفاء في الخزنة', 'تم إخفاء الفيديو في الخزنة الخاصة.', 'الخزنة الخاصة', 'لا توجد فيديوهات مخفية بعد', 'استعادة إلى المعرض', 'إنشاء نسخة احتياطية مشفّرة', 'استعادة نسخة احتياطية من مجلد', 'إنشاء / تدوير عبارة الاسترداد', 'استرداد المفاتيح من نسخة احتياطية', 'ZEB Player مقفل', 'فتح القفل', 'تعذّر إخفاء هذا الفيديو.', 'افتح القفل بالرقم السري للخزنة أو البصمة المفعّلة للمتابعة.',
],
  'fa': ['زیرنویس', 'استودیو صدا', 'سرعت', 'تایمر خواب', 'خاموش', 'تکرار A-B: تعیین A', 'تکرار A-B: تعیین B',
    'تکرار A-B: پاک کردن', 'قفل کودک', 'اطلاعات رسانه', 'تصویر در تصویر', 'زیرنویس روشن', 'زیرنویس خاموش', 'این ویدیو پخش نشد',
    'صفحه بزرگ شد', 'اندازهٔ اصلی', 'تایمر خواب: متوقف شد', 'دقیقه', 'جستجو', 'اجازهٔ دسترسی به ویدیو',
    'ویدیویی پیدا نشد', '{n} ویدیو', 'حافظه',
    'امنیت', 'کلید بازیابی جدید', 'کلید بازیابی فعلی را جایگزین کنید. کلید قبلی دیگر کار نخواهد کرد.', 'تغییر رمز', 'رمزی را که از گاوصندوق شما محافظت می‌کند به‌روزرسانی کنید.', 'سیاست حریم خصوصی', 'ZEB Player با داده‌های شما چه می‌کند', 'قفل برنامه', 'هنگام باز کردن دوباره ZEB Player رمز گاوصندوق یا بیومتریک را بخواهید.', 'باز کردن گاوصندوق با بیومتریک', 'از بیومتریک ثبت‌شدهٔ دستگاه استفاده کنید؛ رمز همچنان در دسترس است.', 'پخش‌کننده', 'برای جلو/عقب بردن بکشید', 'برای روشنایی سمت چپ را بکشید', 'برای صدا سمت راست را بکشید', 'دو ضربه: ۱۰ ثانیه عقب / جلو', 'با دو انگشت بزرگ‌نمایی', 'تصویر در تصویر هنگام خروج از برنامه', 'پخش در پس‌زمینه ادامه یابد', 'زیرنویس (فقط فایل‌های محلی)', 'نمایش زیرنویس در صورت وجود', 'پس‌زمینهٔ تیره پشت متن', 'اندازهٔ متن', 'پخش', 'پخش خودکار است', 'ZEB بهترین روش پخش هر ویدیو را انتخاب و به یاد می‌سپارد.', 'بازنشانی', 'تقویت صدا', 'پنهان کردن در گاوصندوق', 'ویدیو در گاوصندوق خصوصی پنهان شد.', 'گاوصندوق خصوصی', 'هنوز ویدیوی پنهانی نیست', 'بازگردانی به گالری', 'ساخت پشتیبان رمزگذاری‌شده', 'بازیابی پشتیبان از پوشه', 'ساخت / تغییر عبارت بازیابی', 'بازیابی کلیدها از پشتیبان', 'ZEB Player قفل است', 'باز کردن قفل', 'این ویدیو پنهان نشد.', 'برای ادامه با رمز گاوصندوق یا بیومتریک فعال قفل را باز کنید.',
],
  'bn': ['সাবটাইটেল', 'অডিও স্টুডিও', 'গতি', 'স্লিপ টাইমার', 'টাইমার বন্ধ', 'A-B পুনরাবৃত্তি: A সেট', 'A-B পুনরাবৃত্তি: B সেট',
    'A-B পুনরাবৃত্তি: মুছুন', 'চাইল্ড লক', 'মিডিয়া তথ্য', 'পিকচার-ইন-পিকচার', 'সাবটাইটেল চালু', 'সাবটাইটেল বন্ধ', 'এই ভিডিও চালানো যায়নি',
    'স্ক্রিন বড় হয়েছে', 'আসল আকার', 'স্লিপ টাইমার: বিরতি', 'মিনিট', 'খুঁজুন', 'ভিডিওর অনুমতি দিন',
    'কোনো ভিডিও পাওয়া যায়নি', '{n}টি ভিডিও', 'স্টোরেজ',
    'নিরাপত্তা', 'নতুন রিকভারি কী', 'বর্তমান রিকভারি কী বদলান। পুরোনো কী আর কাজ করবে না।', 'পিন পরিবর্তন', 'আপনার ভল্ট সুরক্ষার পিন আপডেট করুন।', 'গোপনীয়তা নীতি', 'ZEB Player আপনার ডেটা নিয়ে কী করে', 'অ্যাপ লক', 'ZEB Player আবার খুললে ভল্ট পিন বা বায়োমেট্রিক চাইবে।', 'বায়োমেট্রিক ভল্ট আনলক', 'ডিভাইসে নথিভুক্ত বায়োমেট্রিক ব্যবহার করুন; পিন তবুও থাকবে।', 'প্লেয়ার', 'সিক করতে সোয়াইপ', 'উজ্জ্বলতার জন্য বাঁ দিকে সোয়াইপ', 'ভলিউমের জন্য ডান দিকে সোয়াইপ', 'ডাবল ট্যাপ: ১০ সেকেন্ড পিছনে / সামনে', 'জুমের জন্য পিঞ্চ', 'অ্যাপ ছাড়ার সময় পিকচার-ইন-পিকচার', 'ব্যাকগ্রাউন্ডে চলতে থাকুক', 'সাবটাইটেল (শুধু লোকাল ফাইল)', 'থাকলে সাবটাইটেল দেখান', 'লেখার পেছনে গাঢ় ব্যাকগ্রাউন্ড', 'লেখার আকার', 'প্লেব্যাক', 'প্লেব্যাক স্বয়ংক্রিয়', 'ZEB প্রতিটি ভিডিওর সেরা উপায় বেছে মনে রাখে।', 'রিসেট', 'ভলিউম বুস্ট', 'ভল্টে লুকান', 'ভিডিওটি প্রাইভেট ভল্টে লুকানো হয়েছে।', 'প্রাইভেট ভল্ট', 'এখনো কোনো লুকানো ভিডিও নেই', 'গ্যালারিতে ফেরত দিন', 'এনক্রিপ্টেড ব্যাকআপ তৈরি করুন', 'ফোল্ডার থেকে ব্যাকআপ পুনরুদ্ধার', 'রিকভারি ফ্রেজ তৈরি / বদল', 'ব্যাকআপ থেকে কী পুনরুদ্ধার', 'ZEB Player লক করা আছে', 'আনলক', 'এই ভিডিও লুকানো যায়নি।', 'চালিয়ে যেতে ভল্ট পিন বা চালু বায়োমেট্রিক দিয়ে আনলক করুন।',
],
  'pa': ['ਸਬਟਾਈਟਲ', 'ਆਡੀਓ ਸਟੂਡੀਓ', 'ਗਤੀ', 'ਸਲੀਪ ਟਾਈਮਰ', 'ਟਾਈਮਰ ਬੰਦ', 'A-B ਦੁਹਰਾਓ: A ਸੈੱਟ ਕਰੋ', 'A-B ਦੁਹਰਾਓ: B ਸੈੱਟ ਕਰੋ',
    'A-B ਦੁਹਰਾਓ: ਹਟਾਓ', 'ਚਾਈਲਡ ਲਾਕ', 'ਮੀਡੀਆ ਜਾਣਕਾਰੀ', 'ਪਿਕਚਰ-ਇਨ-ਪਿਕਚਰ', 'ਸਬਟਾਈਟਲ ਚਾਲੂ', 'ਸਬਟਾਈਟਲ ਬੰਦ', 'ਇਹ ਵੀਡੀਓ ਨਹੀਂ ਚੱਲ ਸਕੀ',
    'ਸਕ੍ਰੀਨ ਵੱਡੀ ਹੋਈ', 'ਅਸਲੀ ਆਕਾਰ', 'ਸਲੀਪ ਟਾਈਮਰ: ਰੋਕਿਆ', 'ਮਿੰਟ', 'ਖੋਜੋ', 'ਵੀਡੀਓ ਦੀ ਇਜਾਜ਼ਤ ਦਿਓ',
    'ਕੋਈ ਵੀਡੀਓ ਨਹੀਂ ਮਿਲੀ', '{n} ਵੀਡੀਓ', 'ਸਟੋਰੇਜ',
    'ਸੁਰੱਖਿਆ', 'ਨਵੀਂ ਰਿਕਵਰੀ ਕੀ', 'ਮੌਜੂਦਾ ਰਿਕਵਰੀ ਕੀ ਬਦਲੋ। ਪੁਰਾਣੀ ਕੀ ਕੰਮ ਕਰਨਾ ਬੰਦ ਕਰ ਦੇਵੇਗੀ।', 'PIN ਬਦਲੋ', 'ਉਹ PIN ਅੱਪਡੇਟ ਕਰੋ ਜੋ ਤੁਹਾਡੇ ਵਾਲਟ ਦੀ ਸੁਰੱਖਿਆ ਕਰਦਾ ਹੈ।', 'ਗੋਪਨੀਯਤਾ ਨੀਤੀ', 'ZEB Player ਤੁਹਾਡੇ ਡੇਟਾ ਨਾਲ ਕੀ ਕਰਦਾ ਹੈ', 'ਐਪ ਲਾਕ', 'ZEB Player ਦੁਬਾਰਾ ਖੋਲ੍ਹਣ ਤੇ ਵਾਲਟ PIN ਜਾਂ ਬਾਇਓਮੈਟ੍ਰਿਕ ਮੰਗੋ।', 'ਬਾਇਓਮੈਟ੍ਰਿਕ ਵਾਲਟ ਅਨਲਾਕ', 'ਫ਼ੋਨ ਵਿੱਚ ਦਰਜ ਬਾਇਓਮੈਟ੍ਰਿਕ ਵਰਤੋ; PIN ਫਿਰ ਵੀ ਮੌਜੂਦ ਰਹੇਗਾ।', 'ਪਲੇਅਰ', 'ਸੀਕ ਕਰਨ ਲਈ ਸਵਾਈਪ', 'ਚਮਕ ਲਈ ਖੱਬੇ ਪਾਸੇ ਸਵਾਈਪ', 'ਆਵਾਜ਼ ਲਈ ਸੱਜੇ ਪਾਸੇ ਸਵਾਈਪ', 'ਡਬਲ ਟੈਪ: 10 ਸਕਿੰਟ ਪਿੱਛੇ / ਅੱਗੇ', 'ਜ਼ੂਮ ਲਈ ਪਿੰਚ', 'ਐਪ ਤੋਂ ਬਾਹਰ ਜਾਣ ਵੇਲੇ ਪਿਕਚਰ-ਇਨ-ਪਿਕਚਰ', 'ਬੈਕਗ੍ਰਾਊਂਡ ਵਿੱਚ ਚੱਲਦਾ ਰਹੇ', 'ਸਬਟਾਈਟਲ (ਸਿਰਫ਼ ਲੋਕਲ ਫ਼ਾਈਲਾਂ)', 'ਮੌਜੂਦ ਹੋਣ ਤੇ ਸਬਟਾਈਟਲ ਦਿਖਾਓ', 'ਲਿਖਤ ਪਿੱਛੇ ਗੂੜ੍ਹਾ ਬੈਕਗ੍ਰਾਊਂਡ', 'ਲਿਖਤ ਦਾ ਆਕਾਰ', 'ਪਲੇਬੈਕ', 'ਪਲੇਬੈਕ ਆਪਣੇ-ਆਪ ਹੁੰਦਾ ਹੈ', 'ZEB ਹਰ ਵੀਡੀਓ ਲਈ ਸਭ ਤੋਂ ਵਧੀਆ ਤਰੀਕਾ ਚੁਣ ਕੇ ਯਾਦ ਰੱਖਦਾ ਹੈ।', 'ਰੀਸੈੱਟ', 'ਆਵਾਜ਼ ਵਧਾਓ', 'ਵਾਲਟ ਵਿੱਚ ਲੁਕਾਓ', 'ਵੀਡੀਓ ਪ੍ਰਾਈਵੇਟ ਵਾਲਟ ਵਿੱਚ ਲੁਕਾ ਦਿੱਤੀ ਗਈ।', 'ਪ੍ਰਾਈਵੇਟ ਵਾਲਟ', 'ਹਾਲੇ ਕੋਈ ਲੁਕੀ ਵੀਡੀਓ ਨਹੀਂ', 'ਗੈਲਰੀ ਵਿੱਚ ਵਾਪਸ ਭੇਜੋ', 'ਇਨਕ੍ਰਿਪਟਡ ਬੈਕਅੱਪ ਬਣਾਓ', 'ਫ਼ੋਲਡਰ ਤੋਂ ਬੈਕਅੱਪ ਬਹਾਲ ਕਰੋ', 'ਰਿਕਵਰੀ ਫ਼੍ਰੇਜ਼ ਬਣਾਓ / ਬਦਲੋ', 'ਬੈਕਅੱਪ ਤੋਂ ਕੁੰਜੀਆਂ ਬਹਾਲ ਕਰੋ', 'ZEB Player ਲਾਕ ਹੈ', 'ਅਨਲਾਕ', 'ਇਹ ਵੀਡੀਓ ਲੁਕਾਈ ਨਹੀਂ ਜਾ ਸਕੀ।', 'ਜਾਰੀ ਰੱਖਣ ਲਈ ਵਾਲਟ PIN ਜਾਂ ਚਾਲੂ ਬਾਇਓਮੈਟ੍ਰਿਕ ਨਾਲ ਅਨਲਾਕ ਕਰੋ।',
],
  'es': ['Subtítulos', 'Estudio de audio', 'Velocidad', 'Temporizador de apagado', 'Temporizador desactivado', 'Repetir A-B: fijar A', 'Repetir A-B: fijar B',
    'Repetir A-B: borrar', 'Bloqueo infantil', 'Info del archivo', 'Imagen en imagen', 'Subtítulos activados', 'Subtítulos desactivados', 'No se puede reproducir este vídeo',
    'Pantalla ampliada', 'Tamaño original', 'Temporizador: en pausa', 'min', 'Buscar', 'Permitir acceso a vídeos',
    'No se encontraron vídeos', '{n} vídeos', 'Almacenamiento',
    'Seguridad', 'Nueva clave de recuperación', 'Reemplaza tu clave de recuperación actual. La anterior dejará de funcionar.', 'Cambiar PIN', 'Actualiza el PIN que protege tu Bóveda.', 'Política de privacidad', 'Cómo trata ZEB Player tus datos', 'Bloqueo de la app', 'Pedir el PIN de la Bóveda o biometría al volver a abrir ZEB Player.', 'Desbloqueo biométrico de la Bóveda', 'Usa un dato biométrico registrado en el dispositivo; el PIN sigue disponible.', 'Reproductor', 'Desliza para avanzar o retroceder', 'Desliza a la izquierda para el brillo', 'Desliza a la derecha para el volumen', 'Doble toque: 10 segundos atrás / adelante', 'Pellizca para ampliar', 'Imagen en imagen al salir de la app', 'Seguir reproduciendo en segundo plano', 'Subtítulos (solo archivos locales)', 'Mostrar subtítulos si hay', 'Fondo oscuro detrás del texto', 'Tamaño del texto', 'Reproducción', 'La reproducción es automática', 'ZEB elige y recuerda la mejor forma de reproducir cada vídeo.', 'Restablecer', 'Aumento de volumen', 'Ocultar en la Bóveda', 'Vídeo oculto en la Bóveda privada.', 'Bóveda privada', 'Aún no hay vídeos ocultos', 'Restaurar a la galería', 'Crear copia de seguridad cifrada', 'Restaurar copia desde carpeta', 'Crear / renovar frase de recuperación', 'Recuperar claves desde la copia', 'ZEB Player está bloqueado', 'Desbloquear', 'No se pudo ocultar este vídeo.', 'Desbloquea con el PIN de la Bóveda o la biometría activada para continuar.',
],
  'fr': ['Sous-titres', 'Studio audio', 'Vitesse', 'Minuterie de veille', 'Minuterie désactivée', 'Répéter A-B : définir A', 'Répéter A-B : définir B',
    'Répéter A-B : effacer', 'Verrouillage enfant', 'Infos du média', 'Image dans l’image', 'Sous-titres activés', 'Sous-titres désactivés', 'Impossible de lire cette vidéo',
    'Écran agrandi', 'Taille d’origine', 'Minuterie : en pause', 'min', 'Rechercher', 'Autoriser l’accès aux vidéos',
    'Aucune vidéo trouvée', '{n} vidéos', 'Stockage',
    'Sécurité', 'Nouvelle clé de récupération', 'Remplacez votre clé de récupération actuelle. L’ancienne cessera de fonctionner.', 'Changer le code PIN', 'Mettez à jour le code PIN qui protège votre coffre.', 'Politique de confidentialité', 'Comment ZEB Player traite vos données', 'Verrouillage de l’app', 'Demander le PIN du coffre ou la biométrie à la réouverture de ZEB Player.', 'Déverrouillage biométrique du coffre', 'Utilisez une biométrie enregistrée sur l’appareil ; le PIN reste disponible.', 'Lecteur', 'Balayer pour avancer ou reculer', 'Balayer à gauche pour la luminosité', 'Balayer à droite pour le volume', 'Double appui : 10 secondes en arrière / avant', 'Pincer pour zoomer', 'Image dans l’image en quittant l’app', 'Continuer la lecture en arrière-plan', 'Sous-titres (fichiers locaux uniquement)', 'Afficher les sous-titres s’ils existent', 'Fond sombre derrière le texte', 'Taille du texte', 'Lecture', 'La lecture est automatique', 'ZEB choisit et mémorise la meilleure façon de lire chaque vidéo.', 'Réinitialiser', 'Amplification du volume', 'Masquer dans le coffre', 'Vidéo masquée dans le coffre privé.', 'Coffre privé', 'Aucune vidéo masquée pour l’instant', 'Restaurer dans la galerie', 'Créer une sauvegarde chiffrée', 'Restaurer une sauvegarde depuis un dossier', 'Créer / renouveler la phrase de récupération', 'Récupérer les clés depuis une sauvegarde', 'ZEB Player est verrouillé', 'Déverrouiller', 'Impossible de masquer cette vidéo.', 'Déverrouillez avec le PIN du coffre ou la biométrie activée pour continuer.',
],
  'de': ['Untertitel', 'Audio-Studio', 'Geschwindigkeit', 'Sleep-Timer', 'Timer aus', 'A-B-Wiederholung: A setzen', 'A-B-Wiederholung: B setzen',
    'A-B-Wiederholung: löschen', 'Kindersicherung', 'Medieninfo', 'Bild-in-Bild', 'Untertitel an', 'Untertitel aus', 'Dieses Video kann nicht abgespielt werden',
    'Bildschirm vergrößert', 'Originalgröße', 'Sleep-Timer: pausiert', 'Min.', 'Suchen', 'Zugriff auf Videos erlauben',
    'Keine Videos gefunden', '{n} Videos', 'Speicher',
    'Sicherheit', 'Neuer Wiederherstellungsschlüssel', 'Ersetzt Ihren bisherigen Wiederherstellungsschlüssel. Der alte funktioniert dann nicht mehr.', 'PIN ändern', 'Aktualisieren Sie die PIN, die Ihren Tresor schützt.', 'Datenschutzerklärung', 'Wie ZEB Player mit Ihren Daten umgeht', 'App-Sperre', 'Beim erneuten Öffnen von ZEB Player Tresor-PIN oder Biometrie verlangen.', 'Biometrisches Entsperren des Tresors', 'Biometrie des Geräts verwenden; die PIN bleibt verfügbar.', 'Player', 'Wischen zum Spulen', 'Links wischen für Helligkeit', 'Rechts wischen für Lautstärke', 'Doppeltippen: 10 Sekunden zurück / vor', 'Zum Zoomen zusammenziehen', 'Bild-in-Bild beim Verlassen der App', 'Im Hintergrund weiterspielen', 'Untertitel (nur lokale Dateien)', 'Untertitel anzeigen, wenn vorhanden', 'Dunkler Hintergrund hinter dem Text', 'Textgröße', 'Wiedergabe', 'Wiedergabe erfolgt automatisch', 'ZEB wählt und merkt sich die beste Wiedergabeart für jedes Video.', 'Zurücksetzen', 'Lautstärkeverstärkung', 'Im Tresor verstecken', 'Video im privaten Tresor versteckt.', 'Privater Tresor', 'Noch keine versteckten Videos', 'In die Galerie zurücklegen', 'Verschlüsselte Sicherung erstellen', 'Sicherung aus Ordner wiederherstellen', 'Wiederherstellungsphrase erstellen / erneuern', 'Schlüssel aus Sicherung wiederherstellen', 'ZEB Player ist gesperrt', 'Entsperren', 'Dieses Video konnte nicht versteckt werden.', 'Zum Fortfahren mit Tresor-PIN oder aktivierter Biometrie entsperren.',
],
  'pt': ['Legendas', 'Estúdio de áudio', 'Velocidade', 'Temporizador de sono', 'Temporizador desligado', 'Repetir A-B: definir A', 'Repetir A-B: definir B',
    'Repetir A-B: limpar', 'Bloqueio infantil', 'Info da mídia', 'Picture-in-picture', 'Legendas ativadas', 'Legendas desativadas', 'Não foi possível reproduzir este vídeo',
    'Tela ampliada', 'Tamanho original', 'Temporizador: pausado', 'min', 'Pesquisar', 'Permitir acesso a vídeos',
    'Nenhum vídeo encontrado', '{n} vídeos', 'Armazenamento',
    'Segurança', 'Nova chave de recuperação', 'Substitua sua chave de recuperação atual. A antiga deixará de funcionar.', 'Alterar PIN', 'Atualize o PIN que protege seu Cofre.', 'Política de privacidade', 'Como o ZEB Player trata seus dados', 'Bloqueio do app', 'Exigir o PIN do Cofre ou biometria ao reabrir o ZEB Player.', 'Desbloqueio biométrico do Cofre', 'Use uma biometria cadastrada no aparelho; o PIN continua disponível.', 'Player', 'Deslize para avançar ou voltar', 'Deslize à esquerda para brilho', 'Deslize à direita para volume', 'Toque duplo: 10 segundos para trás / frente', 'Pinça para ampliar', 'Picture-in-picture ao sair do app', 'Continuar tocando em segundo plano', 'Legendas (somente arquivos locais)', 'Mostrar legendas quando houver', 'Fundo escuro atrás do texto', 'Tamanho do texto', 'Reprodução', 'A reprodução é automática', 'O ZEB escolhe e lembra a melhor forma de reproduzir cada vídeo.', 'Redefinir', 'Reforço de volume', 'Ocultar no Cofre', 'Vídeo oculto no Cofre privado.', 'Cofre privado', 'Nenhum vídeo oculto ainda', 'Restaurar para a galeria', 'Criar backup criptografado', 'Restaurar backup de uma pasta', 'Criar / renovar frase de recuperação', 'Recuperar chaves do backup', 'O ZEB Player está bloqueado', 'Desbloquear', 'Não foi possível ocultar este vídeo.', 'Desbloqueie com o PIN do Cofre ou a biometria ativada para continuar.',
],
  'ru': ['Субтитры', 'Аудиостудия', 'Скорость', 'Таймер сна', 'Таймер выключен', 'Повтор A-B: задать A', 'Повтор A-B: задать B',
    'Повтор A-B: сбросить', 'Детский замок', 'О медиафайле', 'Картинка в картинке', 'Субтитры включены', 'Субтитры выключены', 'Не удаётся воспроизвести видео',
    'Экран увеличен', 'Исходный размер', 'Таймер сна: пауза', 'мин', 'Поиск', 'Разрешить доступ к видео',
    'Видео не найдены', 'Видео: {n}', 'Память',
    'Безопасность', 'Новый ключ восстановления', 'Заменить текущий ключ восстановления. Старый ключ перестанет работать.', 'Сменить PIN', 'Обновите PIN, который защищает ваше хранилище.', 'Политика конфиденциальности', 'Как ZEB Player обращается с вашими данными', 'Блокировка приложения', 'Запрашивать PIN хранилища или биометрию при повторном открытии ZEB Player.', 'Биометрическая разблокировка хранилища', 'Используйте биометрию устройства; PIN остаётся доступным.', 'Плеер', 'Проведите для перемотки', 'Проведите слева для яркости', 'Проведите справа для громкости', 'Двойное касание: 10 секунд назад / вперёд', 'Щипок для масштабирования', '«Картинка в картинке» при выходе из приложения', 'Продолжать воспроизведение в фоне', 'Субтитры (только локальные файлы)', 'Показывать субтитры, если есть', 'Тёмный фон под текстом', 'Размер текста', 'Воспроизведение', 'Воспроизведение автоматическое', 'ZEB выбирает и запоминает лучший способ воспроизведения каждого видео.', 'Сбросить', 'Усиление громкости', 'Скрыть в хранилище', 'Видео скрыто в личном хранилище.', 'Личное хранилище', 'Скрытых видео пока нет', 'Вернуть в галерею', 'Создать зашифрованную копию', 'Восстановить копию из папки', 'Создать / обновить фразу восстановления', 'Восстановить ключи из копии', 'ZEB Player заблокирован', 'Разблокировать', 'Не удалось скрыть это видео.', 'Для продолжения разблокируйте PIN хранилища или включённой биометрией.',
],
  'tr': ['Altyazılar', 'Ses Stüdyosu', 'Hız', 'Uyku zamanlayıcısı', 'Zamanlayıcı kapalı', 'A-B tekrarı: A’yı ayarla', 'A-B tekrarı: B’yi ayarla',
    'A-B tekrarı: temizle', 'Çocuk kilidi', 'Medya bilgisi', 'Pencere içinde pencere', 'Altyazılar açık', 'Altyazılar kapalı', 'Bu video oynatılamıyor',
    'Ekran büyütüldü', 'Orijinal boyut', 'Uyku zamanlayıcısı: duraklatıldı', 'dk', 'Ara', 'Video erişimine izin ver',
    'Video bulunamadı', '{n} video', 'Depolama',
    'Güvenlik', 'Yeni Kurtarma Anahtarı', 'Mevcut Kurtarma Anahtarınızı değiştirin. Eski anahtar çalışmayı bırakır.', 'PIN’i değiştir', 'Kasanızı koruyan PIN’i güncelleyin.', 'Gizlilik Politikası', 'ZEB Player verilerinize nasıl davranır', 'Uygulama kilidi', 'ZEB Player yeniden açılırken Kasa PIN’i veya biyometri iste.', 'Biyometrik Kasa kilidi açma', 'Cihaza kayıtlı biyometriği kullanın; PIN yine de kullanılabilir.', 'Oynatıcı', 'Sarmak için kaydır', 'Parlaklık için sol tarafı kaydır', 'Ses için sağ tarafı kaydır', 'Çift dokunma: 10 saniye geri / ileri', 'Yakınlaştırmak için çimdikle', 'Uygulamadan çıkarken pencere içinde pencere', 'Arka planda oynatmaya devam et', 'Altyazılar (yalnızca yerel dosyalar)', 'Varsa altyazıları göster', 'Metnin arkasında koyu zemin', 'Metin boyutu', 'Oynatma', 'Oynatma otomatiktir', 'ZEB her video için en iyi yolu seçer ve hatırlar.', 'Sıfırla', 'Ses güçlendirme', 'Kasada gizle', 'Video Özel Kasada gizlendi.', 'Özel Kasa', 'Henüz gizli video yok', 'Galeriye geri yükle', 'Şifreli yedek oluştur', 'Klasörden yedeği geri yükle', 'Kurtarma ifadesi oluştur / yenile', 'Yedekten anahtarları kurtar', 'ZEB Player kilitli', 'Kilidi aç', 'Bu video gizlenemedi.', 'Devam etmek için Kasa PIN’i veya etkin biyometri ile kilidi açın.',
],
  'id': ['Subtitel', 'Studio Audio', 'Kecepatan', 'Timer tidur', 'Timer mati', 'Ulangi A-B: setel A', 'Ulangi A-B: setel B',
    'Ulangi A-B: hapus', 'Kunci anak', 'Info media', 'Picture-in-picture', 'Subtitel aktif', 'Subtitel nonaktif', 'Video ini tidak dapat diputar',
    'Layar diperbesar', 'Ukuran asli', 'Timer tidur: dijeda', 'mnt', 'Cari', 'Izinkan akses video',
    'Video tidak ditemukan', '{n} video', 'Penyimpanan',
    'Keamanan', 'Kunci Pemulihan Baru', 'Ganti Kunci Pemulihan Anda. Kunci lama tidak akan berfungsi lagi.', 'Ubah PIN', 'Perbarui PIN yang melindungi Brankas Anda.', 'Kebijakan Privasi', 'Cara ZEB Player memperlakukan data Anda', 'Kunci Aplikasi', 'Minta PIN Brankas atau biometrik saat membuka ZEB Player lagi.', 'Buka Brankas dengan Biometrik', 'Gunakan biometrik perangkat yang terdaftar; PIN tetap tersedia.', 'Pemutar', 'Geser untuk menggeser posisi', 'Geser sisi kiri untuk kecerahan', 'Geser sisi kanan untuk volume', 'Ketuk dua kali: 10 detik mundur / maju', 'Cubit untuk memperbesar', 'Picture-in-picture saat keluar dari aplikasi', 'Tetap memutar di latar belakang', 'Subtitel (hanya file lokal)', 'Tampilkan subtitel jika tersedia', 'Latar gelap di belakang teks', 'Ukuran teks', 'Pemutaran', 'Pemutaran otomatis', 'ZEB memilih dan mengingat cara terbaik memutar tiap video.', 'Atur ulang', 'Penguat volume', 'Sembunyikan di Brankas', 'Video disembunyikan di Brankas Pribadi.', 'Brankas Pribadi', 'Belum ada video tersembunyi', 'Kembalikan ke Galeri', 'Buat cadangan terenkripsi', 'Pulihkan cadangan dari folder', 'Buat / ganti frasa pemulihan', 'Pulihkan kunci dari cadangan', 'ZEB Player terkunci', 'Buka kunci', 'Video ini tidak dapat disembunyikan.', 'Buka kunci dengan PIN Brankas atau biometrik aktif untuk melanjutkan.',
],
  'zh': ['字幕', '音频工作室', '速度', '睡眠定时', '定时关闭', 'A-B 循环：设置 A 点', 'A-B 循环：设置 B 点',
    'A-B 循环：清除', '儿童锁', '媒体信息', '画中画', '字幕已开启', '字幕已关闭', '无法播放此视频',
    '屏幕已放大', '原始大小', '睡眠定时：已暂停', '分钟', '搜索', '允许访问视频',
    '未找到视频', '{n} 个视频', '存储',
    '安全', '新的恢复密钥', '替换现有恢复密钥，旧密钥将失效。', '更改 PIN', '更新用于保护保险库的 PIN。', '隐私政策', 'ZEB Player 如何处理您的数据', '应用锁', '重新打开 ZEB Player 时需要保险库 PIN 或生物识别。', '生物识别解锁保险库', '使用设备已录入的生物识别；PIN 仍可使用。', '播放器', '滑动以快进/快退', '滑动左侧调节亮度', '滑动右侧调节音量', '双击：后退/前进 10 秒', '双指缩放', '离开应用时使用画中画', '在后台继续播放', '字幕（仅限本地文件）', '有字幕时显示', '文字后显示深色背景', '文字大小', '播放', '播放方式自动选择', 'ZEB 会为每个视频选择并记住最佳播放方式。', '重置', '音量增强', '隐藏到保险库', '视频已隐藏到私人保险库。', '私人保险库', '还没有隐藏的视频', '还原到相册', '创建加密备份', '从文件夹还原备份', '创建 / 更换恢复短语', '从备份恢复密钥', 'ZEB Player 已锁定', '解锁', '无法隐藏此视频。', '请使用保险库 PIN 或已启用的生物识别解锁以继续。',
],
  'ja': ['字幕', 'オーディオスタジオ', '速度', 'スリープタイマー', 'タイマーオフ', 'A-B リピート：A を設定', 'A-B リピート：B を設定',
    'A-B リピート：解除', 'チャイルドロック', 'メディア情報', 'ピクチャーインピクチャー', '字幕オン', '字幕オフ', 'この動画を再生できません',
    '画面を拡大しました', '元のサイズ', 'スリープタイマー：一時停止', '分', '検索', '動画へのアクセスを許可',
    '動画が見つかりません', '{n} 本の動画', 'ストレージ',
    'セキュリティ', '新しいリカバリーキー', '現在のリカバリーキーを置き換えます。古いキーは使えなくなります。', 'PIN を変更', '保管庫を守る PIN を更新します。', 'プライバシーポリシー', 'ZEB Player のデータの取り扱い', 'アプリロック', 'ZEB Player を開き直すとき、保管庫の PIN または生体認証を求めます。', '生体認証で保管庫を解除', '端末に登録した生体認証を使います。PIN も引き続き使えます。', 'プレーヤー', 'スワイプでシーク', '左側のスワイプで明るさ', '右側のスワイプで音量', 'ダブルタップ：10 秒戻る／進む', 'ピンチでズーム', 'アプリを離れるときピクチャーインピクチャー', 'バックグラウンドで再生を続ける', '字幕（ローカルファイルのみ）', '字幕があれば表示', '文字の背景を暗くする', '文字サイズ', '再生', '再生は自動です', 'ZEB は各動画に最適な再生方法を選んで記憶します。', 'リセット', '音量ブースト', '保管庫に隠す', '動画をプライベート保管庫に隠しました。', 'プライベート保管庫', '隠した動画はまだありません', 'ギャラリーに戻す', '暗号化バックアップを作成', 'フォルダからバックアップを復元', 'リカバリーフレーズを作成／更新', 'バックアップからキーを復元', 'ZEB Player はロックされています', 'ロック解除', 'この動画を隠せませんでした。', '続けるには保管庫の PIN または有効な生体認証でロックを解除してください。',
],
  'ko': ['자막', '오디오 스튜디오', '재생 속도', '취침 타이머', '타이머 끄기', 'A-B 반복: A 설정', 'A-B 반복: B 설정',
    'A-B 반복: 해제', '자녀 보호 잠금', '미디어 정보', '화면 속 화면', '자막 켜짐', '자막 꺼짐', '이 동영상을 재생할 수 없습니다',
    '화면 확대됨', '원래 크기', '취침 타이머: 일시정지', '분', '검색', '동영상 접근 허용',
    '동영상을 찾을 수 없습니다', '동영상 {n}개', '저장소',
    '보안', '새 복구 키', '현재 복구 키를 교체합니다. 이전 키는 더 이상 작동하지 않습니다.', 'PIN 변경', '보관함을 보호하는 PIN을 변경합니다.', '개인정보 처리방침', 'ZEB Player의 데이터 처리 방식', '앱 잠금', 'ZEB Player를 다시 열 때 보관함 PIN 또는 생체 인증을 요구합니다.', '생체 인증으로 보관함 열기', '기기에 등록된 생체 인증을 사용합니다. PIN도 계속 사용할 수 있습니다.', '플레이어', '스와이프하여 탐색', '왼쪽 스와이프로 밝기 조절', '오른쪽 스와이프로 볼륨 조절', '두 번 탭: 10초 뒤로 / 앞으로', '핀치하여 확대', '앱을 나갈 때 화면 속 화면', '백그라운드에서 계속 재생', '자막 (로컬 파일만)', '자막이 있으면 표시', '글자 뒤 어두운 배경', '글자 크기', '재생', '재생은 자동입니다', 'ZEB가 각 동영상에 가장 좋은 재생 방식을 선택하고 기억합니다.', '초기화', '볼륨 부스트', '보관함에 숨기기', '동영상을 비공개 보관함에 숨겼습니다.', '비공개 보관함', '숨긴 동영상이 아직 없습니다', '갤러리로 복원', '암호화된 백업 만들기', '폴더에서 백업 복원', '복구 문구 만들기 / 교체', '백업에서 키 복구', 'ZEB Player가 잠겨 있습니다', '잠금 해제', '이 동영상을 숨길 수 없습니다.', '계속하려면 보관함 PIN 또는 사용 중인 생체 인증으로 잠금을 해제하세요.',
],
  'it': ['Sottotitoli', 'Studio audio', 'Velocità', 'Timer di spegnimento', 'Timer disattivato', 'Ripeti A-B: imposta A', 'Ripeti A-B: imposta B',
    'Ripeti A-B: cancella', 'Blocco bambini', 'Info sul file', 'Picture-in-picture', 'Sottotitoli attivi', 'Sottotitoli disattivati', 'Impossibile riprodurre questo video',
    'Schermo ingrandito', 'Dimensione originale', 'Timer: in pausa', 'min', 'Cerca', 'Consenti accesso ai video',
    'Nessun video trovato', '{n} video', 'Archiviazione',
    'Sicurezza', 'Nuova chiave di recupero', 'Sostituisci la chiave di recupero attuale. La vecchia smetterà di funzionare.', 'Cambia PIN', 'Aggiorna il PIN che protegge la tua Cassaforte.', 'Informativa sulla privacy', 'Come ZEB Player tratta i tuoi dati', 'Blocco app', 'Richiedi il PIN della Cassaforte o la biometria alla riapertura di ZEB Player.', 'Sblocco biometrico della Cassaforte', 'Usa una biometria registrata sul dispositivo; il PIN resta disponibile.', 'Lettore', 'Scorri per spostarti', 'Scorri a sinistra per la luminosità', 'Scorri a destra per il volume', 'Doppio tocco: 10 secondi indietro / avanti', 'Pizzica per ingrandire', 'Picture-in-picture all’uscita dall’app', 'Continua la riproduzione in background', 'Sottotitoli (solo file locali)', 'Mostra i sottotitoli se disponibili', 'Sfondo scuro dietro il testo', 'Dimensione del testo', 'Riproduzione', 'La riproduzione è automatica', 'ZEB sceglie e ricorda il modo migliore per riprodurre ogni video.', 'Reimposta', 'Potenziamento del volume', 'Nascondi nella Cassaforte', 'Video nascosto nella Cassaforte privata.', 'Cassaforte privata', 'Ancora nessun video nascosto', 'Ripristina nella galleria', 'Crea backup cifrato', 'Ripristina backup da cartella', 'Crea / rinnova la frase di recupero', 'Recupera le chiavi dal backup', 'ZEB Player è bloccato', 'Sblocca', 'Impossibile nascondere questo video.', 'Sblocca con il PIN della Cassaforte o la biometria attiva per continuare.',
],
};

/// Text used by the player and the library.
class UiStrings {
  UiStrings(this.locale);
  final Locale locale;

  static UiStrings of(BuildContext context) =>
      UiStrings(Localizations.maybeLocaleOf(context) ?? const Locale('en'));

  /// Codes that have their own player/library text (the rest show English).
  static Set<String> get translatedCodes => {'en', ..._tr.keys};

  String _t(String key) {
    final i = kUiKeys.indexOf(key);
    if (i < 0) return key;
    final v = _tr[locale.languageCode];
    return (v != null && i < v.length) ? v[i] : _en[i];
  }

  String get subtitles => _t('subtitles');
  String get audioStudio => _t('audioStudio');
  String get speed => _t('speed');
  String get sleepTimer => _t('sleepTimer');
  String get timerOff => _t('timerOff');
  String get abSetA => _t('abSetA');
  String get abSetB => _t('abSetB');
  String get abClear => _t('abClear');
  String get childLock => _t('childLock');
  String get mediaInfo => _t('mediaInfo');
  String get pip => _t('pip');
  String get subsOn => _t('subsOn');
  String get subsOff => _t('subsOff');
  String get cannotPlay => _t('cannotPlay');
  String get enlarged => _t('enlarged');
  String get original => _t('original');
  String get sleepPaused => _t('sleepPaused');
  String get minShort => _t('minShort');
  String get search => _t('search');
  String get allowAccess => _t('allowAccess');
  String get noVideos => _t('noVideos');
  String get storage => _t('sdAndStorage');
  String get sec => _t('sec');
  String get newRecKey => _t('newRecKey');
  String get newRecKeySub => _t('newRecKeySub');
  String get changePin => _t('changePin');
  String get changePinSub => _t('changePinSub');
  String get privacy => _t('privacy');
  String get privacySub => _t('privacySub');
  String get appLock => _t('appLock');
  String get appLockSub => _t('appLockSub');
  String get bioUnlock => _t('bioUnlock');
  String get bioUnlockSub => _t('bioUnlockSub');
  String get playerH => _t('playerH');
  String get swipeSeek => _t('swipeSeek');
  String get swipeBright => _t('swipeBright');
  String get swipeVol => _t('swipeVol');
  String get dtap => _t('dtap');
  String get pinch => _t('pinch');
  String get autoPip => _t('autoPip');
  String get bgPlay => _t('bgPlay');
  String get subsH => _t('subsH');
  String get showSubs => _t('showSubs');
  String get subBg => _t('subBg');
  String get textSize => _t('textSize');
  String get playbackH => _t('playbackH');
  String get playbackAuto => _t('playbackAuto');
  String get playbackAutoSub => _t('playbackAutoSub');
  String get resetB => _t('resetB');
  String get volBoost => _t('volBoost');
  String get hideVault => _t('hideVault');
  String get hiddenOk => _t('hiddenOk');
  String get privateVault => _t('privateVault');
  String get noHidden => _t('noHidden');
  String get restoreGallery => _t('restoreGallery');
  String get vbackup => _t('vbackup');
  String get vrestore => _t('vrestore');
  String get vrecovery => _t('vrecovery');
  String get vkeys => _t('vkeys');
  String get appLocked => _t('appLocked');
  String get unlockB => _t('unlockB');
  String get hideFailed => _t('hideFailed');
  String get appLockedSub => _t('appLockedSub');
  String videosCount(int n) => _t('videosCount').replaceAll('{n}', '$n');
}
