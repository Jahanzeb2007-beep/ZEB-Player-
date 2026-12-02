#!/usr/bin/env bash
# repo root से चलाएँ (जहाँ pubspec.yaml है)
set -e
dart analyze lib/features/cast test/features/cast test/cast_test.dart
flutter test test/features/cast test/cast_test.dart test/dlna_cues_test.dart test/roku_test.dart
echo "OK: analyze + tests पास"
