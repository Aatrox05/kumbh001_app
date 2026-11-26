import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/features/sos/authority_responder_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget createAuthorityScreen() {
    return const ProviderScope(
      child: MaterialApp(
        home: AuthorityResponderScreen(),
      ),
    );
  }

  group('Authority SOS Command Desk UI & Workflow Tests', () {
    testWidgets('Login portal renders securely with initially empty credentials', (tester) async {
      await tester.pumpWidget(createAuthorityScreen());
      await tester.pumpAndSettle();

      expect(find.text('Official Responder Portal'), findsOneWidget);
      expect(find.text('Sign In to Command Desk'), findsOneWidget);

      // Verify username and password fields are present and empty initially
      final usernameField = find.widgetWithText(TextField, 'Officer Username / ID');
      final passwordField = find.widgetWithText(TextField, 'Password');

      expect(usernameField, findsOneWidget);
      expect(passwordField, findsOneWidget);

      final TextField usernameWidget = tester.widget(usernameField);
      final TextField passwordWidget = tester.widget(passwordField);

      expect(usernameWidget.controller?.text, isEmpty, reason: 'Credentials must not be prefilled in production');
      expect(passwordWidget.controller?.text, isEmpty, reason: 'Password must not be prefilled in production');
    });

    testWidgets('Empty credentials submission triggers validation SnackBar', (tester) async {
      await tester.pumpWidget(createAuthorityScreen());
      await tester.pumpAndSettle();

      final signInButton = find.text('Sign In to Command Desk');
      expect(signInButton, findsOneWidget);

      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter officer username and password'), findsOneWidget);
    });

    testWidgets('Demo preset chips populate credentials for rapid testing', (tester) async {
      await tester.pumpWidget(createAuthorityScreen());
      await tester.pumpAndSettle();

      final policeChip = find.text('Police Control');
      expect(policeChip, findsOneWidget);

      await tester.ensureVisible(policeChip);
      await tester.tap(policeChip);
      await tester.pump(); // Start async login

      final usernameField = find.widgetWithText(TextField, 'Officer Username / ID');
      final TextField usernameWidget = tester.widget(usernameField);
      expect(usernameWidget.controller?.text, 'police_control');

      // Unmount to trigger dispose and cancel timers
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
