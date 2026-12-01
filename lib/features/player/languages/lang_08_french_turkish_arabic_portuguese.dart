import 'language_profile.dart';

/// 8. French, Turkish, Arabic and Portuguese (Brazil) - films and series.
const List<LanguageProfile> profilesFrenchTurkishArabicPortuguese = <LanguageProfile>[
  LanguageProfile(
    code: 'fr',
    name: 'French',
    hints: <String>['french', 'francais', 'français', 'فرانسیسی'],
    wholeWord: <String>['fra', 'vf'],
  ),
  LanguageProfile(
    code: 'tr',
    name: 'Turkish',
    hints: <String>['turkish', 'turkce', 'türkçe', 'dizi', 'ترکی'],
  ),
  LanguageProfile(
    code: 'ar',
    name: 'Arabic',
    hints: <String>['arabic', 'العربية', 'عربی', 'عربي', 'عربى'],
  ),
  LanguageProfile(
    code: 'pt',
    name: 'Portuguese',
    hints: <String>['portuguese', 'portugues', 'português', 'brazilian', 'پرتگالی'],
    wholeWord: <String>['ptbr'],
  ),
];
