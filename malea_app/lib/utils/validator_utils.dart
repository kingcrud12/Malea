import 'package:flutter/services.dart';

class ValidatorUtils {
  // Regex patterns
  static final RegExp nameRegex = RegExp(r"^[a-zA-ZàâäéèêëïîôöùûüçÀÂÄÉÈÊËÏÎÔÖÙÛÜÇ '-]+$");
  static final RegExp emailRegex = RegExp(r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$");
  static final RegExp phoneRegex = RegExp(r'^(?:0[1-9][0-9]{8}|(?:\+|00)[1-9][0-9]{6,14})$');
  static final RegExp digitsOnlyRegex = RegExp(r'^[0-9]+$');
  static final RegExp basicSanitizationRegex = RegExp(r'[<>]');
  static final RegExp pseudoRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');

  // Input Formatters
  static List<TextInputFormatter> nameFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-ZàâäéèêëïîôöùûüçÀÂÄÉÈÊËÏÎÔÖÙÛÜÇ '-]")),
  ];

  static List<TextInputFormatter> emailFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z0-9@._+-]")),
  ];

  static List<TextInputFormatter> phoneFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
  ];

  static List<TextInputFormatter> ageFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(3),
  ];
  
  static List<TextInputFormatter> pseudoFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
    LengthLimitingTextInputFormatter(20),
  ];

  // Validators
  static String? validateName(String? value, {String label = 'Ce champ'}) {
    if (value == null || value.trim().isEmpty) return '$label est requis';
    if (!nameRegex.hasMatch(value)) return 'Caractères non autorisés';
    if (value.trim().length < 2) return 'Minimum 2 caractères';
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'E-mail requis';
    if (!emailRegex.hasMatch(value)) return 'E-mail invalide';
    return null;
  }

  static String? validateAge(String? value) {
    if (value == null || value.trim().isEmpty) return 'Âge requis';
    final age = int.tryParse(value);
    if (age == null || age < 13 || age > 110) return 'Âge invalide (13-110)';
    return null;
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Numéro requis';
    final cleanValue = value.replaceAll(RegExp(r'\s+'), '');
    if (!phoneRegex.hasMatch(cleanValue)) {
      if (cleanValue.startsWith('0')) return 'Numéro français invalide (10 chiffres attendus)';
      return 'Numéro international invalide (ex: +33...)';
    }
    return null;
  }

  static String? validateText(String? value, {int minLength = 1}) {
    if (value == null || value.trim().isEmpty) return 'Ce champ est requis';
    if (value.contains('<script') || value.contains('javascript:')) return 'Contenu non autorisé';
    if (value.length < minLength) return 'Minimum $minLength caractères';
    return null;
  }

  static String? validatePseudo(String? value) {
    if (value == null || value.trim().isEmpty) return 'Pseudo requis';
    final trimmed = value.trim();
    if (trimmed.length < 3) return 'Minimum 3 caractères';
    if (trimmed.length > 20) return 'Maximum 20 caractères';
    if (!pseudoRegex.hasMatch(trimmed)) return 'Caractères autorisés : lettres, chiffres et _';
    return null;
  }

  // Sanitization helper
  static String sanitize(String text) {
    return text.replaceAll(basicSanitizationRegex, '');
  }
}
