/// Small, strict readers for API JSON. A missing or mistyped required field
/// throws a [FormatException] naming the field, instead of a vague cast
/// error deep inside a widget.
extension JsonRead on Map<String, dynamic> {
  T _req<T>(String key) {
    final v = this[key];
    if (v is T) return v;
    throw FormatException('Expected "$key" to be $T, got ${v.runtimeType}');
  }

  String str(String key) => _req<String>(key);
  String strOr(String key, String fallback) =>
      this[key] is String ? this[key] as String : fallback;

  int integer(String key) => _req<num>(key).toInt();
  int? intOrNull(String key) => (this[key] as num?)?.toInt();
  int intOr(String key, int fallback) => intOrNull(key) ?? fallback;

  bool boolOr(String key, bool fallback) =>
      this[key] is bool ? this[key] as bool : fallback;

  List<String> strings(String key) =>
      (this[key] as List? ?? const []).whereType<String>().toList();

  DateTime date(String key) => DateTime.parse(str(key)).toLocal();

  List<Map<String, dynamic>> objects(String key) =>
      (this[key] as List? ?? const []).cast<Map<String, dynamic>>();
}

/// Reads a top-level JSON list (or `{"items": [...]}`) into models.
List<T> jsonList<T>(
  dynamic body,
  T Function(Map<String, dynamic>) fromJson,
) {
  final list = body is Map ? body['items'] : body;
  if (list is! List) throw const FormatException('Expected a JSON list');
  return [for (final e in list.cast<Map<String, dynamic>>()) fromJson(e)];
}
