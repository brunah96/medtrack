import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/forgot_password_page.dart';
import 'package:prototype/forgot_password_validation.dart';
import 'package:prototype/login_page.dart';

class MockFirebasePlatform extends FirebasePlatform {
  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async {
    return FirebaseAppPlatform(
      name ?? '[DEFAULT]',
      const FirebaseOptions(
        apiKey: 'fake_key',
        appId: 'fake_id',
        messagingSenderId: 'fake_sender',
        projectId: 'fake_project',
      ),
    );
  }

  @override
  FirebaseAppPlatform app([String name = '[DEFAULT]']) {
    return FirebaseAppPlatform(
      name,
      const FirebaseOptions(
        apiKey: 'fake_key',
        appId: 'fake_id',
        messagingSenderId: 'fake_sender',
        projectId: 'fake_project',
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    FirebasePlatform.instance = MockFirebasePlatform();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_auth'),
      (MethodCall call) async {
        if (call.method == 'Auth#sendPasswordResetEmail') {
          return null;
        }
        return null;
      },
    );
    await Firebase.initializeApp();
  });

  group('Password Recovery Integration', () {
    testWidgets(
      'login screen shows Forgot Password link',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: LoginPage()));
        await tester.pump();

        expect(find.text('Esqueceu a senha?'), findsOneWidget);
      },
    );

    testWidgets(
      'navigates from login to forgot password page',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: LoginPage()));
        await tester.pump();

        await tester.tap(find.text('Esqueceu a senha?'));
        await tester.pumpAndSettle();

        expect(find.text('Esqueceu sua senha?'), findsOneWidget);
        expect(find.text('Enviar link de recuperação'), findsOneWidget);
      },
    );

    testWidgets(
      'shows validation error when email is empty',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: ForgotPasswordPage()),
        );
        await tester.pump();

        await tester.tap(find.text('Enviar link de recuperação'));
        await tester.pump();

        expect(
          find.text(ForgotPasswordValidationMessages.emailEmpty),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'successful request shows acceptance confirmation message',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ForgotPasswordPage(
              sendPasswordResetEmail: (_) async {},
            ),
          ),
        );
        await tester.pump();

        await tester.enterText(
          find.byType(TextFormField),
          'patient@gmail.com',
        );
        await tester.tap(find.text('Enviar link de recuperação'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(ForgotPasswordValidationMessages.confirmationMessage),
          findsWidgets,
        );
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );

    testWidgets(
      'back to login button pops forgot password page',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordPage(),
                          ),
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Voltar ao login'));
        await tester.pumpAndSettle();

        expect(find.text('Open'), findsOneWidget);
        expect(find.text('Esqueceu sua senha?'), findsNothing);
      },
    );
  });
}
