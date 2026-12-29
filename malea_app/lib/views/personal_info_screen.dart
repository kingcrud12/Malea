import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../utils/validator_utils.dart';
import '../providers/auth_provider.dart';

class PersonalInfoScreen extends StatelessWidget {
  const PersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    void showEditDialog({
      required String title,
      required String currentValue,
      required Future<void> Function(String) onSave,
      TextInputType keyboardType = TextInputType.text,
      List<TextInputFormatter>? inputFormatters,
      String? Function(String?)? validator,
    }) {
      final controller = TextEditingController(text: currentValue);
      final formKey = GlobalKey<FormState>();
      bool isSaving = false;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                keyboardType: keyboardType,
                autofocus: true,
                enabled: !isSaving,
                inputFormatters: inputFormatters,
                validator: validator,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(context),
                child: const Text('Annuler', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                onPressed: isSaving ? null : () async {
                  if (!formKey.currentState!.validate()) return;
                  
                  final newValue = controller.text.trim();
                  if (newValue == currentValue) {
                    Navigator.pop(context);
                    return;
                  }

                  setState(() => isSaving = true);
                  try {
                    await onSave(newValue);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      setState(() => isSaving = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Erreur lors de la sauvegarde : $e")),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  minimumSize: const Size(100, 45),
                ),
                child: isSaving 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Informations personnelles',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Photo Section
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: authProvider.isLoading 
                        ? const Center(child: CircularProgressIndicator(color: Colors.black))
                        : (user?.photoUrl != null 
                            ? Image.network(user!.photoUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(color: Colors.grey[100], child: const Icon(Icons.person, size: 60, color: Colors.grey)))
                            : Container(color: Colors.grey[100], child: const Icon(Icons.person, size: 60, color: Colors.grey))),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => _pickImage(context, authProvider),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoTile(
                    title: 'Pseudo (unique)',
                    value: user?.pseudo ?? 'Choisir un pseudo',
                    onTap: () => showEditDialog(
                      title: 'Modifier le pseudo',
                      currentValue: user?.pseudo ?? '',
                      inputFormatters: ValidatorUtils.pseudoFormatters,
                      validator: ValidatorUtils.validatePseudo,
                      onSave: (val) => authProvider.updateProfile(pseudo: val),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Prénom',
                    value: user?.firstname ?? 'Non renseigné',
                    onTap: () => showEditDialog(
                      title: 'Modifier le prénom',
                      currentValue: user?.firstname ?? '',
                      inputFormatters: ValidatorUtils.nameFormatters,
                      validator: (v) => ValidatorUtils.validateName(v, label: 'Le prénom'),
                      onSave: (val) => authProvider.updateProfile(firstname: val),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Nom',
                    value: user?.lastname ?? 'Non renseigné',
                    onTap: () => showEditDialog(
                      title: 'Modifier le nom',
                      currentValue: user?.lastname ?? '',
                      inputFormatters: ValidatorUtils.nameFormatters,
                      validator: (v) => ValidatorUtils.validateName(v, label: 'Le nom'),
                      onSave: (val) => authProvider.updateProfile(lastname: val),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Email',
                    value: user?.email ?? 'Non renseigné',
                    onTap: () {}, // Email is usually managed differently (locked)
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Téléphone',
                    value: user?.phoneNumber ?? 'Ajouter un numéro',
                    onTap: () => showEditDialog(
                      title: 'Modifier le téléphone',
                      currentValue: user?.phoneNumber ?? '',
                      keyboardType: TextInputType.phone,
                      inputFormatters: ValidatorUtils.phoneFormatters,
                      validator: ValidatorUtils.validatePhone,
                      onSave: (val) => authProvider.updateProfile(phoneNumber: val),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Genre',
                    value: user?.gender ?? 'M',
                    onTap: () => showEditDialog(
                      title: 'Modifier le genre',
                      currentValue: user?.gender ?? 'M',
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[MFO]')),
                        LengthLimitingTextInputFormatter(1),
                      ],
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
                      onSave: (val) => authProvider.updateProfile(gender: val),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildInfoTile(
                    title: 'Âge',
                    value: user?.age?.toString() ?? 'Non renseigné',
                    onTap: () => showEditDialog(
                      title: 'Modifier l\'âge',
                      currentValue: user?.age?.toString() ?? '',
                      keyboardType: TextInputType.number,
                      inputFormatters: ValidatorUtils.ageFormatters,
                      validator: ValidatorUtils.validateAge,
                      onSave: (val) => authProvider.updateProfile(age: int.tryParse(val)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      title: Text(
        title,
        style: TextStyle(
          color: Colors.grey[500],
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.black),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  Future<void> _pickImage(BuildContext context, AuthProvider authProvider) async {
    final picker = ImagePicker();
    
    // Show a bottom sheet to choose source
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galerie'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Appareil photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      
      if (image != null) {
        await authProvider.updateProfileImage(File(image.path));
      }
    }
  }
}
