# Seller Dashboard Test Suite

## Overview

This directory contains comprehensive unit, integration, and widget tests for the Seller Dashboard feature, following Clean Architecture principles.

## Test Structure

```
test/unit/features/seller_dashboard/
├── data/
│   ├── datasources/
│   │   └── seller_dashboard_remote_data_source_test.dart
│   ├── models/
│   │   ├── seller_analytics_model_test.dart
│   │   ├── seller_buyer_inquiry_model_test.dart
│   │   └── seller_listing_model_test.dart
│   └── repositories/
│       └── seller_dashboard_repository_impl_test.dart
├── domain/
│   └── usecases/
│       └── seller_dashboard_usecases_test.dart
├── presentation/
│   ├── bloc/
│   │   └── seller_dashboard_bloc_test.dart
│   └── pages/
│       └── seller_dashboard_page_test.dart
└── test_fixtures.dart

integration_test/
└── seller_dashboard_integration_test.dart
```

## Test Coverage

### 1. Data Layer Tests

#### Models (`data/models/`)
- **seller_listing_model_test.dart**
  - JSON parsing with standard and alternate key names
  - Status enum parsing
  - Missing fields handling
  - Equatable implementation

- **seller_buyer_inquiry_model_test.dart**
  - JSON parsing with different key variations
  - Timestamp parsing
  - Missing fields handling
  - Wrapped JSON data handling

- **seller_analytics_model_test.dart**
  - JSON parsing with multiple key name variations
  - Status breakdown calculation
  - Lead conversion rate conversion to percentage
  - Numeric values as strings handling

#### Data Sources (`data/datasources/`)
- **seller_dashboard_remote_data_source_test.dart**
  - API call success scenarios
  - Plain list response handling
  - Network error handling
  - All CRUD operations (GET, POST)

#### Repositories (`data/repositories/`)
- **seller_dashboard_repository_impl_test.dart**
  - Right/Left wrapping with Either type
  - Success scenarios for all operations
  - DioException handling
  - Generic exception handling

### 2. Domain Layer Tests

#### Use Cases (`domain/usecases/`)
- **seller_dashboard_usecases_test.dart**
  - GetSellerListings use case
  - GetSellerInquiries use case
  - GetSellerAnalytics use case
  - FeatureSellerListing use case
  - Failure propagation
  - Custom data injection

### 3. Presentation Layer Tests

#### Bloc (`presentation/bloc/`)
- **seller_dashboard_bloc_test.dart**
  - Initial state
  - SellerDashboardStarted event
  - SellerDashboardRefreshed event
  - SellerListingFeatured event
  - SellerDashboardMessageCleared event
  - Status tracking
  - Data preservation during refresh
  - Success and error message display

#### Pages (`presentation/pages/`)
- **seller_dashboard_page_test.dart**
  - Page rendering
  - Loading indicator display
  - Data rendering once loaded
  - Refresh button functionality
  - AppBar styling
  - SnackBar message display

### 4. Integration Tests

- **seller_dashboard_integration_test.dart**
  - End-to-end dashboard flow
  - Listings loading
  - Feature listing functionality
  - Refresh functionality
  - Network error handling
  - Analytics data display
  - Inquiries display

## Test Fixtures

The `test_fixtures.dart` file provides:

- **Sample Data Generators**
  - `getSampleSellerListing()` - Entity
  - `getSampleSellerListingModel()` - Model
  - `getSampleSellerListingJson()` - JSON
  - Similar generators for Inquiry and Analytics

- **Fake Use Cases**
  - `FakeGetSellerListings`
  - `FakeGetSellerInquiries`
  - `FakeGetSellerAnalytics`
  - `FakeFeatureSellerListing`

- **Fake Repository**
  - `FakeSellerDashboardRepository` - Configurable for different scenarios

## Running Tests

### Run all tests
```bash
flutter test
```

### Run specific test file
```bash
flutter test test/unit/features/seller_dashboard/data/models/seller_listing_model_test.dart
```

### Run tests by pattern
```bash
flutter test --name "SellerListingModel"
```

### Run with coverage
```bash
flutter test --coverage
```

### Run integration tests
```bash
flutter test integration_test/seller_dashboard_integration_test.dart
```

## Test Best Practices Applied

1. **Arrange-Act-Assert Pattern**: All tests follow AAA pattern for clarity
2. **Descriptive Test Names**: Test names clearly describe what is being tested
3. **Isolation**: Each test is independent and doesn't depend on others
4. **Mock Objects**: Uses mocktail for clean mocking without boilerplate
5. **Fixtures**: Centralized test data generation reduces duplication
6. **Edge Cases**: Tests cover edge cases like missing fields, network errors
7. **State Management**: BLoC tests verify state transitions and messages

## Dependencies

Add the following to `pubspec.yaml` dev_dependencies:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
  bloc_test: ^9.1.0
  mocktail: ^1.0.3
  flutter_lints: ^3.0.0
```

## Future Enhancements

1. Add performance tests for large datasets
2. Add accessibility tests for UI components
3. Add golden tests for widget rendering
4. Increase integration test coverage with real API mocking
5. Add mutation testing to verify test quality
6. Add E2E tests with app driver

## Common Test Patterns

### Testing a BLoC event
```dart
blocTest<SellerDashboardBloc, SellerDashboardState>(
  'description',
  build: () => bloc,
  act: (bloc) => bloc.add(const SomeEvent()),
  expect: () => [ExpectedState1(), ExpectedState2()],
);
```

### Testing error handling
```dart
test('returns Failure when something fails', () async {
  when(() => mock.method()).thenThrow(Exception());
  final result = await usecase.call(params);
  expect(result, isA<Left>());
});
```

### Testing UI rendering
```dart
testWidgets('renders element', (WidgetTester tester) async {
  await tester.pumpWidget(createWidget());
  expect(find.byType(TargetWidget), findsOneWidget);
});
```

## Notes

- All tests use the project's established patterns and conventions
- Tests are designed to be maintainable and easy to understand
- Mock objects are properly registered and verified
- Tests verify both happy paths and error scenarios
