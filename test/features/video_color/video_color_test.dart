import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/video_color/video_color_profile_store.dart';
import 'package:zeb_player/features/video_color/video_color_settings.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('VideoColorSettings', () {
    test('everything is off / untouched by default', () {
      const s = VideoColorSettings();
      expect(s.enabled, isFalse);
      expect(s.gamma, 1.0);
      expect(s.temperature, 6500.0);
    });

    test('warm temperature shifts red up and blue down', () {
      final f = const VideoColorSettings(
        enabled: true,
        temperature: 2500,
      ).mpvFilter;
      expect(
        f,
        'lavfi=[eq=gamma=1.000,colorbalance=rs=0.160:gs=0.025:bs=-0.160]',
      );
    });

    test('cool temperature shifts red down and blue up', () {
      final f = const VideoColorSettings(
        enabled: true,
        temperature: 7500,
      ).mpvFilter;
      expect(f, contains('rs=-0.040'));
      expect(f, contains('bs=0.040'));
    });

    test('gamma in the filter stays inside 0.50 - 2.00', () {
      expect(
        const VideoColorSettings(gamma: 5.0).mpvFilter,
        contains('eq=gamma=2.000'),
      );
      expect(
        const VideoColorSettings(gamma: 0.1).mpvFilter,
        contains('eq=gamma=0.500'),
      );
    });

    test('fromJson ignores things that are not a map', () {
      final s = VideoColorSettings.fromJson('garbage');
      expect(s.enabled, isFalse);
      expect(s.gamma, 1.0);
      expect(s.temperature, 6500.0);
    });

    test('fromJson clamps out-of-range numbers', () {
      final s = VideoColorSettings.fromJson(<String, Object>{
        'enabled': true,
        'gamma': 9,
        'temperature': 100,
      });
      expect(s.enabled, isTrue);
      expect(s.gamma, 2.0);
      expect(s.temperature, 2500.0);
    });

    test('enabled is only true for a real true', () {
      expect(
        VideoColorSettings.fromJson(<String, Object>{'enabled': 'yes'}).enabled,
        isFalse,
      );
    });

    test('encode and fromJson round-trip', () {
      const s = VideoColorSettings(
        enabled: true,
        gamma: 1.25,
        temperature: 5000,
      );
      final back = VideoColorSettings.fromJson(jsonDecode(s.encode()));
      expect(back.enabled, isTrue);
      expect(back.gamma, 1.25);
      expect(back.temperature, 5000.0);
    });

    test('copyWith changes only what is given', () {
      const s = VideoColorSettings(
        enabled: true,
        gamma: 1.5,
        temperature: 5000,
      );
      final c = s.copyWith(gamma: 0.8);
      expect(c.enabled, isTrue);
      expect(c.gamma, 0.8);
      expect(c.temperature, 5000.0);
    });
  });

  group('VideoColorProfileStore', () {
    test('a video with no saved profile gets the defaults', () async {
      final s = await VideoColorProfileStore.load('file:///none.mp4');
      expect(s.enabled, isFalse);
      expect(s.gamma, 1.0);
    });

    test('save then load returns the same profile', () async {
      await VideoColorProfileStore.save(
        'file:///a.mp4',
        const VideoColorSettings(enabled: true, gamma: 1.5, temperature: 5000),
      );
      final s = await VideoColorProfileStore.load('file:///a.mp4');
      expect(s.enabled, isTrue);
      expect(s.gamma, 1.5);
      expect(s.temperature, 5000.0);
    });

    test('every video keeps its own profile', () async {
      await VideoColorProfileStore.save(
        'a',
        const VideoColorSettings(enabled: true, gamma: 1.2),
      );
      await VideoColorProfileStore.save(
        'b',
        const VideoColorSettings(enabled: true, gamma: 0.7),
      );
      expect((await VideoColorProfileStore.load('a')).gamma, 1.2);
      expect((await VideoColorProfileStore.load('b')).gamma, 0.7);
    });

    test('clear removes only that video', () async {
      await VideoColorProfileStore.save(
        'a',
        const VideoColorSettings(enabled: true),
      );
      await VideoColorProfileStore.save(
        'b',
        const VideoColorSettings(enabled: true),
      );
      await VideoColorProfileStore.clear('a');
      expect((await VideoColorProfileStore.load('a')).enabled, isFalse);
      expect((await VideoColorProfileStore.load('b')).enabled, isTrue);
    });

    test(
      'storage stays bounded: the oldest profiles are dropped after 200',
      () async {
        for (var i = 0; i < 205; i++) {
          await VideoColorProfileStore.save(
            'v$i',
            const VideoColorSettings(enabled: true),
          );
        }
        expect((await VideoColorProfileStore.load('v0')).enabled, isFalse);
        expect((await VideoColorProfileStore.load('v4')).enabled, isFalse);
        expect((await VideoColorProfileStore.load('v5')).enabled, isTrue);
        expect((await VideoColorProfileStore.load('v204')).enabled, isTrue);
      },
    );

    test('damaged stored data does not crash and can be replaced', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_video_color_profiles_v1': 'not json',
      });
      expect((await VideoColorProfileStore.load('a')).enabled, isFalse);
      await VideoColorProfileStore.save(
        'a',
        const VideoColorSettings(enabled: true),
      );
      expect((await VideoColorProfileStore.load('a')).enabled, isTrue);
    });
  });
}
