import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/reuse_prescription_logic.dart';

void main() {
  group('reusableTemplateFromData', () {
    test('extrai template válido', () {
      final template = reusableTemplateFromData({
        'medicationName': 'Brufen',
        'dosage': '1 comprimido',
        'days': ['Seg', 'Qua'],
        'times': ['08:00', '20:00'],
      });

      expect(template, isNotNull);
      expect(template!.medicationName, 'Brufen');
      expect(template.dosage, '1 comprimido');
      expect(template.days, ['Seg', 'Qua']);
      expect(template.times, ['08:00', '20:00']);
    });

    test('retorna null se medicamento vazio', () {
      expect(
        reusableTemplateFromData({
          'medicationName': '',
          'dosage': '1 comprimido',
          'days': ['Seg'],
        }),
        isNull,
      );
    });

    test('usa horário padrão se times vazio', () {
      final template = reusableTemplateFromData({
        'medicationName': 'Brufen',
        'dosage': '1 comprimido',
        'days': ['Seg'],
        'times': [],
      });

      expect(template?.times, ['08:00']);
    });
  });

  group('hasReusablePrescriptions', () {
    test('true quando existe prescrição reutilizável', () {
      expect(
        hasReusablePrescriptions([
          {'medicationName': 'A', 'dosage': '1', 'days': ['Seg']},
        ]),
        isTrue,
      );
    });

    test('false quando lista vazia', () {
      expect(hasReusablePrescriptions([]), isFalse);
    });
  });

  group('ReusePrescriptionMessages', () {
    test('mensagem de vazio conforme acceptance test', () {
      expect(
        ReusePrescriptionMessages.noPreviousAvailable,
        'Nenhuma prescrição anterior disponível',
      );
    });
  });
}
