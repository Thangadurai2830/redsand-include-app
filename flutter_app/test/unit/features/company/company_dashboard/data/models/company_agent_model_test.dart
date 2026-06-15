import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/company/data/models/company_agent_model.dart';

void main() {
  group('CompanyAgentModel.fromJson', () {
    test('parses flat JSON', () {
      final json = {
        'id': 'a1',
        'companyId': 'c1',
        'name': 'John Doe',
        'email': 'john@example.com',
        'phone': '9999900000',
        'isActive': true,
        'createdAt': '2024-03-01T00:00:00.000Z',
      };
      final model = CompanyAgentModel.fromJson(json);
      expect(model.id, 'a1');
      expect(model.name, 'John Doe');
      expect(model.email, 'john@example.com');
      expect(model.phone, '9999900000');
      expect(model.isActive, isTrue);
      expect(model.createdAt, isNotNull);
    });

    test('accepts alternate field names (agent_name, mobile)', () {
      final json = {
        '_id': 'a2',
        'company_id': 'c2',
        'agent_name': 'Jane',
        'email_address': 'jane@x.com',
        'mobile': '8888800000',
        'is_active': false,
      };
      final model = CompanyAgentModel.fromJson(json);
      expect(model.id, 'a2');
      expect(model.name, 'Jane');
      expect(model.phone, '8888800000');
      expect(model.isActive, isFalse);
    });

    test('defaults isActive to true when missing', () {
      final json = {
        'id': 'a3',
        'companyId': 'c3',
        'name': 'Bob',
        'email': 'bob@x.com',
        'phone': '7777700000',
      };
      final model = CompanyAgentModel.fromJson(json);
      expect(model.isActive, isTrue);
    });

    test('createdAt is null when absent', () {
      final json = {
        'id': 'a4',
        'companyId': 'c4',
        'name': 'Alice',
        'email': 'alice@x.com',
        'phone': '6666600000',
        'isActive': true,
      };
      final model = CompanyAgentModel.fromJson(json);
      expect(model.createdAt, isNull);
    });

    test('toJson contains name, email, phone', () {
      const model = CompanyAgentModel(
        id: 'a1',
        companyId: 'c1',
        name: 'Test Agent',
        email: 'agent@test.com',
        phone: '1234567890',
        isActive: true,
        createdAt: null,
      );
      final json = model.toJson();
      expect(json['name'], 'Test Agent');
      expect(json['email'], 'agent@test.com');
      expect(json['phone'], '1234567890');
    });
  });
}
