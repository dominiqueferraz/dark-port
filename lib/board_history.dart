class BoardHistory<T> {
  BoardHistory({Iterable<T>? past, Iterable<T>? future})
    : _past = [...?past],
      _future = [...?future];

  final List<T> _past, _future;

  Map<String, Object> toJson(Object Function(T) encode) => {
    'past': _past.map(encode).toList(),
    'future': _future.map(encode).toList(),
  };

  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _future.isNotEmpty;

  void clear() {
    _past.clear();
    _future.clear();
  }

  void record(T previous) {
    _past.add(previous);
    _future.clear();
  }

  T undo(T current) {
    _future.add(current);
    return _past.removeLast();
  }

  T redo(T current) {
    _past.add(current);
    return _future.removeLast();
  }
}
