import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Lightweight built-in translations (English, Urdu, Hindi).
/// Works fully offline. New strings are added to [_values] in each language.
class AppStrings {
  AppStrings(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
    Locale('hi'),
  ];

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ??
      AppStrings(const Locale('en'));

  String _t(String key) =>
      _values[locale.languageCode]?[key] ?? _values['en']![key] ?? key;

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
    },
  };
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const ['en', 'ur', 'hi'].contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings(locale));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
