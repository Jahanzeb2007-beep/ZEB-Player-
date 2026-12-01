import 'language_profile.dart';

/// 9. Urdu and Punjabi - Pakistan, Indian Punjab and the Punjabi community abroad.
/// Punjabi films often have loud music and a quiet voice, so they use the relaxed limits.
const List<LanguageProfile> profilesUrduPunjabi = <LanguageProfile>[
  LanguageProfile(
    code: 'ur',
    name: 'Urdu',
    hints: <String>['urdu', 'اردو'],
    wholeWord: <String>['urd'],
  ),
  LanguageProfile(
    code: 'pa',
    name: 'Punjabi',
    hints: <String>[
      'punjabi', 'panjabi', 'punjab', 'panjab', 'pollywood',
      'ਪੰਜਾਬੀ', 'پنجابی',
    ],
    wholeWord: <String>[],
    relaxed: true,
  ),
];
