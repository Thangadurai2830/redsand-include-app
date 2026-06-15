import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/features/admin/data/models/admin_analytics_model.dart';
import 'package:flutter_app/features/admin/data/models/admin_user_model.dart';

void main() {
  group('AdminAnalyticsModel', () {
    test('fromJson parses all fields from data wrapper', () {
      final json = {
        'data': {
          'total_users': 100,
          'total_listings': 50,
          'pending_listings': 10,
          'flagged_listings': 3,
          'total_inquiries': 200,
          'active_users': 80,
        }
      };

      final model = AdminAnalyticsModel.fromJson(json);

      expect(model.totalUsers, 100);
      expect(model.totalListings, 50);
      expect(model.pendingListings, 10);
      expect(model.flaggedListings, 3);
      expect(model.totalInquiries, 200);
      expect(model.activeUsers, 80);
    });

    test('fromJson uses alternative key names', () {
      final json = {
        'users_count': 42,
        'listings_count': 21,
        'pending_count': 5,
        'flagged_count': 1,
        'inquiries_count': 99,
        'active_count': 30,
      };

      final model = AdminAnalyticsModel.fromJson(json);

      expect(model.totalUsers, 42);
      expect(model.totalListings, 21);
    });

    test('fromJson returns zeros for missing fields', () {
      final model = AdminAnalyticsModel.fromJson(const {});

      expect(model.totalUsers, 0);
      expect(model.totalListings, 0);
      expect(model.pendingListings, 0);
      expect(model.flaggedListings, 0);
      expect(model.totalInquiries, 0);
      expect(model.activeUsers, 0);
    });

    test('equality works via Equatable', () {
      const a = AdminAnalyticsModel(
        totalUsers: 10,
        totalListings: 5,
        pendingListings: 1,
        flaggedListings: 0,
        totalInquiries: 20,
        activeUsers: 8,
      );
      const b = AdminAnalyticsModel(
        totalUsers: 10,
        totalListings: 5,
        pendingListings: 1,
        flaggedListings: 0,
        totalInquiries: 20,
        activeUsers: 8,
      );

      expect(a, equals(b));
    });
  });

  group('AdminUserModel', () {
    test('fromJson parses all fields', () {
      final json = {
        'data': {
          '_id': 'user-1',
          'name': 'Alice',
          'email': 'alice@example.com',
          'role': 'admin',
          'is_active': true,
          'created_at': '2024-01-15T10:00:00.000Z',
        }
      };

      final model = AdminUserModel.fromJson(json);

      expect(model.id, 'user-1');
      expect(model.name, 'Alice');
      expect(model.email, 'alice@example.com');
      expect(model.role, 'admin');
      expect(model.isActive, isTrue);
      expect(model.createdAt, isNotNull);
    });

    test('fromJson uses alternative key names', () {
      final json = {
        'id': 'user-2',
        'full_name': 'Bob',
        'email_address': 'bob@example.com',
        'user_role': 'owner',
        'isActive': false,
        'createdAt': '2024-03-01T00:00:00.000Z',
      };

      final model = AdminUserModel.fromJson(json);

      expect(model.id, 'user-2');
      expect(model.name, 'Bob');
      expect(model.isActive, isFalse);
    });

    test('fromJson handles missing createdAt gracefully', () {
      final json = {
        '_id': 'u3',
        'name': 'Carol',
        'email': 'carol@test.com',
        'role': 'user',
        'is_active': true,
      };

      final model = AdminUserModel.fromJson(json);

      expect(model.id, 'u3');
      expect(model.createdAt, isNull);
    });

    test('equality works via Equatable', () {
      final dt = DateTime(2024, 1, 1);
      final a = AdminUserModel(
        id: 'u1',
        name: 'Dan',
        email: 'dan@test.com',
        role: 'user',
        isActive: true,
        createdAt: dt,
      );
      final b = AdminUserModel(
        id: 'u1',
        name: 'Dan',
        email: 'dan@test.com',
        role: 'user',
        isActive: true,
        createdAt: dt,
      );

      expect(a, equals(b));
    });
  });
}
