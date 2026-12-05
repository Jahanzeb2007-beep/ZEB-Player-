import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'languages.dart';
import 'translations_extra.dart';

/// Lightweight built-in translations. Works fully offline: nothing is
/// downloaded, no XML/JSON parsing at startup, just a map already compiled
/// into the app. New strings are added to [_values] in each language.
class AppStrings {
  AppStrings(this.locale);

  final Locale locale;

  /// All 96 languages offered to the user (see languages.dart).
  static final List<Locale> supportedLocales = [
    for (final l in kLanguages) Locale(l.code),
  ];

  /// Right-to-left languages. The whole app layout is mirrored for these.
  static final Set<String> rtlLanguageCodes = {
    for (final l in kLanguages)
      if (l.rtl) l.code,
  };

  /// Display name shown on the language picker, written in each language's own script.
  static final Map<String, String> nativeNames = {
    for (final l in kLanguages) l.code: l.nativeName,
  };

  /// Languages that have translated interface text (the rest show English text but
  /// already get the right layout direction).
  static Set<String> get translatedCodes => {
    ..._values.keys,
    ...kExtraTranslations.keys,
  };

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ??
      AppStrings(const Locale('en'));

  String _t(String key) =>
      _values[locale.languageCode]?[key] ??
      kExtraTranslations[locale.languageCode]?[key] ??
      _values['en']![key] ??
      kExtraTranslations['en']?[key] ??
      key;

  String get tagline => _t('tagline');
  String get library => _t('library');
  String get network => _t('network');
  String get settings => _t('settings');
  String get comingSoon => _t('comingSoon');
  String get appearance => _t('appearance');
  String get theme => _t('theme');
  String get themeSystem => _t('themeSystem');
  String get themeLight => _t('themeLight');
  String get themeDark => _t('themeDark');
  String get language => _t('language');
  String get languageSystem => _t('languageSystem');
  String get chooseLanguage => _t('chooseLanguage');
  String get continueLabel => _t('continueLabel');
  String get searchLanguage => _t('searchLanguage');
  String get noLanguageFound => _t('noLanguageFound');

