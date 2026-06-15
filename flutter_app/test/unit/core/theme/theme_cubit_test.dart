// Unit tests for core/theme/theme_cubit.dart
// Covers: initial state loading from SharedPreferences, setDarkMode toggling,
//         malformed JSON, missing feature entry, and multiple toggles.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_app/core/theme/theme_cubit.dart';

const _kFeaturesKey = 'app_features';

Future<SharedPreferences> prefsWithFeature({required bool darkEnabled}) async {
  SharedPreferences.setMockInitialValues({
    _kFeaturesKey: jsonEncode([
      {'id': 'dark_mode', 'isEnabled': darkEnabled},
    ]),
  });
  return SharedPreferences.getInstance();
}

Future<SharedPreferences> emptyPrefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

Future<SharedPreferences> prefsWithRawJson(String raw) async {
  SharedPreferences.setMockInitialValues({_kFeaturesKey: raw});
  return SharedPreferences.getInstance();
}

void main() {
  group('ThemeCubit – initial state', () {
    test('defaults to false (light) when no prefs key exists', () async {
      final prefs = await emptyPrefs();
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });

    test('returns true when dark_mode feature isEnabled=true', () async {
      final prefs = await prefsWithFeature(darkEnabled: true);
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isTrue);
    });

    test('returns false when dark_mode feature isEnabled=false', () async {
      final prefs = await prefsWithFeature(darkEnabled: false);
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });

    test('returns false when JSON is invalid/malformed', () async {
      final prefs = await prefsWithRawJson('NOT_JSON');
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });

    test('returns false when features list has no dark_mode entry', () async {
      SharedPreferences.setMockInitialValues({
        _kFeaturesKey: jsonEncode([
          {'id': 'some_other_feature', 'isEnabled': true},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });

    test('returns false when features list is empty', () async {
      final prefs = await prefsWithRawJson(jsonEncode([]));
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });

    test('returns false when isEnabled key is absent from the feature entry',
        () async {
      SharedPreferences.setMockInitialValues({
        _kFeaturesKey: jsonEncode([
          {'id': 'dark_mode'},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);
    });
  });

  group('ThemeCubit – setDarkMode', () {
    test('emits true when setDarkMode(true) called on light cubit', () async {
      final prefs = await emptyPrefs();
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isFalse);

      cubit.setDarkMode(true);
      expect(cubit.state, isTrue);
    });

    test('emits false when setDarkMode(false) called on dark cubit', () async {
      final prefs = await prefsWithFeature(darkEnabled: true);
      final cubit = ThemeCubit(sharedPreferences: prefs);
      expect(cubit.state, isTrue);

      cubit.setDarkMode(false);
      expect(cubit.state, isFalse);
    });

    test('toggling multiple times reflects each call', () async {
      final prefs = await emptyPrefs();
      final cubit = ThemeCubit(sharedPreferences: prefs);

      cubit.setDarkMode(true);
      expect(cubit.state, isTrue);

      cubit.setDarkMode(false);
      expect(cubit.state, isFalse);

      cubit.setDarkMode(true);
      expect(cubit.state, isTrue);
    });

    test('setDarkMode(true) again when already true keeps state true', () async {
      final prefs = await prefsWithFeature(darkEnabled: true);
      final cubit = ThemeCubit(sharedPreferences: prefs);

      cubit.setDarkMode(true);
      expect(cubit.state, isTrue);
    });
  });

  group('ThemeCubit – stream emissions', () {
    test('stream emits each distinct state change', () async {
      final prefs = await emptyPrefs();
      final cubit = ThemeCubit(sharedPreferences: prefs);

      // Collect 3 emissions then cancel.
      final futureStates = cubit.stream.take(3).toList();

      cubit.setDarkMode(true);   // false → true  (emitted)
      cubit.setDarkMode(false);  // true → false  (emitted)
      cubit.setDarkMode(true);   // false → true  (emitted)

      expect(await futureStates, [true, false, true]);
    });

    test('only distinct transitions are emitted', () async {
      // Start from light, toggle to dark only — one emission expected.
      final prefs = await emptyPrefs(); // starts false
      final cubit = ThemeCubit(sharedPreferences: prefs);

      expect(cubit.state, isFalse);

      final futureStates = cubit.stream.take(1).toList();
      cubit.setDarkMode(true); // false → true

      expect(await futureStates, [true]);
    });
  });
}
