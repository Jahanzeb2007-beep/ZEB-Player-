import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Flutter's built-in widget texts (dialog buttons, date pickers, copy/paste menu) cover
/// fewer languages than ZEB Player offers. For a language Flutter does not know, these
/// wrappers load the English texts instead of crashing; ZEB's own screens still use the
/// user's language, and the layout direction is set separately (see ZebApp.builder).
class _Fallback<T> extends LocalizationsDelegate<T> {
  const _Fallback(this.inner);
  final LocalizationsDelegate<T> inner;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<T> load(Locale locale) {
    if (inner.isSupported(locale)) return inner.load(locale);
    return inner.load(const Locale('en'));
  }

  @override
  bool shouldReload(covariant _Fallback<T> old) => false;
}

final List<LocalizationsDelegate<dynamic>> kFlutterFallbackDelegates = <LocalizationsDelegate<dynamic>>[
  const _Fallback<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
  const _Fallback<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
  const _Fallback<CupertinoLocalizations>(GlobalCupertinoLocalizations.delegate),
];

/// Used by tests and the app builder.
@visibleForTesting
bool flutterKnowsLocale(Locale l) => GlobalMaterialLocalizations.delegate.isSupported(l);