  static const Map<String, Map<String, String>> _values = {
    'en': {
      'tagline': 'Play everything. Privately.',
      'library': 'Library',
      'network': 'Network',
      'settings': 'Settings',
      'comingSoon': 'This section arrives in the next build stages.',
      'appearance': 'Appearance',
      'theme': 'Theme',
      'themeSystem': 'System default',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'language': 'Language',
      'languageSystem': 'System default',
      'chooseLanguage': 'Choose your language',
      'continueLabel': 'Continue',
    },
    'ur': {
      'tagline': 'سب کچھ چلائیں، پرائیویسی کے ساتھ',
      'library': 'لائبریری',
      'network': 'نیٹ ورک',
      'settings': 'سیٹنگز',
      'comingSoon': 'یہ حصہ اگلے مراحل میں شامل ہوگا۔',
      'appearance': 'ظاہری شکل',
      'theme': 'تھیم',
      'themeSystem': 'سسٹم کے مطابق',
      'themeLight': 'لائٹ',
      'themeDark': 'ڈارک',
      'language': 'زبان',
      'languageSystem': 'سسٹم کے مطابق',
      'chooseLanguage': 'اپنی زبان منتخب کریں',
      'continueLabel': 'جاری رکھیں',
    },
    'hi': {
      'tagline': 'सब कुछ चलाएँ, निजता के साथ',
      'library': 'लाइब्रेरी',
      'network': 'नेटवर्क',
      'settings': 'सेटिंग्स',
      'comingSoon': 'यह हिस्सा अगले चरणों में जुड़ेगा।',
      'appearance': 'दिखावट',
      'theme': 'थीम',
      'themeSystem': 'सिस्टम के अनुसार',
      'themeLight': 'लाइट',
      'themeDark': 'डार्क',
      'language': 'भाषा',
      'languageSystem': 'सिस्टम के अनुसार',
      'chooseLanguage': 'अपनी भाषा चुनें',
      'continueLabel': 'जारी रखें',
    },
    'ar': {
      'tagline': 'شغّل كل شيء، بخصوصية تامة',
      'library': 'المكتبة',
      'network': 'الشبكة',
      'settings': 'الإعدادات',
      'comingSoon': 'سيتم إضافة هذا القسم في المراحل القادمة.',
      'appearance': 'المظهر',
      'theme': 'النمط',
      'themeSystem': 'افتراضي النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'language': 'اللغة',
      'languageSystem': 'افتراضي النظام',
      'chooseLanguage': 'اختر لغتك',
      'continueLabel': 'متابعة',
    },
    'fa': {
      'tagline': 'همه‌چیز را پخش کنید، با حریم خصوصی',
      'library': 'کتابخانه',
      'network': 'شبکه',
      'settings': 'تنظیمات',
      'comingSoon': 'این بخش در مراحل بعدی اضافه می‌شود.',
      'appearance': 'ظاهر',
      'theme': 'پوسته',
      'themeSystem': 'پیش‌فرض سیستم',
      'themeLight': 'روشن',
      'themeDark': 'تیره',
      'language': 'زبان',
      'languageSystem': 'پیش‌فرض سیستم',
      'chooseLanguage': 'زبان خود را انتخاب کنید',
      'continueLabel': 'ادامه',
    },
    'ps': {
      'tagline': 'هرڅه وغږوئ، په محرميت سره',
      'library': 'کتابتون',
      'network': 'شبکه',
      'settings': 'ترتیبات',
      'comingSoon': 'دا برخه به په راتلونکو مرحلو کې اضافه شي.',
      'appearance': 'ظاهري بڼه',
      'theme': 'موضوع',
      'themeSystem': 'د سیسټم ډیفالټ',
      'themeLight': 'روښانه',
      'themeDark': 'تیاره',
      'language': 'ژبه',
      'languageSystem': 'د سیسټم ډیفالټ',
      'chooseLanguage': 'خپله ژبه وټاکئ',
      'continueLabel': 'ادامه ورکړئ',
    },
    'pa': {
      'tagline': 'ਸਭ ਕੁਝ ਚਲਾਓ, ਪਰਦੇਦਾਰੀ ਨਾਲ',
      'library': 'ਲਾਇਬ੍ਰੇਰੀ',
      'network': 'ਨੈੱਟਵਰਕ',
      'settings': 'ਸੈਟਿੰਗਾਂ',
      'comingSoon': 'ਇਹ ਹਿੱਸਾ ਅਗਲੇ ਪੜਾਵਾਂ ਵਿੱਚ ਸ਼ਾਮਲ ਹੋਵੇਗਾ।',
      'appearance': 'ਦਿੱਖ',
      'theme': 'ਥੀਮ',
      'themeSystem': 'ਸਿਸਟਮ ਮੂਲ',
      'themeLight': 'ਹਲਕਾ',
      'themeDark': 'ਗੂੜ੍ਹਾ',
      'language': 'ਭਾਸ਼ਾ',
      'languageSystem': 'ਸਿਸਟਮ ਮੂਲ',
      'chooseLanguage': 'ਆਪਣੀ ਭਾਸ਼ਾ ਚੁਣੋ',
      'continueLabel': 'ਜਾਰੀ ਰੱਖੋ',
    },
    'bn': {
      'tagline': 'সবকিছু চালান, গোপনীয়তার সাথে',
      'library': 'লাইব্রেরি',
      'network': 'নেটওয়ার্ক',
      'settings': 'সেটিংস',
      'comingSoon': 'এই অংশটি পরবর্তী ধাপে যুক্ত হবে।',
      'appearance': 'চেহারা',
      'theme': 'থিম',
      'themeSystem': 'সিস্টেম ডিফল্ট',
      'themeLight': 'হালকা',
      'themeDark': 'গাঢ়',
      'language': 'ভাষা',
      'languageSystem': 'সিস্টেম ডিফল্ট',
      'chooseLanguage': 'আপনার ভাষা বেছে নিন',
      'continueLabel': 'চালিয়ে যান',
    },
    'sd': {
      'tagline': 'سڀ ڪجهه هلايو، رازداري سان',
      'library': 'لائبريري',
      'network': 'نيٽ ورڪ',
      'settings': 'سيٽنگون',
      'comingSoon': 'هي حصو ايندڙ مرحلن ۾ شامل ٿيندو.',
      'appearance': 'ظاهري شڪل',
      'theme': 'ٿيم',
      'themeSystem': 'سسٽم ڊفالٽ',
      'themeLight': 'هلڪو',
      'themeDark': 'تاريڪ',
      'language': 'ٻولي',
      'languageSystem': 'سسٽم ڊفالٽ',
      'chooseLanguage': 'پنهنجي ٻولي چونڊيو',
      'continueLabel': 'جاري رکو',
    },
  };
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppStrings.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings(locale));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
