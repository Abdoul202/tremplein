class InterviewFormValidators {
  const InterviewFormValidators._();

  static String? scheduledAt(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'La date est obligatoire.';
    }
    final date = DateTime.tryParse(trimmed);
    if (date == null) {
      return 'Utilisez le format ISO (YYYY-MM-DDTHH:mm).';
    }
    if (!date.isAfter(DateTime.now())) {
      return 'Choisissez une date future.';
    }
    return null;
  }

  static String? location(String? value) {
    if ((value?.length ?? 0) > 300) {
      return 'Le lieu ne doit pas dépasser 300 caractères.';
    }
    return null;
  }

  static String? note(String? value) {
    if ((value?.length ?? 0) > 2000) {
      return 'La note ne doit pas dépasser 2000 caractères.';
    }
    return null;
  }
}
