/// Reads one JSON object strictly: a field that is missing, has the wrong
/// type, or was never asked for is a [FormatException]. Saved boards and
/// backups are read this way so that damaged or unfamiliar data is noticed
/// instead of silently half used.
class StrictJsonObject {
  StrictJsonObject(Object? json, this.name)
    : _fields = switch (json) {
        final Map<String, Object?> fields => fields,
        _ => throw FormatException('$name must be an object'),
      };

  /// What is being read, for the detail of a problem.
  final String name;
  final Map<String, Object?> _fields;
  final _asked = <String>{};

  bool has(String field) => _fields.containsKey(field);

  Object? raw(String field) {
    _asked.add(field);
    if (!_fields.containsKey(field)) {
      throw FormatException('$name is missing "$field"');
    }
    return _fields[field];
  }

  T read<T extends Object>(String field) => switch (raw(field)) {
    final T value => value,
    _ => throw FormatException('$name "$field" has the wrong type'),
  };

  /// Null only when the field is left out; a field given as null is wrong.
  T? readOptional<T extends Object>(String field) {
    _asked.add(field);
    return _fields.containsKey(field) ? read<T>(field) : null;
  }

  StrictJsonObject object(String field) =>
      StrictJsonObject(raw(field), '$name "$field"');

  /// Call after reading every known field.
  void finish() {
    for (final field in _fields.keys) {
      if (!_asked.contains(field)) {
        throw FormatException('$name has an unknown field "$field"');
      }
    }
  }
}
