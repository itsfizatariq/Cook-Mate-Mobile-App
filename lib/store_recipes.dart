part of 'store.dart';

extension RecipeOps on AppStore {
  // ---------------------------------------------------------------------
  // Recipes, saved list and planner.
  // ---------------------------------------------------------------------

  List<Recipe> get customRecipes => asJsonList(
    rawGet('custom', []),
  ).whereType<Map>().map((e) => Recipe.fromJson(asJsonMap(e))).toList();

  List<Recipe> get recipes => [...seedRecipes, ...customRecipes];

  Recipe? find(String? id) {
    if (id == null) return null;
    for (final r in recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  Recipe? owned(String id) {
    final u = user;
    if (u == null || '${u['email'] ?? ''}'.isEmpty) return null;
    if (seedRecipes.any((r) => r.id == id)) return null;
    for (final r in customRecipes) {
      if (r.id == id && r.owner == '${u['id']}') return r;
    }
    return null;
  }

  void _writeCustom(List<Recipe> list) =>
      rawPut('custom', list.map((r) => r.toJson()).toList());

  List<String> saved() =>
      asJsonList(get('saved', [])).map((e) => '$e').toList();

  Map<String, String> plan() => _stringMap(get('plan', {}));

  Map<String, bool> checkedMap() {
    final out = <String, bool>{};
    for (final e in asJsonMap(get('checked', {})).entries) {
      if (e.value == true) out[e.key] = true;
    }
    return out;
  }

  Map<String, int> versions(String key) =>
      asIntMap(get('undoVersions:$key', {}));

  Map<String, int> _markChanges(String key, Iterable<String> keys) {
    final v = versions(key);
    for (final k in keys) {
      v[k] = (v[k] ?? 0) + 1;
    }
    put('undoVersions:$key', v);
    return v;
  }

  void setSaved(List<String> next) {
    final old = saved();
    final changed = <String>{
      ...old,
      ...next,
    }.where((k) => old.contains(k) != next.contains(k)).toList();
    _markChanges('saved', changed);
    put('saved', next);
    notifyChange();
  }

  void addSavedRecipe(String id) {
    final r = find(id);
    if (r == null) return;
    final before = saved();
    if (before.contains(id)) return;
    setSaved([...before, id]);
    toast('Recipe saved successfully.');
  }

  void removeSavedRecipe(String id) {
    final r = find(id);
    if (r == null) return;
    final before = saved();
    setSaved(before.where((x) => x != id).toList());
    final stamp = versions('saved')[id];
    offerUndo('${r.title} removed from saved recipes.', () {
      if (find(id) == null) return 'Recipe is no longer available.';
      if (saved().contains(id)) return 'Recipe is already saved.';
      if (versions('saved')[id] != stamp) {
        return 'Newer saved recipe choice kept unchanged.';
      }
      setSaved(restorePosition(saved(), id, before));
      return 'Recipe restored to saved recipes.';
    });
  }

  void setPlan(Map<String, String> next) {
    syncShopping();
    final old = plan();
    final changed = <String>{
      ...old.keys,
      ...next.keys,
    }.where((k) => old[k] != next[k]).toList();
    _markChanges('plan', changed);
    put('plan', next);
    syncShopping();
    notifyChange();
  }

  void setChecked(Map<String, bool> next) {
    final old = checkedMap();
    final changed = <String>{
      ...old.keys,
      ...next.keys,
    }.where((k) => (old[k] ?? false) != (next[k] ?? false)).toList();
    _markChanges('checked', changed);
    put('checked', {
      for (final e in next.entries)
        if (e.value) e.key: true,
    });
    notifyChange();
  }

  void removeMeals(List<String> keys) {
    final before = plan();
    final entries = <MapEntry<String, String>>[];
    for (final k in keys) {
      if (before.containsKey(k)) entries.add(MapEntry(k, before[k]!));
    }
    if (entries.isEmpty) {
      toast('No planned meals to remove.');
      return;
    }
    final next = Map<String, String>.from(before);
    for (final e in entries) {
      next.remove(e.key);
    }
    setPlan(next);
    final stamp = versions('plan');
    final name = entries.length == 1
        ? '${find(entries.first.value)?.title ?? 'Meal'} (${entries.first.key.replaceFirst('|', ' · ')})'
        : '${entries.length} planned meals from the week';
    offerUndo('$name removed.', () {
      final p = plan();
      final v = versions('plan');
      var count = 0;
      for (final e in entries) {
        if (!p.containsKey(e.key) &&
            find(e.value) != null &&
            v[e.key] == stamp[e.key]) {
          p[e.key] = e.value;
          count++;
        }
      }
      setPlan(p);
      return count == entries.length
          ? 'Meal plan restored successfully.'
          : '$count of ${entries.length} meals restored. Newer choices or unavailable recipes were kept unchanged.';
    });
  }

  // ---------------------------------------------------------------------
  // Custom recipes.
  // ---------------------------------------------------------------------

  bool persistRecipe(Recipe recipe, {String? editId}) {
    final u = user;
    if (u == null ||
        '${u['id']}' != recipe.owner ||
        (editId != null && owned(editId) == null)) {
      toast(
        'You no longer have permission to change this recipe.',
        error: true,
      );
      return false;
    }
    try {
      syncAllShopping();
      final existing = customRecipes;
      _writeCustom(
        editId != null
            ? [for (final x in existing) x.id == editId ? recipe : x]
            : [...existing, recipe],
      );
      try {
        syncAllShopping();
      } catch (_) {
        toast(
          'Recipe saved. Shopping list will refresh when opened.',
          error: true,
        );
      }
      notifyChange();
      return true;
    } catch (_) {
      toast(
        'Could not save the recipe. Browser storage may be full. Try a smaller photo.',
        error: true,
      );
      return false;
    }
  }

  List<_OtherRef> _removeOtherReferences(String id) {
    final snapshots = <_OtherRef>[];
    for (final key in <String>['guest', ...accounts.map((a) => a.id)]) {
      if (key == scopeId) continue;
      final before = asJsonList(
        readScope(key, 'saved', []),
      ).map((e) => '$e').toList();
      final p = _stringMap(readScope(key, 'plan', {}));
      final slots = p.entries
          .where((e) => e.value == id)
          .map((e) => e.key)
          .toList();
      if (!before.contains(id) && slots.isEmpty) continue;
      final sv = asIntMap(readScope(key, 'undoVersions:saved', {}));
      final pv = asIntMap(readScope(key, 'undoVersions:plan', {}));
      if (before.contains(id)) {
        sv[id] = (sv[id] ?? 0) + 1;
        writeScope(key, 'saved', before.where((x) => x != id).toList());
        writeScope(key, 'undoVersions:saved', sv);
      }
      for (final k in slots) {
        p.remove(k);
        pv[k] = (pv[k] ?? 0) + 1;
      }
      writeScope(key, 'plan', p);
      writeScope(key, 'undoVersions:plan', pv);
      snapshots.add(
        _OtherRef(
          key: key,
          before: before,
          slots: slots,
          savedVersion: sv[id],
          planVersions: Map<String, int>.from(pv),
        ),
      );
    }
    return snapshots;
  }

  void _restoreOtherReferences(String id, List<_OtherRef> snapshots) {
    for (final snap in snapshots) {
      final key = snap.key;
      final savedNow = asJsonList(
        readScope(key, 'saved', []),
      ).map((e) => '$e').toList();
      final p = _stringMap(readScope(key, 'plan', {}));
      final v = asIntMap(readScope(key, 'undoVersions:plan', {}));
      if (snap.before.contains(id) &&
          asIntMap(readScope(key, 'undoVersions:saved', {}))[id] ==
              snap.savedVersion) {
        writeScope(key, 'saved', restorePosition(savedNow, id, snap.before));
      }
      for (final k in snap.slots) {
        if (!p.containsKey(k) && v[k] == snap.planVersions[k]) p[k] = id;
      }
      writeScope(key, 'plan', p);
    }
  }

  void deleteRecipe(String id) {
    final recipe = owned(id);
    if (recipe == null) {
      toast('You can delete only your own uploaded recipes.', error: true);
      return;
    }
    final customBefore = customRecipes;
    final order = customBefore.map((x) => x.id).toList();
    final before = saved();
    final oldPlan = plan();
    final slots = oldPlan.entries
        .where((e) => e.value == id)
        .map((e) => e.key)
        .toList();
    syncAllShopping();
    final otherRefs = _removeOtherReferences(id);
    _writeCustom(customBefore.where((x) => x.id != id).toList());
    setSaved(before.where((x) => x != id).toList());
    setPlan(Map<String, String>.from(oldPlan)..removeWhere((k, v) => v == id));
    syncAllShopping();
    final sv = versions('saved')[id];
    final pv = versions('plan');
    offerUndo('${recipe.title} deleted.', () {
      if (find(id) != null) {
        return 'Recipe already exists; no duplicate created.';
      }
      final current = customRecipes;
      if (!current.any((x) => x.id == id)) {
        final byId = {for (final x in current) x.id: x, id: recipe};
        final restoredIds = restorePosition(
          current.map((x) => x.id).toList(),
          id,
          order,
        );
        _writeCustom([
          for (final rid in restoredIds)
            if (byId.containsKey(rid)) byId[rid]!,
        ]);
      }
      if (before.contains(id) && versions('saved')[id] == sv) {
        setSaved(restorePosition(saved(), id, before));
      }
      final p = plan();
      final v = versions('plan');
      var skipped = 0;
      for (final k in slots) {
        if (!p.containsKey(k) && v[k] == pv[k]) {
          p[k] = id;
        } else if (p[k] != id) {
          skipped++;
        }
      }
      setPlan(p);
      _restoreOtherReferences(id, otherRefs);
      syncAllShopping();
      return skipped > 0
          ? 'Recipe restored. $skipped newer meal choices kept unchanged.'
          : 'Recipe and its saved and planned entries restored successfully.';
    });
  }

  // ---------------------------------------------------------------------
  // Drafts scoped to the current account or guest.
  // ---------------------------------------------------------------------

  Map<String, dynamic>? readDraft(String id) {
    final value = readScope(id, 'recipeDraft', null);
    return value is Map ? asJsonMap(value) : null;
  }

  void writeDraft(String id, Map<String, dynamic> data) =>
      writeScope(id, 'recipeDraft', data);

  void deleteDraft(String id) => rawRemove(_scopedKey(id, 'recipeDraft'));
}
