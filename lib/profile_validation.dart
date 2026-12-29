/// Mensagens de validação exigidas nos testes de aceitação.
class ProfileValidationMessages {
  static const fullNameEmpty = 'Nome completo não pode ser vazio';
  static const invalidDateOfBirth = 'Data de nascimento inválida';
  static const updateSuccess = 'Perfil atualizado com sucesso';
}

/// Resultado da validação do formulário de perfil.
class ProfileValidationResult {
  const ProfileValidationResult({this.error});

  final String? error;

  bool get isValid => error == null;
}

ProfileValidationResult validateProfileForm({
  required String fullName,
  DateTime? dateOfBirth,
  DateTime? referenceDate,
}) {
  if (fullName.trim().isEmpty) {
    return const ProfileValidationResult(
      error: ProfileValidationMessages.fullNameEmpty,
    );
  }

  if (dateOfBirth != null) {
    final today = referenceDate ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final dobDate = DateTime(
      dateOfBirth.year,
      dateOfBirth.month,
      dateOfBirth.day,
    );
    if (dobDate.isAfter(todayDate)) {
      return const ProfileValidationResult(
        error: ProfileValidationMessages.invalidDateOfBirth,
      );
    }
  }

  return const ProfileValidationResult();
}

String formatProfileDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}
