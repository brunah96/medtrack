/// Mensagens e constantes do catálogo de fotos de medicamentos.
class MedicationPhotoCatalogMessages {
  MedicationPhotoCatalogMessages._();

  static const addEditMedicationTitle = 'Adicionar/Editar Foto do Medicamento';
  static const capturePhotoButton = 'Capturar Foto';
  static const cameraPermissionDenied =
      'Acesso à câmera negado. Por favor, permita o acesso para capturar fotos dos medicamentos.';
  static const openSettings = 'Abrir configurações';
  static const photoCatalogSection = 'Catálogo de Fotos de Medicamentos';
  static const tapToEnlarge = 'Toque para ampliar';
}

/// Campo Firestore onde a foto do medicamento é guardada.
const String medicationPhotoBase64Field = 'photoBase64';
