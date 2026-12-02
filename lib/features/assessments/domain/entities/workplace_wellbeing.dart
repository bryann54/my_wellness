bool isWorkplaceWellbeingAssessment({
  required String slug,
  required String category,
  required String title,
}) {
  final normalizedSlug = slug.trim().toLowerCase();
  final normalizedCategory = category.trim().toLowerCase();
  return normalizedSlug == 'corporate-wellbeing' ||
      normalizedSlug.startsWith('corporate-wellbeing-') ||
      normalizedSlug == 'workplace-wellbeing' ||
      normalizedSlug.startsWith('workplace-wellbeing-') ||
      const {
        'workplace',
        'workplace wellbeing',
        'workplace-wellbeing',
        'workplace_wellbeing',
      }.contains(normalizedCategory) ||
      title.toLowerCase().contains('workplace wellbeing');
}
