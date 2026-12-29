import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'profile_photo_service.dart';
import 'profile_validation.dart';
import 'widgets/user_avatar.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _chronicConditionsController = TextEditingController();
  final _allergiesController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _role;
  String? _email;
  Uint8List? _localPhotoBytes;
  DateTime? _dateOfBirth;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _specialtyController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _chronicConditionsController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      _role = data['role'] as String? ?? 'Patient';
      _email = data['email'] as String? ?? '';

      final photoBase64 = data['photoBase64'] as String?;
      if (photoBase64 != null && photoBase64.isNotEmpty) {
        try {
          _localPhotoBytes =
              ProfilePhotoService.instance.decodeBase64(photoBase64);
        } catch (_) {
          _localPhotoBytes = null;
        }
      }

      _nameController.text = data['name'] as String? ?? '';
      _phoneController.text = data['phone'] as String? ?? '';
      _specialtyController.text = data['specialty'] as String? ?? '';
      _weightController.text = data['weight']?.toString() ?? '';
      _heightController.text = data['height']?.toString() ?? '';
      _chronicConditionsController.text =
          data['chronicConditions'] as String? ?? '';
      _allergiesController.text = data['allergies'] as String? ?? '';
      final dob = data['dateOfBirth'];
      if (dob is Timestamp) {
        _dateOfBirth = dob.toDate();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    XFile? file;
    try {
      file = await ProfilePhotoService.instance.pickFromGallery();
    } catch (e) {
      debugPrint('[EditProfilePage] Erro ao escolher imagem: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível abrir a galeria: $e')),
        );
      }
      return;
    }

    if (file == null || !mounted) return;

    Uint8List bytes;
    try {
      bytes = await ProfilePhotoService.instance.readImageBytes(file);
    } catch (e) {
      debugPrint('[EditProfilePage] Erro ao ler imagem: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível ler a imagem: $e')),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _localPhotoBytes = bytes;
      _isUploadingPhoto = true;
    });

    try {
      final photoBase64 =
          ProfilePhotoService.instance.encodeForFirestore(bytes);
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'photoBase64': photoBase64,
        'photoUrl': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil atualizada.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('[EditProfilePage] Erro ao enviar foto: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar foto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _pickDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(1990, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  Future<void> _save() async {
    final validation = validateProfileForm(
      fullName: _nameController.text,
      dateOfBirth: _dateOfBirth,
    );
    if (!validation.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation.error!),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isSaving = true);
    try {
      final updates = <String, dynamic>{
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_role == 'Doctor') {
        updates['specialty'] = _specialtyController.text.trim();
      }

      if (_role == 'Patient') {
        updates['weight'] = _weightController.text.trim();
        updates['height'] = _heightController.text.trim();
        updates['chronicConditions'] = _chronicConditionsController.text.trim();
        updates['allergies'] = _allergiesController.text.trim();
        if (_dateOfBirth != null) {
          updates['dateOfBirth'] = Timestamp.fromDate(_dateOfBirth!);
        } else {
          updates['dateOfBirth'] = FieldValue.delete();
        }
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).update(updates);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(ProfileValidationMessages.updateSuccess),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  bool get _isPatient => _role == 'Patient';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: const Text('O Meu Perfil'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        UserAvatar(
                          photoBytes: _localPhotoBytes,
                          displayName: _nameController.text.isEmpty
                              ? '?'
                              : _nameController.text,
                          radius: 52,
                          backgroundColor: const Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                        ),
                        if (_isUploadingPhoto)
                          const SizedBox(
                            width: 104,
                            height: 104,
                            child: ColoredBox(
                              color: Colors.black38,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: _isUploadingPhoto ? null : _pickAndUploadPhoto,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Alterar foto (galeria)'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nome completo',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(_email ?? ''),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefone',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  if (_role == 'Doctor') ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _specialtyController,
                      decoration: const InputDecoration(
                        labelText: 'Especialidade',
                        prefixIcon: Icon(Icons.medical_services_outlined),
                      ),
                    ),
                  ],
                  if (_isPatient) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Perfil de saúde',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _weightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Peso (kg)',
                        prefixIcon: Icon(Icons.monitor_weight_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _heightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Altura (cm)',
                        prefixIcon: Icon(Icons.height),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Data de nascimento'),
                      subtitle: Text(
                        _dateOfBirth == null
                            ? 'Selecionar data'
                            : formatProfileDate(_dateOfBirth!),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _pickDateOfBirth,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _chronicConditionsController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Doenças crónicas',
                        prefixIcon: Icon(Icons.healing_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _allergiesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Alergias',
                        prefixIcon: Icon(Icons.warning_amber_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1976D2),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Guardar'),
                  ),
                ],
              ),
            ),
    );
  }
}
