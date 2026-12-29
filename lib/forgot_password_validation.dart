/// Mensagens usadas no fluxo de recuperação de senha.
class ForgotPasswordValidationMessages {
  static const emailEmpty = 'Introduza o email cadastrado.';
  static const emailInvalid = 'O endereço de email não é válido.';
  static const confirmationMessage =
      'If an account exists, a recovery link has been sent';
  static const invalidEmailSnackBar = 'O endereço de email não é válido.';
  static const networkErrorSnackBar =
      'Sem ligação à internet. Verifique a sua rede.';
  static const tooManyRequestsSnackBar =
      'Demasiadas tentativas. Tente mais tarde.';
}

/// Resultado esperado após chamar [sendPasswordResetEmail].
enum PasswordResetOutcome {
  showConfirmation,
  showInvalidEmailError,
  showNetworkError,
  showTooManyRequests,
}

String? validateForgotPasswordEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return ForgotPasswordValidationMessages.emailEmpty;
  }
  if (!email.contains('@')) {
    return ForgotPasswordValidationMessages.emailInvalid;
  }
  return null;
}

PasswordResetOutcome passwordResetOutcomeForAuthCode(String? code) {
  switch (code) {
    case 'invalid-email':
      return PasswordResetOutcome.showInvalidEmailError;
    case 'network-request-failed':
      return PasswordResetOutcome.showNetworkError;
    case 'too-many-requests':
      return PasswordResetOutcome.showTooManyRequests;
    default:
      return PasswordResetOutcome.showConfirmation;
  }
}

String snackBarMessageForOutcome(PasswordResetOutcome outcome) {
  switch (outcome) {
    case PasswordResetOutcome.showInvalidEmailError:
      return ForgotPasswordValidationMessages.invalidEmailSnackBar;
    case PasswordResetOutcome.showNetworkError:
      return ForgotPasswordValidationMessages.networkErrorSnackBar;
    case PasswordResetOutcome.showTooManyRequests:
      return ForgotPasswordValidationMessages.tooManyRequestsSnackBar;
    case PasswordResetOutcome.showConfirmation:
      return ForgotPasswordValidationMessages.confirmationMessage;
  }
}

bool shouldShowPasswordResetConfirmation(PasswordResetOutcome outcome) {
  return outcome == PasswordResetOutcome.showConfirmation;
}
