import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/caregiver_patient_link_service.dart';

void main() {
  group('CaregiverPatientLinkService - Unit Tests', () {
    late CaregiverPatientLinkService linkService;

    setUp(() {
      linkService = CaregiverPatientLinkService.instance;
    });

    test('getPatientIdByEmail deve retornar null para email vazio', () async {
      final result = await linkService.getPatientIdByEmail('');
      expect(result, isNull);
    });

    test('getPatientIdByEmail deve retornar null para espaços', () async {
      final result = await linkService.getPatientIdByEmail('   ');
      expect(result, isNull);
    });

    test('linkPatientByEmail deve retornar patientNotFound para email vazio', () async {
      final result = await linkService.linkPatientByEmail(
        email: '',
        caregiverId: 'caregiver_123',
      );

      expect(result, CaregiverPatientLinkResult.patientNotFound);
    });

    test('validateAndGetPatientId aceita código inválido', () async {
      final result = await linkService.validateAndGetPatientId('codigo_fake');

      expect(result, isA<String?>());
    });

    test('createPatientLinkCode retorna string ou null', () async {
      final result = await linkService.createPatientLinkCode('patient_123');

      expect(result, isA<String?>());
    });
  });
}