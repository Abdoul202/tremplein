class ApplicationFormValidators {
  const ApplicationFormValidators._();

  static const int maxCoverLetterLength = 5000;

  static String? cvUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Le lien du CV est obligatoire.';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Saisissez une URL valide (http ou https).';
    }
    return null;
  }

  static String? coverLetter(String? value) {
    if ((value?.length ?? 0) > maxCoverLetterLength) {
      return 'La lettre de motivation ne doit pas dépasser 5000 caractères.';
    }
    return null;
  }
}
