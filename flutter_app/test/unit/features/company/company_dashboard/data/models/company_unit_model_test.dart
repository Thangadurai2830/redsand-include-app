import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_unit_model.dart';
import 'package:flutter_app/features/company/domain/entities/unit_status.dart';

void main() {
  group('CompanyUnitModel.fromJson', () {
    test('parses full JSON with int bhk and floor', () {
      final json = {
        'id': 'u1',
        'projectId': 'p1',
        'name': 'Unit 101',
        'bhk': 2,
        'area': 900.5,
        'price': 4500000.0,
        'floor': 3,
        'status': 'available',
        'createdAt': '2024-02-01T00:00:00.000Z',
      };
      final model = CompanyUnitModel.fromJson(json);
      expect(model.id, 'u1');
      expect(model.name, 'Unit 101');
      expect(model.bhk, 2);
      expect(model.area, 900.5);
      expect(model.price, 4500000.0);
      expect(model.floor, 3);
      expect(model.status, UnitStatus.available);
    });

    test('parses bhk as double (converts to int)', () {
      final json = {
        'id': 'u2',
        'name': '102',
        'bhk': 3.0,
        'area': 1200.0,
        'price': 6000000.0,
        'status': 'sold',
      };
      final model = CompanyUnitModel.fromJson(json, projectId: 'p2');
      expect(model.bhk, 3);
      expect(model.projectId, 'p2');
    });

    test('parses bhk as string', () {
      final json = {
        'id': 'u3',
        'name': '103',
        'bhk': '4',
        'area': 1500.0,
        'price': 8000000.0,
        'status': 'reserved',
      };
      final model = CompanyUnitModel.fromJson(json);
      expect(model.bhk, 4);
      expect(model.status, UnitStatus.reserved);
    });

    test('bhk and floor are null when absent', () {
      final json = {
        'id': 'u4',
        'name': '104',
        'area': 700.0,
        'price': 3500000.0,
        'status': 'pending',
      };
      final model = CompanyUnitModel.fromJson(json);
      expect(model.bhk, isNull);
      expect(model.floor, isNull);
      expect(model.status, UnitStatus.pending);
    });

    test('accepts bedrooms as alternate for bhk', () {
      final json = {
        'id': 'u5',
        'name': '105',
        'bedrooms': 2,
        'area': 800.0,
        'price': 4000000.0,
        'status': 'available',
      };
      final model = CompanyUnitModel.fromJson(json);
      expect(model.bhk, 2);
    });

    test('defaults status to pending for unknown value', () {
      final json = {
        'id': 'u6',
        'name': '106',
        'area': 600.0,
        'price': 3000000.0,
        'status': 'garbage',
      };
      final model = CompanyUnitModel.fromJson(json);
      expect(model.status, UnitStatus.pending);
    });

    test('toJson includes all non-null fields', () {
      const model = CompanyUnitModel(
        id: 'u1',
        projectId: 'p1',
        name: '101',
        bhk: 2,
        area: 900.0,
        price: 4500000.0,
        floor: 3,
        status: UnitStatus.available,
        createdAt: null,
      );
      final json = model.toJson();
      expect(json['name'], '101');
      expect(json['area'], 900.0);
      expect(json['price'], 4500000.0);
      expect(json['bhk'], 2);
      expect(json['floor'], 3);
    });

    test('toJson omits null bhk and floor', () {
      const model = CompanyUnitModel(
        id: 'u2',
        projectId: 'p1',
        name: '102',
        bhk: null,
        area: 600.0,
        price: 3000000.0,
        floor: null,
        status: UnitStatus.pending,
        createdAt: null,
      );
      final json = model.toJson();
      expect(json.containsKey('bhk'), isFalse);
      expect(json.containsKey('floor'), isFalse);
    });
  });

  group('UnitStatus.fromString', () {
    test('parses all values', () {
      expect(UnitStatus.fromString('pending'), UnitStatus.pending);
      expect(UnitStatus.fromString('available'), UnitStatus.available);
      expect(UnitStatus.fromString('sold'), UnitStatus.sold);
      expect(UnitStatus.fromString('reserved'), UnitStatus.reserved);
    });

    test('case-insensitive', () {
      expect(UnitStatus.fromString('SOLD'), UnitStatus.sold);
      expect(UnitStatus.fromString('Available'), UnitStatus.available);
    });

    test('falls back to pending for unknown', () {
      expect(UnitStatus.fromString('unknown'), UnitStatus.pending);
    });

    test('labels are correct', () {
      expect(UnitStatus.pending.label, 'Pending');
      expect(UnitStatus.available.label, 'Available');
      expect(UnitStatus.sold.label, 'Sold');
      expect(UnitStatus.reserved.label, 'Reserved');
    });
  });
}
