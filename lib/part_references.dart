final _letteredName = RegExp(r'(?:^| )([A-Z])$');

/// Reserve letters already used in authored part names, then label the rest
/// in board order with the next available letters.
List<String> partReferences(Iterable<String> names) {
  final authored = [
    for (final name in names) _letteredName.firstMatch(name)?.group(1),
  ];
  final used = authored.whereType<String>().toSet();
  assert(used.length == authored.whereType<String>().length);
  final references = <String>[];
  var next = 0;
  for (final letter in authored) {
    var reference = letter ?? _alphabeticReference(next++);
    if (letter == null) {
      while (used.contains(reference)) {
        reference = _alphabeticReference(next++);
      }
    }
    references.add(reference);
  }
  return references;
}

String _alphabeticReference(int index) {
  var number = index + 1;
  var label = '';
  while (number > 0) {
    number--;
    label = '${String.fromCharCode(65 + number % 26)}$label';
    number ~/= 26;
  }
  return label;
}
