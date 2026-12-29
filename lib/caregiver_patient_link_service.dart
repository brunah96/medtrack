import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum CaregiverPatientLinkResult {
  success,
  alreadyLinked,
  patientNotFound,
  invalidPatientRole,
  caregiverNotFound,
  invalidCaregiverRole,
  unknownError,
}

class CaregiverPatientLinkService {
  CaregiverPatientLinkService._();
  static final CaregiverPatientLinkService instance = CaregiverPatientLinkService._();

  /// Gera um código de link único para o paciente
  String _generateLinkCode() {
    return DateTime.now().millisecondsSinceEpoch.toString().substring(5);
  }

  /// Cria um código de link para um paciente (gerado automaticamente)
  Future<String?> createPatientLinkCode(String patientId) async {
    try {
      final linkCode = _generateLinkCode();
      
      await FirebaseFirestore.instance
          .collection('patientLinkCodes')
          .doc(linkCode)
          .set({
            'patientId': patientId,
            'createdAt': FieldValue.serverTimestamp(),
            'active': true,
          });

      debugPrint('[CaregiverPatientLinkService] Link code criado: $linkCode para paciente $patientId');
      return linkCode;
    } catch (e) {
      debugPrint('[CaregiverPatientLinkService] Erro ao criar link code: $e');
      return null;
    }
  }

  /// Valida e retorna o patientId de um código de link
  Future<String?> validateAndGetPatientId(String linkCode) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('patientLinkCodes')
          .doc(linkCode.trim())
          .get();

      if (!doc.exists) {
        debugPrint('[CaregiverPatientLinkService] Código de link não encontrado: $linkCode');
        return null;
      }

      final data = doc.data();
      final isActive = data?['active'] as bool? ?? false;

      if (!isActive) {
        debugPrint('[CaregiverPatientLinkService] Código de link inativo: $linkCode');
        return null;
      }

