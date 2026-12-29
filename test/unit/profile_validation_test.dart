import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/profile_validation.dart';

void main() {
  group('validateProfileForm', () {
    test('rejeita nome vazio', () {
      final result = validateProfileForm(fullName: '   ');
      expect(result.isValid, isFalse);
      expect(result.error, ProfileValidationMessages.fullNameEmpty);
    });

    test('rejeita data de nascimento no futuro', () {
      final result = validateProfileForm(
        fullName: 'Ana Silva',
        dateOfBirth: DateTime(2030, 1, 1),
        referenceDate: DateTime(2026, 5, 19),
      );
      expect(result.isValid, isFalse);
      expect(result.error, ProfileValidationMessages.invalidDateOfBirth);
    });

    test('aceita perfil válido', () {
      final result = validateProfileForm(
        fullName: 'Ana Silva',
        dateOfBirth: DateTime(1990, 5, 10),
        referenceDate: DateTime(2026, 5, 19),
      );
      expect(result.isValid, isTrue);
    });
  });
}
