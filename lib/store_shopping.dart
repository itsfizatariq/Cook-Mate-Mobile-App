part of 'store.dart';

extension ShoppingOps on AppStore {
  // ---------------------------------------------------------------------
  // Shopping list.
  // ---------------------------------------------------------------------

  ShoppingSnapshot syncShopping([String? targetId]) {
    final target = targetId ?? scopeId;
    final items = shoppingItems(
      _stringMap(readScope(target, 'plan', {})),
      find,
    );
    final previous = asJsonMap(readScope(target, 'shopping', {}));
    final old = asJsonMap(readScope(target, 'checked', {}));
    final v = asIntMap(readScope(target, 'undoVersions:checked', {}));
    final next = <String, dynamic>{};
    final marks = <String, dynamic>{};
    final snapshot = <String, dynamic>{};
    for (final item in items.values) {
      snapshot[item.key] = {'amount': item.amount, 'text': item.text};
    }
    final initialized = previous['schema'] == 2;
    final prior = initialized
        ? asJsonMap(previous['items'])
        : <String, dynamic>{};
    final priorMarks = asJsonMap(previous['marks']);
    final changed = initialized && jsonEncode(snapshot) != jsonEncode(prior);
    for (final item in items.values) {
      final k = item.key;
      final before = prior[k] is Map ? asJsonMap(prior[k]) : null;
      final wasChecked = initialized
          ? old[k] == true
          : (old[k] == true || item.legacy.every((x) => old[x] == true));
      final increased =
          before != null && item.amount > asDouble(before['amount']) + 1e-8;
      if (wasChecked && !increased) next[k] = true;
      if (increased || (before == null && initialized)) {
        marks[k] = increased
            ? {'type': 'Updated', 'previous': '${before['text']}'}
            : {'type': 'New'};
        v[k] = (v[k] ?? 0) + 1;
      } else if (before != null &&
          item.amount == asDouble(before['amount']) &&
          priorMarks[k] != null) {
        marks[k] = priorMarks[k];
      }
    }
    for (final k in prior.keys) {
      if (!items.containsKey(k)) v[k] = (v[k] ?? 0) + 1;
    }
    final state = <String, dynamic>{
      'schema': 2,
      'items': snapshot,
      'marks': marks,
      'review': changed || (!changed && previous['review'] == true),
    };
    if (jsonEncode(old) != jsonEncode(next)) {
      writeScope(target, 'checked', next);
    }
    if (jsonEncode(previous) != jsonEncode(state)) {
      writeScope(target, 'shopping', state);
    }
    final vNow = asIntMap(readScope(target, 'undoVersions:checked', {}));
    if (jsonEncode(vNow) != jsonEncode(v)) {
      writeScope(target, 'undoVersions:checked', v);
    }
    return ShoppingSnapshot(
      items: items,
      marks: {
        for (final e in marks.entries) e.key: Mark.fromJson(asJsonMap(e.value)),
      },
      review: state['review'] == true,
      checked: {for (final k in next.keys) k: true},
    );
  }

  ShoppingSnapshot get shoppingState => syncShopping();

  void syncAllShopping() {
    final ids = <String>{'guest', ...accounts.map((a) => a.id)};
    for (final id in ids) {
      syncShopping(id);
    }
  }

  void resetShopping() {
    syncShopping();
    final previous = checkedMap();
    final keys = previous.keys.where((k) => previous[k] == true).toList();
    if (keys.isEmpty) {
      toast('No checked ingredients to reset.');
      return;
    }
    setChecked(<String, bool>{});
    final stamp = versions('checked');
    offerUndo('${keys.length} checked shopping items cleared.', () {
      final items = shoppingItems(plan(), find);
      final c = checkedMap();
      final v = versions('checked');
      var count = 0;
      for (final k in keys) {
        if (items.containsKey(k) && v[k] == stamp[k]) {
          c[k] = true;
          count++;
        }
      }
      setChecked(c);
      return count == keys.length
          ? 'Shopping checks restored successfully.'
          : '$count shopping checks restored. Newer choices or unavailable items were kept unchanged.';
    });
  }
}
