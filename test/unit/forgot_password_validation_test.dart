import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/forgot_password_validation.dart';

void main() {
  group('validateForgotPasswordEmail', () {
    test('rejeita email vazio', () {
      expect(
        validateForgotPasswordEmail('   '),
        ForgotPasswordValidationMessages.emailEmpty,
      );
    });

    test('rejeita email sem @', () {
      expect(
        validateForgotPasswordEmail('emailinvalido.com'),
        ForgotPasswordValidationMessages.emailInvalid,
      );
    });

    test('aceita email válido', () {
      expect(validateForgotPasswordEmail('patient@gmail.com'), isNull);
    });
  });

  group('passwordResetOutcomeForAuthCode', () {
    test('invalid-email devolve erro de email inválido', () {
      expect(
        passwordResetOutcomeForAuthCode('invalid-email'),
        PasswordResetOutcome.showInvalidEmailError,
      );
    });

    test('network-request-failed devolve erro de rede', () {
      expect(
        passwordResetOutcomeForAuthCode('network-request-failed'),
        PasswordResetOutcome.showNetworkError,
      );
    });

    test('too-many-requests devolve erro de limite', () {
      expect(
        passwordResetOutcomeForAuthCode('too-many-requests'),
        PasswordResetOutcome.showTooManyRequests,
      );
    });

    test('user-not-found mostra confirmação genérica', () {
      expect(
        passwordResetOutcomeForAuthCode('user-not-found'),
        PasswordResetOutcome.showConfirmation,
      );
    });

    test('sucesso mostra confirmação genérica', () {
      expect(
        passwordResetOutcomeForAuthCode(null),
        PasswordResetOutcome.showConfirmation,
      );
    });
  });

  group('shouldShowPasswordResetConfirmation', () {
    test('confirmação só para outcome de sucesso', () {
      expect(
        shouldShowPasswordResetConfirmation(
          PasswordResetOutcome.showConfirmation,
        ),
        isTrue,
      );
      expect(
        shouldShowPasswordResetConfirmation(
          PasswordResetOutcome.showInvalidEmailError,
        ),
        isFalse,
      );
    });
  });

  group('snackBarMessageForOutcome', () {
    test('usa mensagem do acceptance test no sucesso', () {
      expect(
        snackBarMessageForOutcome(PasswordResetOutcome.showConfirmation),
        ForgotPasswordValidationMessages.confirmationMessage,
      );
    });
  });
}
