class AuthFormValidators {
  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Saisissez votre adresse e-mail.';
    }
    if (!_emailRegExp.hasMatch(text)) {
      return 'Adresse e-mail invalide.';
    }
    return null;
  }

  static String? password(String? value, {required bool registration}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Saisissez votre mot de passe.';
    }
    if (registration && text.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) {
      return 'Saisissez votre nom complet.';
    }
    return null;
  }

  static String? companyName(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) {
      return 'Saisissez le nom de votre entreprise (2 caractères minimum).';
    }
    if (text.length > 120) {
      return 'Le nom de l’entreprise ne doit pas dépasser 120 caractères.';
    }
    return null;
  }
}
