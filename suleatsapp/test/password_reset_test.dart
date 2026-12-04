import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/screens/login_screen.dart';
import 'package:suleatsapp/theme/app_theme.dart';

const _testEmail = 'student@example.test';
const _confirmation =
    "If an account exists for this email, you'll receive a link to reset your password.";
const _resetHelp =
    "Can't find it? Check your spam folder. If the link expires, you can request a new one.";
final _forgot = find.widgetWithText(TextButton, 'Forgot password?');
final _emailField = find.byType(TextFormField).first;

Future<void> _pumpLogin(
  WidgetTester tester,
  Future<void> Function(String) request,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: LoginScreen(requestPasswordReset: request),
    ),
  );
}

void _expectConfirmation(String email) {
  final dialog = find.byType(Dialog);
  expect(dialog, findsOneWidget);
  for (final text in ['Check your email', _confirmation, email, _resetHelp]) {
    expect(
      find.descendant(of: dialog, matching: find.text(text)),
      findsOneWidget,
    );
  }
  expect(find.text('Back to login'), findsOneWidget);
  expect(find.byType(SnackBar), findsNothing);
}

void main() {
  testWidgets('reset validates only the email field', (tester) async {
    final requests = <String>[];
    await _pumpLogin(tester, (email) async => requests.add(email));

    await tester.tap(_forgot);
    await tester.pumpAndSettle();
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsNothing);
    expect(requests, isEmpty);

    await tester.enterText(_emailField, 'student.example@');
    await tester.tap(_forgot);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsNothing);
    expect(requests, isEmpty);
  });

  testWidgets(
    'reset sends a trimmed email with no password and opens the dialog',
    (tester) async {
      final requests = <String>[];
      await _pumpLogin(tester, (email) async => requests.add(email));
      await tester.enterText(_emailField, '  $_testEmail  ');

      await tester.tap(_forgot);
      await tester.pumpAndSettle();
      expect(requests, [_testEmail]);
      expect(find.text('Enter your password'), findsNothing);
      _expectConfirmation(_testEmail);

      await tester.tap(find.text('Back to login'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(_forgot, findsOneWidget);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your password'), findsOneWidget);
    },
  );

  testWidgets('reset prevents duplicate taps until the request completes', (
    tester,
  ) async {
    final pending = Completer<void>();
    var requests = 0;
    await _pumpLogin(tester, (_) {
      requests++;
      return pending.future;
    });
    await tester.enterText(_emailField, _testEmail);

    await tester.tap(_forgot);
    await tester.tap(_forgot);
    await tester.pump();
    expect(tester.widget<TextButton>(_forgot).onPressed, isNull);
    await tester.tap(_forgot);
    expect(requests, 1);
    expect(find.byType(Dialog), findsNothing);

    pending.complete();
    await tester.pumpAndSettle();
    _expectConfirmation(_testEmail);
    await tester.tap(find.text('Back to login'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(_forgot).onPressed, isNotNull);
  });

  testWidgets('user-not-found opens the same neutral dialog', (tester) async {
    await _pumpLogin(tester, (_) async {
      throw FirebaseAuthException(code: 'user-not-found');
    });
    await tester.enterText(_emailField, _testEmail);
    await tester.tap(_forgot);
    await tester.pumpAndSettle();

    _expectConfirmation(_testEmail);
  });

  for (final (code, message) in const [
    ('network-request-failed', 'No internet connection. Please try again.'),
    ('too-many-requests', 'Too many attempts. Please wait and try again.'),
  ]) {
    testWidgets('reset handles $code and allows a retry', (tester) async {
      var attempts = 0;
      await _pumpLogin(tester, (_) async {
        if (attempts++ == 0) throw FirebaseAuthException(code: code);
      });
      await tester.enterText(_emailField, _testEmail);
      await tester.tap(_forgot);
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(tester.widget<TextButton>(_forgot).onPressed, isNotNull);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(_forgot);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      _expectConfirmation(_testEmail);
    });
  }
}
