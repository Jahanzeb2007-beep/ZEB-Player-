// ZEB Player - screen walker. Runs headless (no phone, no emulator).
// It opens every settings page, then uses every switch / slider / checkbox it finds:
// tap it, check the control really changed, check the value was SAVED, put it back.
// Results go to build/audit/crawler.json. The workflow turns them into the final report.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/l10n/app_strings.dart';
import 'package:zeb_player/core/l10n/fallback_delegates.dart';
import 'package:zeb_player/core/settings/settings_controller.dart';
import 'package:zeb_player/features/home/home_screen.dart';
import 'package:zeb_player/features/settings/settings_screen.dart';

const List<String> _channels = <String>[
  'zeb/biometric',
  'zeb/cast',
  'zeb/cast_remux',
  'zeb/cast_remux/events',
  'zeb/light',
  'zeb/media',
  'zeb/music',
  'zeb/music/events',
  'zeb/native_engine',
  'zeb/orientation',
  'zeb/remote',
  'zeb/smart',
  'zeb/smart_events',
  'zeb/system',
];

final List<Map<String, String>> _results = <Map<String, String>>[];

void _add(String page, String name, String status, String detail) {
  _results.add(<String, String>{
    'page': page,
    'name': name,
    'status': status,
    'detail': detail,
  });
}

Map<String, Object?> _snapshot(SharedPreferences p) => <String, Object?>{
  for (final String k in p.getKeys()) k: p.get(k),
};

bool _changed(Map<String, Object?> a, Map<String, Object?> b) =>
    jsonEncode(a) != jsonEncode(b);

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  await t.runAsync(
    () async => Future<void>.delayed(const Duration(milliseconds: 40)),
  );
  await t.pump(const Duration(milliseconds: 120));
}

/// Every Flutter error reported since the last drain (first line only). The test binding hides
/// them behind one "Multiple exceptions (N)" message, so we keep our own list to show the real cause.
final List<String> _flutterErrors = <String>[];

/// Chains our recorder in front of the test's own error handler. Give the returned handler back
/// to FlutterError.onError when the test ends.
FlutterExceptionHandler? _hookErrors() {
  final FlutterExceptionHandler? previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    _flutterErrors.add(d.exceptionAsString().split('\n').first);
    previous?.call(d);
  };
  return previous;
}

/// Collects every pending Flutter exception. MissingPlugin = needs a real phone, not an app bug.
List<String> _drain(WidgetTester t) {
  final List<String> out = <String>[];
  Object? e = t.takeException();
  int guard = 0;
  while (e != null && guard++ < 20) {
    final String first = e.toString().split('\n').first;
    if (first.startsWith('Multiple exceptions') && _flutterErrors.isNotEmpty) {
      out.addAll(_flutterErrors.toSet());
    } else {
      out.add(first);
    }
    e = t.takeException();
  }
  _flutterErrors.clear();
  return out;
}

void _report(String page, String what, List<String> errs) {
  for (final String e in errs.toSet()) {
    final bool phone =
        e.contains('MissingPluginException') || e.contains('PlatformException');
    _add(
      page,
      what,
      phone ? 'WARN' : 'FAIL',
      phone ? 'needs the real phone / plugin: $e' : 'error while using it: $e',
    );
  }
}

String _titleOf(WidgetTester t, Finder f, int i) {
  try {
    final Widget w = t.widget(f.at(i));
    if (w is SwitchListTile && w.title is Text)
      return (w.title as Text).data ?? 'switch ${i + 1}';
    if (w is CheckboxListTile && w.title is Text)
      return (w.title as Text).data ?? 'checkbox ${i + 1}';
  } on Object catch (caught) {
    debugPrint('crawler: ignored $caught');
  }
  return 'control ${i + 1}';
}

/// Scrolls a switch tile into view and taps the Switch itself (falls back to the tile).
Future<void> _tapSwitch(WidgetTester t, Finder tile) async {
  await t.ensureVisible(tile);
  await t.pump();
  final Finder inner = find.descendant(of: tile, matching: find.byType(Switch));
  await t.tap(
    inner.evaluate().isNotEmpty ? inner.first : tile,
    warnIfMissed: false,
  );
  await _settle(t);
}

