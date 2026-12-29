import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/validator_utils.dart';
import '../models/discover_post_model.dart';
import '../providers/auth_provider.dart';
import '../providers/discover_provider.dart';
import '../services/places_service.dart';
import '../config/app_config.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _spotNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _reviewController = TextEditingController();
  double _rating = 5.0;
  bool _isSubmitting = false;
  
  // Images
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  // Autocomplete
  List<String> _addressSuggestions = [];
  bool _isSearchingAddress = false;
  final PlacesService _placesService = PlacesService(apiKey: AppConfig.googlePlacesApiKey);

  @override
  void dispose() {
    _spotNameController.dispose();
    _addressController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((img) => File(img.path)));
      });
    }
  }

  Future<void> _onAddressChanged(String query) async {
    if (query.length < 3) {
      setState(() => _addressSuggestions = []);
      return;
    }

    setState(() => _isSearchingAddress = true);
    final suggestions = await _placesService.getAutocomplete(query);
    setState(() {
      _addressSuggestions = suggestions;
      _isSearchingAddress = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final discover = Provider.of<DiscoverProvider>(context, listen: false);

      final post = DiscoverPostModel(
        id: '', 
        userId: auth.user!.uid,
        userName: auth.user!.pseudo ?? auth.user!.firstname,
        userAvatar: auth.user!.photoUrl,
        spotName: _spotNameController.text.trim(),
        address: _addressController.text.trim(),
        review: _reviewController.text.trim(),
        rating: _rating,
        status: 'pending',
        timestamp: DateTime.now(),
      );

      await discover.createPost(post, _selectedImages);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Column(
              children: [
                Icon(Icons.verified_user_rounded, color: Colors.black, size: 48),
                SizedBox(height: 16),
                Text(
                  'Post en cours d\'examen',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            content: const Text(
              'Votre publication a bien été reçue ! ✨\n\nPour garantir une expérience positive et sécurisée sur Malea, chaque post est modéré avant publication afin d\'éviter la diffusion de discours haineux, diffamatoires ou inappropriés.\n\nMerci de votre patience ! 🙏',
              textAlign: TextAlign.center,
              style: TextStyle(height: 1.5),
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // Close dialog
                    Navigator.pop(context); // Back to Discover feed
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Compris !', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Partager un lieu', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Qu\'avez-vous découvert ? 🌟',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _spotNameController,
                label: 'Nom du lieu',
                hint: 'Ex: Le Petit Café, Parc des Buttes...',
                icon: Icons.storefront_rounded,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(ValidatorUtils.basicSanitizationRegex),
                ],
                validator: (v) => ValidatorUtils.validateText(v, minLength: 3),
              ),
              const SizedBox(height: 16),
              _buildAddressField(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _reviewController,
                label: 'Votre avis',
                hint: 'Dites-en plus sur votre expérience...',
                icon: Icons.rate_review_outlined,
                maxLines: 4,
                validator: (v) => ValidatorUtils.validateText(v, minLength: 10),
              ),
              const SizedBox(height: 24),
              const Text('Photos (Optionnel)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 12),
              _buildImageSelector(),
              const SizedBox(height: 24),
              const Text('Votre note', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 8),
              _buildRatingSelector(),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Publier pour modération', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Adresse', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _addressController,
          onChanged: _onAddressChanged,
          decoration: InputDecoration(
            hintText: 'Ex: 12 rue de Rivoli, Paris',
            prefixIcon: const Icon(Icons.location_on_outlined, color: Colors.grey),
            suffixIcon: _isSearchingAddress ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)) : null,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey[200]!)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black, width: 1.5)),
          ),
          validator: (v) => v!.isEmpty ? 'Veuillez entrer l\'adresse' : null,
        ),
        if (_addressSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _addressSuggestions.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(_addressSuggestions[index], style: const TextStyle(fontSize: 14)),
                  onTap: () {
                    setState(() {
                      _addressController.text = _addressSuggestions[index];
                      _addressSuggestions = [];
                    });
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildImageSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          InkWell(
            onTap: _pickImages,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid),
              ),
              child: const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
            ),
          ),
          ...List.generate(_selectedImages.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(_selectedImages[index], width: 100, height: 100, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black.withOpacity(0.6),
                      child: IconButton(
                        icon: const Icon(Icons.close, size: 14, color: Colors.white),
                        padding: EdgeInsets.zero,
                        onPressed: () => setState(() => _selectedImages.removeAt(index)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.grey),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.black, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRatingSelector() {
    return Row(
      children: List.generate(5, (index) {
        return IconButton(
          onPressed: () => setState(() => _rating = index + 1.0),
          icon: Icon(
            index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
            color: index < _rating ? Colors.amber[700] : Colors.grey[300],
            size: 36,
          ),
        );
      }),
    );
  }
}
