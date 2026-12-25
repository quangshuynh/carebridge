/// The word a person uses for themselves in suggested Vietnamese phrases.
///
/// Vietnamese has no neutral "I": the right word depends on age and on who
/// is listening. CareBridge never guesses one. Until a caregiver picks a
/// word, suggested phrases leave it out, which is also natural.
///
/// Ids are part of the saved format and never change.
enum VietnameseSelf {
  omitted('none', ''),
  con('con', 'con', isJunior: true),
  em('em', 'em', isJunior: true),
  chau('chau', 'cháu', isJunior: true),
  anh('anh', 'anh'),
  chi('chi', 'chị'),
  minh('minh', 'mình'),
  toi('toi', 'tôi');

  const VietnameseSelf(this.id, this.word, {this.isJunior = false});
  final String id;
  final String word;

  /// Speaking to someone older, where answers politely begin with "dạ".
  final bool isJunior;

  static VietnameseSelf? byId(String id) {
    for (final self in values) {
      if (self.id == id) return self;
    }
    return null;
  }

  /// Fills a suggested phrase: `{self}` becomes [word], and `{da}` becomes
  /// the polite "dạ" where it fits or nothing. The result starts with a
  /// capital letter.
  String fill(String template) {
    final filled = template
        .replaceAll('{self}', word)
        .replaceAll('{da}', isJunior ? 'dạ' : '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return filled.isEmpty
        ? filled
        : filled[0].toUpperCase() + filled.substring(1);
  }
}