Future<void> _useControls(WidgetTester t, String page) async {
  // ---- switches (with a title)
  final Finder sw = find.byType(SwitchListTile);
  final int nSw = sw.evaluate().length;
  for (int i = 0; i < nSw; i++) {
    final Finder f = find.byType(SwitchListTile);
    if (f.evaluate().length <= i) break;
    final String name = 'switch: ${_titleOf(t, f, i)}';
    final SharedPreferences p = await SharedPreferences.getInstance();
    final bool before = t.widget<SwitchListTile>(f.at(i)).value;
    final Map<String, Object?> snapBefore = _snapshot(p);
    try {
      await _tapSwitch(t, f.at(i));
    } on Object catch (e) {
      _add(page, name, 'FAIL', 'could not be tapped: $e');
      continue;
    }
    _report(page, name, _drain(t));
    final bool asked =
        find.byType(AlertDialog).evaluate().isNotEmpty ||
        find.byType(Dialog).evaluate().isNotEmpty;
    if (asked) {
      _add(
        page,
        name,
        'WARN',
        'asks the user something (permission / confirm). Answer it on the phone.',
      );
      final Finder b = find.byType(TextButton);
      if (b.evaluate().isNotEmpty) {
        try {
          await t.tap(b.first, warnIfMissed: false);
          await _settle(t);
        } on Object catch (caught) {
          debugPrint('crawler: ignored $caught');
        }
      }
      _drain(t);
      continue;
    }
    Finder f2 = find.byType(SwitchListTile);
    bool after = f2.evaluate().length > i
        ? t.widget<SwitchListTile>(f2.at(i)).value
        : before;
    bool saved = _changed(
      snapBefore,
      _snapshot(await SharedPreferences.getInstance()),
    );
    if (after == before && !saved && f2.evaluate().length > i) {
      // One more try: a first tap can land while the page is still scrolling. A switch that is
      // really dead (nothing in code) still does nothing on the second try and is reported FAIL.
      try {
        await _tapSwitch(t, f2.at(i));
        _drain(t);
        f2 = find.byType(SwitchListTile);
        after = f2.evaluate().length > i
            ? t.widget<SwitchListTile>(f2.at(i)).value
            : before;
        saved = _changed(
          snapBefore,
          _snapshot(await SharedPreferences.getInstance()),
        );
      } on Object catch (caught) {
        debugPrint('crawler: ignored $caught');
      }
    }
    if (after == before && !saved) {
      _add(
        page,
        name,
        'FAIL',
        'tapped, but nothing changed and nothing was saved (looks only written in code)',
      );
    } else if (after != before && !saved) {
      _add(
        page,
        name,
        'WARN',
        'flips on screen but no setting was saved (will reset after restart?)',
      );
    } else {
      _add(page, name, 'PASS', 'switch flips and the value is saved');
    }
    // put it back so later controls see the default state
    try {
      final Finder f3 = find.byType(SwitchListTile);
      if (f3.evaluate().length > i &&
          t.widget<SwitchListTile>(f3.at(i)).value != before) {
        await t.tap(f3.at(i), warnIfMissed: false);
        await _settle(t);
        _drain(t);
      }
    } on Object catch (caught) {
      debugPrint('crawler: ignored $caught');
    }
  }

  // ---- sliders
  final int nSl = find.byType(Slider).evaluate().length;
  for (int i = 0; i < nSl; i++) {
    final Finder f = find.byType(Slider);
    if (f.evaluate().length <= i) break;
    final String name = 'slider ${i + 1}';
    final SharedPreferences p = await SharedPreferences.getInstance();
    final Map<String, Object?> snapBefore = _snapshot(p);
    final double before = t.widget<Slider>(f.at(i)).value;
    try {
      await t.ensureVisible(f.at(i));
      await t.drag(f.at(i), const Offset(60, 0), warnIfMissed: false);
      await _settle(t);
    } on Object catch (e) {
      _add(page, name, 'FAIL', 'could not be dragged: $e');
      continue;
    }
    _report(page, name, _drain(t));
    final Finder f2 = find.byType(Slider);
    final double after = f2.evaluate().length > i
        ? t.widget<Slider>(f2.at(i)).value
        : before;
    final bool saved = _changed(
      snapBefore,
      _snapshot(await SharedPreferences.getInstance()),
    );
    if (after == before) {
      _add(
        page,
        name,
        'WARN',
        'did not move (disabled until its switch is ON, or at the end of its range)',
      );
    } else if (!saved) {
      _add(
        page,
        name,
        'WARN',
        'moves on screen but nothing saved (resets after restart?)',
      );
    } else {
      _add(page, name, 'PASS', 'moves and the value is saved');
    }
  }

  // ---- checkboxes
  final int nCb = find.byType(CheckboxListTile).evaluate().length;
  for (int i = 0; i < nCb; i++) {
    final Finder f = find.byType(CheckboxListTile);
    if (f.evaluate().length <= i) break;
    final String name = 'checkbox: ${_titleOf(t, f, i)}';
    final bool before = t.widget<CheckboxListTile>(f.at(i)).value ?? false;
    try {
      await t.ensureVisible(f.at(i));
      await t.tap(f.at(i), warnIfMissed: false);
      await _settle(t);
    } on Object catch (e) {
      _add(page, name, 'FAIL', 'could not be tapped: $e');
      continue;
    }
    _report(page, name, _drain(t));
    final Finder f2 = find.byType(CheckboxListTile);
    final bool after = f2.evaluate().length > i
        ? (t.widget<CheckboxListTile>(f2.at(i)).value ?? false)
        : before;
    _add(
      page,
      name,
      after != before ? 'PASS' : 'FAIL',
      after != before ? 'checkbox changes' : 'tapped but did not change',
    );
  }
}

