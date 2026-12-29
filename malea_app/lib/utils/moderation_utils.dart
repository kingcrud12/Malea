import 'package:safe_text/safe_text.dart';

class ChatModerationService {
  /// Liste noire personnalisée (mots spécifiques fournis par l'utilisateur)
  static const List<String> _customBlacklist = [
    'sexe',
    'bite',
    'schnek',
    'doro',
    'goumin',
    'pussy',
    'dick',
    'harcelement',
    'insultes',
    'grosse',
    'gros',
    'négro',
    'négresse',
    'nègro',
    'nigger',
    'nègre',
    'chitok',
    'noich',
    'keuf',
    'poulet',
    'coke',
    'condé',
    'volaille',
    'litron',
    'beuh',
    'bedave',
    'khelouche',
    'nude',
    'nu',
    'baise',
    'foutre',
    'petasse',
    'penis',
    'vagin',
    'clito'
  ];

  /// Liste blanche (mots autorisés même si le filtre global est sensible)
  static const List<String> _whitelist = [
    'ciné', 'cine', 'soir', 'soirs', 'midi', 'nuit', 'nuits', 'amis', 'potes', 'sortir', 'social', 'bière', 'cafe', 'café'
  ];

  /// Vérifie si un message contient des mots interdits (via safe_text + liste perso)
  /// Retourne vrai si le message est valide (pas de mots interdits)
  static Future<bool> validateMessage(String text) async {
    if (text.isEmpty) return true;

    String lowerText = text.toLowerCase();

    // 0. Autoriser les GIFs de plateformes connues directement
    if (text.contains('tenor.com') || text.contains('giphy.com') || text.contains('.gif')) {
      return true;
    }

    // 1. Check against the custom list using WORD BOUNDARIES to avoid false positives (e.g., "nuit" containing "nu")
    for (var word in _customBlacklist) {
      // \b ensures we match the whole word only
      final regex = RegExp('\\b${RegExp.escape(word)}\\b', caseSensitive: false);
      if (regex.hasMatch(text)) {
        return false;
      }
    }

    // 2. Pré-check whitelist pour éviter que safe_text ne bloque des mots sociaux légitimes
    bool containsWhitelistedWord = false;
    for (var word in _whitelist) {
      if (lowerText.contains(word)) {
        containsWhitelistedWord = true;
        break;
      }
    }

    // Si le message contient UNIQUEMENT ou principalement des mots de la whitelist + texte safe,
    // on pourrait être plus souple. Mais ici on va juste checker le filtre global.
    
    // 3. Check against the global multilingual database (75+ languages)
    final bool hasBadWord = await SafeTextFilter.containsBadWord(text: text);
    
    // Si safe_text détecte un problème mais que c'est un mot de la whitelist, on valide quand même
    if (hasBadWord && containsWhitelistedWord) {
      // On vérifie si le mot problématique n'est pas DEHORS de la whitelist
      // Pour faire simple et "doux", si un mot social est présent, on est plus tolérant
      // sauf si un mot de la blacklist perso est trouvé (déjà géré en haut)
      return true; 
    }

    if (hasBadWord) return false;

    return true;
  }

  /// Pour compatibilité ou diagnostic : trouve le premier mot banni (simplifié)
  static Future<String?> findBannedWord(String text) async {
    if (text.isEmpty) return null;
    
    // Check custom list first
    for (var word in _customBlacklist) {
      if (text.toLowerCase().contains(word.toLowerCase())) {
        return word;
      }
    }

    // fallback: if not in our custom list but blocked by global filter
    if (await SafeTextFilter.containsBadWord(text: text)) {
      return "mot non autorisé (filtre global)";
    }

    return null;
  }
}
