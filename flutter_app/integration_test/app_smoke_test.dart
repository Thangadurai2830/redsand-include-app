import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_app/main.dart';

import '../test/helpers/test_app_setup.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Splash → Onboarding flow (new user)', () {
    testWidgets('moves from splash to onboarding after delay', (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Find Rental Properties'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('onboarding shows Skip button on first slide', (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('tapping Skip dismisses onboarding', (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Find Rental Properties'), findsNothing);
    });

    testWidgets('onboarding action button is visible on first slide',
        (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      final hasAction = find.text('Get Started').evaluate().isNotEmpty ||
          find.text('Next').evaluate().isNotEmpty ||
          find.text('Skip').evaluate().isNotEmpty;
      expect(hasAction, isTrue);
    });
  });

  group('Splash → Login flow (returning user, no token)', () {
    testWidgets('unauthenticated user lands on login after onboarding complete',
        (tester) async {
      await registerTestAppDependencies(onboardingComplete: true);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      final loginIndicators = [
        find.byType(TextField),
        find.text('Login'),
        find.text('Sign in'),
        find.textContaining('email'),
      ];
      final found = loginIndicators.any((f) => f.evaluate().isNotEmpty);
      expect(found, isTrue,
          reason: 'Expected login screen for unauthenticated returning user');
    });

    testWidgets('login page renders text input fields', (tester) async {
      await registerTestAppDependencies(onboardingComplete: true);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsWidgets);
    });

    testWidgets('login page has a tappable submit button', (tester) async {
      await registerTestAppDependencies(onboardingComplete: true);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      final hasButton = find.byType(ElevatedButton).evaluate().isNotEmpty ||
          find.byType(FilledButton).evaluate().isNotEmpty ||
          find.byType(TextButton).evaluate().isNotEmpty;
      expect(hasButton, isTrue,
          reason: 'Expected at least one button on the login screen');
    });
  });

  group('App scaffold integrity', () {
    testWidgets('app renders MaterialApp without crashing', (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump();

      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('splash screen shows a Scaffold before navigating',
        (tester) async {
      await registerTestAppDependencies(onboardingComplete: false);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(Scaffold), findsWidgets);
    });
  });
}