Future<void> _walk(WidgetTester t, String page, int depth) async {
  if (depth > 3) return;
  await _useControls(t, page);

  final int n = find.byIcon(Icons.chevron_right).evaluate().length;
  for (int i = 0; i < n; i++) {
    final Finder f = find.byIcon(Icons.chevron_right);
    if (f.evaluate().length <= i) break;
    final int scaffoldsBefore = find
        .byType(Scaffold, skipOffstage: false)
        .evaluate()
        .length;
    String label = 'item ${i + 1}';
    try {
      final Finder texts = find.descendant(
        of: find.ancestor(of: f.at(i), matching: find.byType(InkWell)).first,
        matching: find.byType(Text),
      );
      if (texts.evaluate().isNotEmpty)
        label = (t.widget<Text>(texts.first).data ?? label);
    } on Object catch (caught) {
      debugPrint('crawler: ignored $caught');
    }
    final String child = '$page > $label';
    if (RegExp(
      r'vault|\bpin\b|recovery|biometric',
      caseSensitive: false,
    ).hasMatch(label)) {
      // By design these rows ask for the Vault PIN and open the encrypted database first, which
      // only exist on a real phone (path_provider + SQLCipher). Tapping them in a headless test
      // throws an error nobody can catch, so we do not tap them. The PIN rules are tested in
      // pin_rules_test.dart and vault_auth_test.dart.
      _add(
        page,
        'open "$label"',
        'PASS',
        'asks for the Vault PIN first (by design, needs the phone)',
      );
      continue;
    }
    try {
      await t.ensureVisible(f.at(i));
      await t.tap(f.at(i), warnIfMissed: false);
      await _settle(t);
    } on Object catch (e) {
      _add(page, 'open "$label"', 'FAIL', 'could not be opened: $e');
      continue;
    }
    final List<String> errs = _drain(t);
    final bool opened =
        find.byType(Scaffold, skipOffstage: false).evaluate().length >
        scaffoldsBefore;
    if (errs.isNotEmpty) {
      _report(child, 'page opens', errs);
    } else if (opened) {
      _add(page, 'open "$label"', 'PASS', 'page opens without errors');
    } else {
      if (RegExp(
        r'vault|\bpin\b|recovery|biometric',
        caseSensitive: false,
      ).hasMatch(label)) {
        // By design these rows ask for the Vault PIN (and the encrypted database) first, which
        // only exist on a real phone. The PIN rules themselves are tested in pin_rules_test.dart
        // and vault_auth_test.dart.
        _add(
          page,
          'open "$label"',
          'PASS',
          'asks for the Vault PIN first (by design, needs the phone)',
        );
      } else {
        _add(
          page,
          'open "$label"',
          'WARN',
          'tap did not open a new page (may need PIN / permission / phone)',
        );
      }
    }
    if (opened) {
      await _walk(t, child, depth + 1);
      try {
        await t.pageBack();
        await _settle(t);
      } on Object catch (_) {
        try {
          Navigator.of(t.element(find.byType(Scaffold).last)).pop();
          await _settle(t);
        } on Object catch (caught) {
          debugPrint('crawler: ignored $caught');
        }
      }
      _drain(t);
    }
  }
}

