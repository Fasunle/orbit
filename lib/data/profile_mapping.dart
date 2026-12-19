/// Translates between the app's labels (from the mockups) and the API's
/// vocabulary. Kept pure so it is easy to test.
abstract final class ProfileMapping {
  /// "I am": the API stores `male` / `female` only. "Another option" is
  /// left unset.
  static String? sexFor(String gender) => switch (gender) {
        'Woman' => 'female',
        'Man' => 'male',
        _ => null,
      };

  /// "I want to meet" / "Show me".
  static List<String> sexesFor(String label) => switch (label) {
        'Women' => const ['female'],
        'Men' => const ['male'],
        'Everyone' => const ['male', 'female'],
        _ => const [],
      };

  static String showMeFor(List<String> sexes) {
    final s = sexes.toSet();
    if (s.length == 1 && s.contains('female')) return 'Women';
    if (s.length == 1 && s.contains('male')) return 'Men';
    return 'Everyone';
  }

  /// "Here for": the API has `dating`, `friendship` or `both`. Networking
  /// counts as friendship.
  static String? intentFor(Set<String> hereFor) {
    final dating = hereFor.contains('Dating');
    final friends =
        hereFor.contains('Friendship') || hereFor.contains('Networking');
    if (dating && friends) return 'both';
    if (dating) return 'dating';
    if (friends) return 'friendship';
    return null;
  }

  static const _countries = {
    'NG': 'Nigerian',
    'GH': 'Ghanaian',
    'KE': 'Kenyan',
    'ZA': 'South African',
    'GB': 'British',
    'US': 'American',
  };

  static String nationalityLabel(String? code) =>
      code == null ? 'Not set' : _countries[code] ?? code;

  static String religionLabel(String? value) => switch (value) {
        null => 'Not set',
        'christianity' => 'Christian',
        'islam' => 'Muslim',
        'traditional' => 'Traditional',
        'none' => 'None',
        _ => 'Other',
      };
}
