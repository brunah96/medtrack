import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/doctor_home.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/services.dart';

// O nosso motor de brincadeira que nos salvou a vida!
class MockFirebasePlatform extends FirebasePlatform {
  @override
  Future<FirebaseAppPlatform> initializeApp({String? name, FirebaseOptions? options}) async {
    return FirebaseAppPlatform(name ?? '[DEFAULT]', const FirebaseOptions(
      apiKey: 'fake_key', appId: 'fake_id', messagingSenderId: 'fake_sender', projectId: 'fake_project',
    ));
  }
  @override
  FirebaseAppPlatform app([String name = '[DEFAULT]']) {
    return FirebaseAppPlatform(name, const FirebaseOptions(
      apiKey: 'fake_key', appId: 'fake_id', messagingSenderId: 'fake_sender', projectId: 'fake_project',
    ));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FirebasePlatform.instance = MockFirebasePlatform();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/firebase_auth'), (m) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/cloud_firestore'), (m) async => null);
    await Firebase.initializeApp();
  });

  // TESTE 1: Validar a existência do botão no ecrã principal
  testWidgets('Deve mostrar o botão Flutuante "Adicionar Paciente" no ecrã', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorHomePage()));
    await tester.pump(const Duration(milliseconds: 500));

    // Verifica se o botão existe pelo tipo e pelo ícone
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byIcon(Icons.person_add), findsOneWidget);
  });

  // TESTE 2: Validar se o pop-up abre com os textos corretos em PT
  testWidgets('Deve abrir o Dialog pedindo o Email do paciente em Português', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorHomePage()));
    await tester.pump(const Duration(milliseconds: 500));

    // Clica no botão flutuante
    final fab = find.byType(FloatingActionButton);
    await tester.tap(fab);
    
    // Espera a animação do pop-up
    await tester.pump(const Duration(seconds: 1));

    // Verifica se os textos novos (Email e PT) estão corretos
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Introduza o endereço de email do paciente:'), findsOneWidget);
    // Procura apenas o TextField dentro do AlertDialog (evita colisão com outros campos)
    final dialogTextField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(dialogTextField, findsOneWidget);
  });

  // TESTE 3: Simular a escrita de um email pelo médico
  testWidgets('Deve permitir escrever um email na caixa de texto', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorHomePage()));
    await tester.pump(const Duration(milliseconds: 500));

    // Abre o Dialog
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump(const Duration(seconds: 1));

    // O robô escreve um email falso na caixa de texto dentro do dialog
    final dialogTextField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogTextField, 'teste@paciente.com');
    await tester.pump();

    // Valida se o texto ficou guardado no ecrã
    expect(find.text('teste@paciente.com'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget); // Verifica se o botão "Adicionar" existe
  });
}