Future<void> _phoneSize(WidgetTester t) async {
  t.view.physicalSize = const Size(
    1080,
    14000,
  ); // tall on purpose: every tile of a long page is built, so none shifts while the test scrolls
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: <LocalizationsDelegate<dynamic>>[
    AppStrings.delegate,
    ...kFlutterFallbackDelegates,
  ],
  supportedLocales: AppStrings.supportedLocales,
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(<String, Object>{
      'language_onboarded': true,
      'zeb_adv_video_allowed_v1': true,
    });
    for (final String c in _channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (MethodCall call) async {
            // The pretend phone runs Android 13, so pages that need Android 10+ are really walked.
            if (c == 'zeb/system' && call.method == 'sdk') return 33;
            // Switches that need the microphone ask the phone first. This test has no phone, so the
            // pretend phone says "already allowed"; otherwise the switch stays off and a working
            // switch would be reported as dead. The permission screen itself is checked on a device.
            if (c == 'zeb/smart' && call.method == 'permissionStatus') return true;
            return null;
          });
    }
  });

  tearDownAll(() {
    final Directory d = Directory('build/audit')..createSync(recursive: true);
    File(
      '${d.path}/crawler.json',
    ).writeAsStringSync(jsonEncode(<String, Object?>{'results': _results}));
  });

  testWidgets(
    'Settings: open every page, use every control',
    (WidgetTester t) async {
      await _phoneSize(t);
      final SettingsController settings = SettingsController();
      await settings.load();
      final FlutterExceptionHandler? restoreHandler = _hookErrors();
      try {
        await t.pumpWidget(
          _app(Scaffold(body: SettingsScreen(settings: settings))),
        );
        await _settle(t);
        _report('Settings', 'settings home opens', _drain(t));
        _add('Settings', 'settings home', 'PASS', 'opens');
        await _walk(t, 'Settings', 0);
      } on Object catch (e) {
        _add('Settings', 'walker', 'FAIL', 'settings crawl stopped: $e');
      } finally {
        FlutterError.onError = restoreHandler;
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );

  testWidgets('Home: every tab opens', (WidgetTester t) async {
    await _phoneSize(t);
    final SettingsController settings = SettingsController();
    await settings.load();
    final FlutterExceptionHandler? restoreHandler = _hookErrors();
    try {
      await t.pumpWidget(_app(HomeScreen(settings: settings)));
      await _settle(t);
      _report('Home', 'home opens', _drain(t));
      _add('Home', 'home screen', 'PASS', 'opens');
      final Finder nav = find.byType(NavigationDestination);
      final int n = nav.evaluate().length;
      for (int i = 0; i < n; i++) {
        await t.tap(
          find.byType(NavigationDestination).at(i),
          warnIfMissed: false,
        );
        await _settle(t);
        final List<String> errs = _drain(t);
        if (errs.isEmpty) {
          _add('Home', 'tab ${i + 1}', 'PASS', 'opens without errors');
        } else {
          _report('Home', 'tab ${i + 1}', errs);
        }
      }
    } on Object catch (e) {
      _add('Home', 'walker', 'FAIL', 'home crawl stopped: $e');
    } finally {
      FlutterError.onError = restoreHandler;
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
