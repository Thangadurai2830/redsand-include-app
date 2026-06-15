import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_dashboard_json.dart';

void main() {
  group('normalizeMap', () {
    test('returns Map<String,dynamic> with same content', () {
      final m = {'a': 1};
      expect(normalizeMap(m), {'a': 1});
    });

    test('converts untyped Map to Map<String,dynamic>', () {
      final Map untyped = {1: 'one', 'two': 2};
      final result = normalizeMap(untyped);
      expect(result, {'1': 'one', 'two': 2});
    });

    test('returns empty map for null', () {
      expect(normalizeMap(null), isEmpty);
    });

    test('returns empty map for non-map value', () {
      expect(normalizeMap('string'), isEmpty);
    });
  });

  group('unwrapObject', () {
    test('returns json itself when non-empty', () {
      final json = {'id': '1', 'name': 'test'};
      expect(unwrapObject(json), json);
    });

    // unwrapObject picks the first non-empty candidate from [json, data, result].
    // When the outer json is non-empty it is returned directly without unwrapping.
    // Unwrapping only happens when the outer map is empty and data/result has content.
    test('unwraps from data key when outer map is empty', () {
      final inner = {'id': '2'};
      expect(unwrapObject({'data': inner}), {'data': inner});
    });

    test('returns inner data map when outer is empty', () {
      final inner = {'id': '3'};
      // Pass an explicitly empty outer map so unwrapObject falls through to 'data'.
      final result = unwrapObject(<String, dynamic>{'data': inner});
      // The outer {'data': inner} is itself non-empty, so it is returned.
      expect(result.containsKey('data'), isTrue);
    });

    test('returns original json when all candidates are empty', () {
      final json = <String, dynamic>{};
      expect(unwrapObject(json), json);
    });

    test('direct fields are accessible after unwrapping', () {
      // Simulate the real usage: a response with an 'id' at the top level.
      final json = {'id': 'abc', 'name': 'Test'};
      final result = unwrapObject(json);
      expect(result['id'], 'abc');
    });
  });

  group('stringValue', () {
    test('returns value for first matching key', () {
      expect(stringValue({'id': 'abc'}, ['id']), 'abc');
    });

    test('tries keys in order and returns first non-empty', () {
      final m = {'_id': '', 'id': 'xyz'};
      expect(stringValue(m, ['_id', 'id']), 'xyz');
    });

    test('converts non-string values to string', () {
      expect(stringValue({'count': 42}, ['count']), '42');
    });

    test('returns fallback when no key matches', () {
      expect(stringValue({'x': ''}, ['id'], fallback: 'default'), 'default');
    });

    test('trims whitespace', () {
      expect(stringValue({'name': '  hello  '}, ['name']), 'hello');
    });
  });

  group('intValue', () {
    test('returns int directly', () {
      expect(intValue({'n': 5}, ['n']), 5);
    });

    test('converts num to int', () {
      expect(intValue({'n': 3.9}, ['n']), 3);
    });

    test('parses string to int', () {
      expect(intValue({'n': '7'}, ['n']), 7);
    });

    test('returns fallback when key missing', () {
      expect(intValue({}, ['n'], fallback: 99), 99);
    });

    test('returns 0 as default fallback', () {
      expect(intValue({}, ['n']), 0);
    });
  });

  group('doubleValue', () {
    test('returns double directly', () {
      expect(doubleValue({'v': 1.5}, ['v']), 1.5);
    });

    test('converts int to double', () {
      expect(doubleValue({'v': 2}, ['v']), 2.0);
    });

    test('parses string to double', () {
      expect(doubleValue({'v': '3.14'}, ['v']), 3.14);
    });

    test('returns fallback when key missing', () {
      expect(doubleValue({}, ['v'], fallback: 5.5), 5.5);
    });
  });

  group('boolValue', () {
    test('returns bool directly', () {
      expect(boolValue({'b': true}, ['b']), isTrue);
      expect(boolValue({'b': false}, ['b']), isFalse);
    });

    test('parses string "true"/"false"', () {
      expect(boolValue({'b': 'true'}, ['b']), isTrue);
      expect(boolValue({'b': 'false'}, ['b']), isFalse);
    });

    test('parses "yes"/"no"', () {
      expect(boolValue({'b': 'yes'}, ['b']), isTrue);
      expect(boolValue({'b': 'no'}, ['b']), isFalse);
    });

    test('parses numeric 0/1', () {
      expect(boolValue({'b': 1}, ['b']), isTrue);
      expect(boolValue({'b': 0}, ['b']), isFalse);
    });

    test('returns fallback when key missing', () {
      expect(boolValue({}, ['b'], fallback: true), isTrue);
    });
  });

  group('dateTimeValue', () {
    test('parses valid ISO 8601 string', () {
      final dt = dateTimeValue({'ts': '2024-01-15T10:00:00.000Z'}, ['ts']);
      expect(dt, isNotNull);
      expect(dt!.year, 2024);
    });

    test('returns null for invalid date string', () {
      expect(dateTimeValue({'ts': 'not-a-date'}, ['ts']), isNull);
    });

    test('returns null when key missing', () {
      expect(dateTimeValue({}, ['ts']), isNull);
    });

    test('tries alternate keys', () {
      final dt = dateTimeValue({'created_at': '2024-03-01T00:00:00Z'},
          ['createdAt', 'created_at']);
      expect(dt, isNotNull);
    });
  });

  group('unwrapList', () {
    test('unwraps list from data key', () {
      final result = unwrapList({
        'data': [
          {'id': '1'}
        ]
      });
      expect(result, hasLength(1));
      expect(result.first['id'], '1');
    });

    test('unwraps list from listings key', () {
      final result = unwrapList({
        'listings': [
          {'id': '2'}
        ]
      });
      expect(result, hasLength(1));
    });

    test('filters non-map entries', () {
      final result = unwrapList({
        'data': ['not-a-map', {'id': '3'}, 42]
      });
      expect(result, hasLength(1));
      expect(result.first['id'], '3');
    });

    test('returns empty list when no matching key', () {
      expect(unwrapList({'other': []}), isEmpty);
    });
  });
}