      final patientId = data?['patientId'] as String?;
      debugPrint('[CaregiverPatientLinkService] Código validado: $linkCode → $patientId');
      return patientId;
    } catch (e) {
      debugPrint('[CaregiverPatientLinkService] Erro ao validar link code: $e');
      return null;
    }
  }

  Future<String?> getPatientIdByEmail(String email) async {
    final trimmedEmail = email.trim();
    debugPrint('[DEBUG] Buscando paciente com email: "$trimmedEmail"');
    
    if (trimmedEmail.isEmpty) {
      debugPrint('[DEBUG] Email vazio!');
      return null;
    }

    final lowercaseEmail = trimmedEmail.toLowerCase();

    try {
      // Busca exata por email
      debugPrint('[DEBUG] Tentando busca exata: email = "$trimmedEmail"');
      final exactSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: trimmedEmail)
          .get();

      debugPrint('[DEBUG] Resultados da busca exata: ${exactSnapshot.docs.length} documentos encontrados');
      
      for (final doc in exactSnapshot.docs) {
        final patientData = doc.data();
        final role = patientData['role'] as String? ?? '';
        final foundEmail = patientData['email'] ?? '';
        
        debugPrint('[DEBUG] Doc ${doc.id}: email="$foundEmail", role="$role"');

        if (role == 'Patient') {
          debugPrint('[CaregiverPatientLinkService] ✓ Email validado: $trimmedEmail → ${doc.id}');
          return doc.id;
        }
      }

      // Busca por emailLowercase como fallback
      debugPrint('[DEBUG] Tentando busca por emailLowercase: "$lowercaseEmail"');
      try {
        final lowercaseSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('emailLowercase', isEqualTo: lowercaseEmail)
            .get();

        debugPrint('[DEBUG] Resultados da busca lowercase: ${lowercaseSnapshot.docs.length} documentos encontrados');
        
        for (final doc in lowercaseSnapshot.docs) {
          final patientData = doc.data();
          final role = patientData['role'] as String? ?? '';

          debugPrint('[DEBUG] Doc ${doc.id} (lowercase search): role="$role"');
          
          if (role == 'Patient') {
            debugPrint('[CaregiverPatientLinkService] ✓ Email validado (lowercase): $trimmedEmail → ${doc.id}');
            return doc.id;
          }
        }
      } catch (e) {
        debugPrint('[DEBUG] ⚠ emailLowercase query falhou: $e');
      }

      // Scan de todos os pacientes como fallback final
      debugPrint('[DEBUG] Fazendo legacy scan de todos os pacientes...');
      final allPatientsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Patient')
          .get();

      debugPrint('[DEBUG] Total de pacientes na coleção: ${allPatientsSnapshot.docs.length}');
      
      for (final doc in allPatientsSnapshot.docs) {
        final patientData = doc.data();
        final emailField = (patientData['email'] as String?)?.trim().toLowerCase();
        final emailLowerField = (patientData['emailLowercase'] as String?)?.trim().toLowerCase();

        debugPrint('[DEBUG] Legacy scan - Doc ${doc.id}: email="$emailField", emailLowercase="$emailLowerField"');
        
        if (emailField == lowercaseEmail || emailLowerField == lowercaseEmail) {
          if ((patientData['emailLowercase'] as String?)?.isEmpty ?? true) {
            await doc.reference.update({'emailLowercase': lowercaseEmail});
          }

          debugPrint('[CaregiverPatientLinkService] ✓ Email validado (legacy scan): $trimmedEmail → ${doc.id}');
          return doc.id;
        }
      }

      debugPrint('[DEBUG] ✗ Email não encontrado em nenhuma busca: $trimmedEmail');
      return null;
    } catch (e) {
      debugPrint('[DEBUG] ✗ Erro ao buscar paciente por email: $e');
      return null;
    }
  }

  Future<CaregiverPatientLinkResult> linkPatientToCaregiver({
    required String patientId,
    required String caregiverId,
  }) async {
    debugPrint('[DEBUG] === Verificando dados ===');
    debugPrint('[DEBUG] Patient ID: $patientId, Caregiver ID: $caregiverId');
    
    try {
      // Verifica se o paciente existe
      debugPrint('[DEBUG] Buscando paciente: $patientId');
      final patientDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .get();

      if (!patientDoc.exists) {
        debugPrint('[DEBUG] ✗ Paciente não existe: $patientId');
        return CaregiverPatientLinkResult.patientNotFound;
      }

      final patientData = patientDoc.data() ?? {};
      final patientRole = patientData['role'] as String? ?? '';
      debugPrint('[DEBUG] Paciente encontrado. Role: "$patientRole"');
      
      if (patientRole != 'Patient') {
        debugPrint('[DEBUG] ✗ Usuário não é paciente. Role: "$patientRole"');
        return CaregiverPatientLinkResult.invalidPatientRole;
      }

      // Verifica se o cuidador existe
      debugPrint('[DEBUG] Buscando cuidador: $caregiverId');
      final caregiverDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(caregiverId)
          .get();

      if (!caregiverDoc.exists) {
        debugPrint('[DEBUG] ✗ Cuidador não existe: $caregiverId');
        return CaregiverPatientLinkResult.caregiverNotFound;
      }

      final caregiverData = caregiverDoc.data() ?? {};
      final caregiverRole = caregiverData['role'] as String? ?? '';
      debugPrint('[DEBUG] Cuidador encontrado. Role: "$caregiverRole"');
      
      if (caregiverRole != 'Caregiver') {
        debugPrint('[DEBUG] ✗ Usuário não é cuidador. Role: "$caregiverRole"');
        return CaregiverPatientLinkResult.invalidCaregiverRole;
      }

      final currentPatientIds = List<String>.from(caregiverData['patientIds'] ?? []);
      debugPrint('[DEBUG] Pacientes atuais do cuidador: $currentPatientIds');
      
      if (currentPatientIds.contains(patientId)) {
        debugPrint('[DEBUG] ✗ Paciente já vinculado ao cuidador');
        return CaregiverPatientLinkResult.alreadyLinked;
      }

      // Adiciona o cuidador à lista de cuidadores do paciente
      debugPrint('[DEBUG] Adicionando cuidador aos caregiverIds do paciente...');
      final patientRef = FirebaseFirestore.instance.collection('users').doc(patientId);
      
      await patientRef.update({
        'caregiverIds': FieldValue.arrayUnion([caregiverId]),
      });

      // Adiciona o paciente à lista de pacientes do cuidador
      debugPrint('[DEBUG] Adicionando paciente aos patientIds do cuidador...');
      final caregiverRef = FirebaseFirestore.instance.collection('users').doc(caregiverId);
      
      await caregiverRef.update({
        'patientIds': FieldValue.arrayUnion([patientId]),
      });

      debugPrint('[DEBUG] ✓ Paciente $patientId associado ao cuidador $caregiverId com sucesso!');
      return CaregiverPatientLinkResult.success;
    } catch (e) {
      debugPrint('[DEBUG] ✗ Erro ao associar: $e');
      return CaregiverPatientLinkResult.unknownError;
    }
  }

  Future<CaregiverPatientLinkResult> linkPatientByEmail({
    required String email,
    required String caregiverId,
  }) async {
    final trimmedEmail = email.trim();
    debugPrint('[DEBUG] ====== INICIANDO LINK POR EMAIL ======');
    debugPrint('[DEBUG] Email: "$trimmedEmail"');
    debugPrint('[DEBUG] Caregiver ID: "$caregiverId"');
    
    if (trimmedEmail.isEmpty) {
      debugPrint('[DEBUG] ✗ Email vazio!');
      return CaregiverPatientLinkResult.patientNotFound;
    }

    try {
      debugPrint('[DEBUG] Buscando paciente por email...');
      final patientId = await getPatientIdByEmail(trimmedEmail);
      
      if (patientId == null) {
        debugPrint('[DEBUG] ✗ Paciente não encontrado com email: $trimmedEmail');
        return CaregiverPatientLinkResult.patientNotFound;
      }

      debugPrint('[DEBUG] ✓ Paciente encontrado: $patientId');
      debugPrint('[DEBUG] Linkando paciente ao cuidador...');
      
      final result = await linkPatientToCaregiver(
        patientId: patientId,
        caregiverId: caregiverId,
      );
      
      debugPrint('[DEBUG] ✓ Resultado do link: $result');
      return result;
    } catch (e) {
      debugPrint('[DEBUG] ✗ Exceção ao associar paciente por email: $e');
      return CaregiverPatientLinkResult.unknownError;
    }
  }

  /// Obtém todos os pacientes de um cuidador
  Future<List<Map<String, dynamic>>> getPatientsByCaregiver(String caregiverId) async {
    try {
      final caregiverDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(caregiverId)
          .get();

      if (!caregiverDoc.exists) {
        return [];
      }

      final patientIds = List<String>.from(caregiverDoc.data()?['patientIds'] ?? []);
      
      if (patientIds.isEmpty) {
        return [];
      }

      // Busca os dados de cada paciente
      final patients = <Map<String, dynamic>>[];
      
      for (final patientId in patientIds) {
        final patientDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(patientId)
            .get();

        if (patientDoc.exists) {
          final patientData = patientDoc.data() ?? {};
          patientData['patientId'] = patientId;
          patients.add(patientData);
        }
      }

      return patients;
    } catch (e) {
      debugPrint('[CaregiverPatientLinkService] Erro ao buscar pacientes: $e');
      return [];
    }
  }

  /// Remove um paciente do cuidador
  Future<bool> unlinkPatientFromCaregiver({
    required String patientId,
    required String caregiverId,
  }) async {
    try {
      // Remove o cuidador da lista do paciente
      await FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .update({
            'caregiverIds': FieldValue.arrayRemove([caregiverId]),
          });

      // Remove o paciente da lista do cuidador
      await FirebaseFirestore.instance
          .collection('users')
          .doc(caregiverId)
          .update({
            'patientIds': FieldValue.arrayRemove([patientId]),
          });

      debugPrint('[CaregiverPatientLinkService] Paciente $patientId desassociado do cuidador $caregiverId');
      return true;
    } catch (e) {
      debugPrint('[CaregiverPatientLinkService] Erro ao desassociar paciente: $e');
      return false;
    }
  }

  /// Obtém status rápido de um paciente (próxima dose, alertas)
  Future<Map<String, dynamic>> getPatientQuickStatus(String patientId) async {
    try {
      final prescriptionsRef = FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .collection('prescriptions');

      final activePrescriptions = await prescriptionsRef
          .where('active', isEqualTo: true)
          .get();

      int totalMissedAlerts = 0;
      DateTime? nextDueTime;

      // Conta alertas não resolvidos e calcula próximo horário
      for (final prescriptionDoc in activePrescriptions.docs) {
        final prescriptionData = prescriptionDoc.data();
        final times = List<String>.from(prescriptionData['times'] ?? []);

        for (final time in times) {
          final scheduledTime = _parseTime(time);
          if (scheduledTime != null) {
            if (nextDueTime == null || scheduledTime.isBefore(nextDueTime)) {
              nextDueTime = scheduledTime;
            }
          }
        }
      }

      // Conta alertas não resolvidos
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      final missedAlerts = await FirebaseFirestore.instance
          .collection('medicationAlerts')
          .where('patientId', isEqualTo: patientId)
          .where('caregiverId', isEqualTo: currentUserId)
          .where('resolved', isEqualTo: false)
          .get();

      totalMissedAlerts = missedAlerts.docs.length;

      return {
        'totalMissedAlerts': totalMissedAlerts,
        'nextDueTime': nextDueTime,
        'activePrescriptions': activePrescriptions.docs.length,
      };
    } catch (e) {
      debugPrint('[CaregiverPatientLinkService] Erro ao obter status do paciente: $e');
      return {
        'totalMissedAlerts': 0,
        'nextDueTime': null,
        'activePrescriptions': 0,
      };
    }
  }

  /// Parse tempo no formato HH:MM
  DateTime? _parseTime(String timeString) {
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return null;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);

      if (hour == null || minute == null) return null;

      final now = DateTime.now();
      var scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);

      // Se já passou, retorna para amanhã
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      return scheduledTime;
    } catch (e) {
      return null;
    }
  }
}
