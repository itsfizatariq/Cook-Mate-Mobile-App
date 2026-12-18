import 'dart:convert';

import 'package:cookmate/crypto_utils.dart';
import 'package:cookmate/models.dart';
import 'package:cookmate/seed_data.dart';
import 'package:cookmate/storage.dart';
import 'package:cookmate/store.dart';
import 'package:flutter_test/flutter_test.dart';

AppStore makeStore([MemoryStore? storage]) =>
    AppStore(storage ?? MemoryStore(), pbkdf2Iterations: 10);

Recipe customRecipe(
  String id,
  String owner, {
  String title = 'My Toast',
  List<String>? ingredients,
}) => Recipe(
  id: id,
  owner: owner,
  title: title,
  category: 'Breakfast',
  time: 5,
  level: 'Easy',
  servings: 1,
  ingredients: ingredients ?? const ['1 cup milk', '2 eggs'],
  steps: const ['Toast the bread.'],
  image: '',
);

void main() {
  test('seed data holds the twelve original recipes in order', () {
    expect(seedRecipes.length, 12);
    expect(seedRecipes.take(3).map((r) => r.title).toList(), [
      'Chicken Biryani',
      'Creamy Tomato Pasta',
      'Fluffy Pancakes',
    ]);
    expect(seedRecipes.map((r) => r.id).toList(), [
      'biryani',
      'pasta',
      'pancakes',
      'salad',
      'karahi',
      'omelette',
      'sandwich',
      'fruit',
      'rice',
      'cake',
      'wrap',
      'oats',
    ]);
    final biryani = seedRecipes.first;
    expect(biryani.time, 50);
    expect(biryani.level, 'Medium');
    expect(biryani.servings, 4);
    expect(biryani.ingredients.length, 6);
    expect(biryani.steps.length, 4);
    expect(recipeCategories, [
      'Breakfast',
      'Lunch',
      'Dinner',
      'Snack',
      'Dessert',
    ]);
    expect(helpFaqs.length, 5);
  });

  test('password hashing matches PBKDF2-HMAC-SHA256 and legacy digest', () {
    expect(
      pbkdf2Sha256('password', 'salt', 1),
      '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    );
    expect(legacyPasswordHash('a@example.com', 'secret1').length, 64);
    expect(
      legacyPasswordHash('a@example.com', 'secret1'),
      'c7c2ef827307fa944479c01cd7e6bec60b9b42999ae08dbdb18b98dfedb89138',
    );
  });

  test('sign up, logout and login', () async {
    final store = makeStore();
    final result = await store.signUp(
      name: 'Atif',
      email: 'atif@example.com',
      password: 'secret1',
    );
    expect(result.ok, isTrue);
    final account = store.accounts.single;
    expect(account.email, 'atif@example.com');
    expect(account.salt, isNotNull);
    expect(account.hash.length, 64);
    expect(account.hash, isNot('secret1'));
    expect(store.user!['name'], 'Atif');
    expect(store.userId, account.id);

    store.switchAccount(null);
    expect(store.userId, isNull);
    expect(store.scopeId, 'guest');

    final duplicate = await store.signUp(
      name: 'Other',
      email: 'atif@example.com',
      password: 'secret1',
    );
    expect(duplicate.ok, isFalse);
    expect(
      duplicate.fieldErrors['email'],
      'This email already has an account on this browser. Log in or use a different email.',
    );

    final wrong = await store.signIn(
      email: 'atif@example.com',
      password: 'wrongpw',
    );
    expect(wrong.ok, isFalse);
    expect(
      wrong.fieldErrors['password'],
      'Email or password is incorrect. Check both and try again.',
    );
    expect(store.userId, isNull);

    final ok = await store.signIn(
      email: 'atif@example.com',
      password: 'secret1',
    );
    expect(ok.ok, isTrue);
    expect(store.userId, account.id);
    store.dispose();
  });

  test('legacy account without salt upgrades on login', () async {
    final storage = MemoryStore();
    final legacyHash = legacyPasswordHash('old@example.com', 'secret1');
    storage.write(
      'cookmate:accounts',
      jsonEncode([
        {
          'id': 'acc-1',
          'name': 'Old',
          'email': 'old@example.com',
          'hash': legacyHash,
        },
      ]),
    );
    final store = makeStore(storage);
    final result = await store.signIn(
      email: 'old@example.com',
      password: 'secret1',
    );
    expect(result.ok, isTrue);
    final account = store.accounts.single;
    expect(account.id, 'acc-1');
    expect(account.salt, isNotNull);
    expect(account.hash, isNot(legacyHash));
    expect(account.hash, pbkdf2Sha256('secret1', account.salt!, 10));
    expect(store.user!['name'], 'Old');
    store.dispose();
  });

  test(
    'profile name updates without changing the stored account name',
    () async {
      final store = makeStore();
      await store.signUp(
        name: 'Atif',
        email: 'a@example.com',
        password: 'secret1',
      );
      store.saveProfileName('Ren');
      expect(store.user!['name'], 'Ren');
      expect(store.userDisplayName, 'Ren');
      expect(store.accounts.single.name, 'Atif');
      expect(store.toastMessage, 'Profile updated.');
      store.dispose();
    },
  );

  test('personal data is scoped per account and guest', () async {
    final store = makeStore();
    await store.signUp(name: 'A', email: 'a@example.com', password: 'secret1');
    store.addSavedRecipe('biryani');
    expect(store.saved(), ['biryani']);
    store.switchAccount(null);
    expect(store.saved(), isEmpty);
    store.addSavedRecipe('pasta');
    expect(store.saved(), ['pasta']);
    store.setPlan({'Monday|Lunch': 'salad'});
    expect(store.plan(), {'Monday|Lunch': 'salad'});
    await store.signUp(name: 'B', email: 'b@example.com', password: 'secret2');
    expect(store.saved(), isEmpty);
    expect(store.plan(), isEmpty);
    await store.signIn(email: 'a@example.com', password: 'secret1');
    expect(store.saved(), ['biryani']);
    expect(store.plan(), isEmpty);
    store.dispose();
  });

  test(
    'saved recipes support removal, undo and newer-choice protection',
    () async {
      final store = makeStore();
      store.addSavedRecipe('biryani');
      store.addSavedRecipe('pasta');
      store.addSavedRecipe('pancakes');
      expect(store.saved(), ['biryani', 'pasta', 'pancakes']);
      store.removeSavedRecipe('pasta');
      expect(store.saved(), ['biryani', 'pancakes']);
      expect(
        store.undoOffers.last.message,
        'Creamy Tomato Pasta removed from saved recipes.',
      );
      store.applyUndo(store.undoOffers.last.id);
      expect(store.saved(), ['biryani', 'pasta', 'pancakes']);
      expect(store.toastMessage, 'Recipe restored to saved recipes.');

      store.removeSavedRecipe('pasta');
      final stale = store.undoOffers.last;
      store.addSavedRecipe('pasta');
      store.removeSavedRecipe('pasta');
      store.applyUndo(stale.id);
      expect(store.toastMessage, 'Newer saved recipe choice kept unchanged.');
      expect(store.saved(), ['biryani', 'pancakes']);
      store.applyUndo(store.undoOffers.last.id);
      expect(store.saved(), ['biryani', 'pancakes', 'pasta']);
      expect(store.toastMessage, 'Recipe restored to saved recipes.');
      expect(restorePosition(['a', 'c', 'd'], 'b', ['a', 'b', 'c', 'd']), [
        'a',
        'b',
        'c',
        'd',
      ]);
      expect(restorePosition(['x', 'd'], 'b', ['a', 'b', 'c', 'd']), [
        'x',
        'b',
        'd',
      ]);
      expect(restorePosition(['b'], 'a', ['a', 'b', 'c']), ['a', 'b']);
      store.dispose();
    },
  );

  test('shopping list groups items, marks changes and keeps checks', () {
    final store = makeStore();
    final initial = store.shoppingState;
    expect(initial.items, isEmpty);
    expect(initial.review, isFalse);

    store.setPlan({'Monday|Breakfast': 'pancakes'});
    var state = store.shoppingState;
    expect(state.items.values.map((i) => i.text).toList(), [
      '1 cup flour',
      '1 cup milk',
      '1 egg',
      '1 tsp baking powder',
      '1 tbsp sugar',
    ]);
    expect(state.marks.keys.toSet(), {
      'qty:cup:flour',
      'qty:cup:milk',
      'qty::egg',
      'qty:tsp:baking powder',
      'qty:tbsp:sugar',
    });
    expect(state.marks.values.every((m) => m.type == 'New'), isTrue);
    expect(state.review, isTrue);

    store.setPlan({
      'Monday|Breakfast': 'pancakes',
      'Tuesday|Breakfast': 'omelette',
    });
    state = store.shoppingState;
    expect(state.items.values.map((i) => i.text).toList(), [
      '1 cup flour',
      '1 cup milk',
      '3 eggs',
      '1 tsp baking powder',
      '1 tbsp sugar',
      '1 onion',
      '1 tbsp oil',
      '1 tbsp coriander',
    ]);
    expect(state.marks.keys.toSet(), {
      'qty:cup:flour',
      'qty:cup:milk',
      'qty::egg',
      'qty:tsp:baking powder',
      'qty:tbsp:sugar',
      'qty::onion',
      'qty:tbsp:oil',
      'qty:tbsp:coriander',
    });
    expect(state.marks['qty::egg']!.type, 'Updated');
    expect(state.marks['qty::egg']!.previous, '1 egg');
    expect(state.marks['qty::onion']!.type, 'New');
    expect(state.review, isTrue);

    store.setChecked({'qty::egg': true, 'qty::onion': true});
    expect(store.shoppingState.checked.keys.toSet(), {
      'qty::egg',
      'qty::onion',
    });

    store.setPlan({
      'Monday|Breakfast': 'pancakes',
      'Tuesday|Breakfast': 'omelette',
      'Wednesday|Breakfast': 'omelette',
    });
    state = store.shoppingState;
    expect(state.items['qty::egg']!.text, '5 eggs');
    expect(state.items['qty::onion']!.text, '2 onions');
    expect(state.items['qty:tbsp:oil']!.text, '2 tbsp oil');
    expect(state.checked, isEmpty);
    expect(state.marks['qty::egg']!.type, 'Updated');
    expect(state.marks['qty::egg']!.previous, '3 eggs');
    expect(state.marks['qty::onion']!.previous, '1 onion');
    expect(state.marks['qty:tbsp:oil']!.previous, '1 tbsp oil');

    store.setChecked({'qty:cup:milk': true});
    store.resetShopping();
    expect(store.shoppingState.checked, isEmpty);
    final offer = store.undoOffers.last;
    expect(offer.message, '1 checked shopping items cleared.');
    store.applyUndo(offer.id);
    expect(store.shoppingState.checked, {'qty:cup:milk': true});
    expect(store.toastMessage, 'Shopping checks restored successfully.');
    store.dispose();
  });

  test('removing meals offers undo and keeps newer choices', () {
    final store = makeStore();
    store.setPlan({'Monday|Breakfast': 'pancakes', 'Tuesday|Lunch': 'salad'});
    store.removeMeals(['Monday|Breakfast']);
    expect(store.plan(), {'Tuesday|Lunch': 'salad'});
    store.applyUndo(store.undoOffers.last.id);
    expect(store.plan(), {
      'Monday|Breakfast': 'pancakes',
      'Tuesday|Lunch': 'salad',
    });
    expect(store.toastMessage, 'Meal plan restored successfully.');

    store.removeMeals(['Monday|Breakfast']);
    final stale = store.undoOffers.last;
    final changed = Map<String, String>.from(store.plan())
      ..['Monday|Breakfast'] = 'oats';
    store.setPlan(changed);
    store.applyUndo(stale.id);
    expect(store.plan()['Monday|Breakfast'], 'oats');
    expect(
      store.toastMessage,
      '0 of 1 meals restored. Newer choices or unavailable recipes were kept unchanged.',
    );
    store.dispose();
  });

  test(
    'custom recipes enforce ownership and deletion cleans every scope',
    () async {
      final store = makeStore();
      await store.signUp(
        name: 'Owner',
        email: 'owner@example.com',
        password: 'secret1',
      );
      final ownerId = store.userId!;
      final recipe = customRecipe('custom-1', ownerId);
      expect(store.persistRecipe(recipe), isTrue);
      expect(store.find('custom-1')!.title, 'My Toast');
      store.addSavedRecipe('custom-1');
      store.setPlan({'Monday|Breakfast': 'custom-1'});

      store.switchAccount(null);
      expect(store.owned('custom-1'), isNull);
      store.deleteRecipe('custom-1');
      expect(store.find('custom-1'), isNotNull);
      expect(
        store.toastMessage,
        'You can delete only your own uploaded recipes.',
      );
      store.addSavedRecipe('custom-1');
      store.setPlan({'Sunday|Lunch': 'custom-1'});

      await store.signIn(email: 'owner@example.com', password: 'secret1');
      store.deleteRecipe('custom-1');
      expect(store.find('custom-1'), isNull);
      expect(store.saved(), isEmpty);
      expect(store.plan(), isEmpty);
      expect(asJsonList(store.readScope('guest', 'saved', [])), isEmpty);
      expect(asJsonMap(store.readScope('guest', 'plan', {})), isEmpty);
      expect(store.undoOffers.last.message, 'My Toast deleted.');

      store.applyUndo(store.undoOffers.last.id);
      expect(store.find('custom-1'), isNotNull);
      expect(store.saved(), ['custom-1']);
      expect(store.plan(), {'Monday|Breakfast': 'custom-1'});
      expect(asJsonList(store.readScope('guest', 'saved', [])), ['custom-1']);
      expect(asJsonMap(store.readScope('guest', 'plan', {})), {
        'Sunday|Lunch': 'custom-1',
      });
      expect(
        store.toastMessage,
        'Recipe and its saved and planned entries restored successfully.',
      );
      store.dispose();
    },
  );

  test('editing a custom recipe replaces it in place', () async {
    final store = makeStore();
    await store.signUp(
      name: 'Owner',
      email: 'owner@example.com',
      password: 'secret1',
    );
    final ownerId = store.userId!;
    expect(store.persistRecipe(customRecipe('custom-1', ownerId)), isTrue);
    expect(
      store.persistRecipe(customRecipe('custom-2', ownerId, title: 'Second')),
      isTrue,
    );
    final edited = customRecipe('custom-1', ownerId, title: 'Better Toast');
    expect(store.persistRecipe(edited, editId: 'custom-1'), isTrue);
    expect(store.customRecipes.map((r) => r.title).toList(), [
      'Better Toast',
      'Second',
    ]);
    store.switchAccount(null);
    expect(store.persistRecipe(customRecipe('custom-1', ownerId)), isFalse);
    expect(
      store.toastMessage,
      'You no longer have permission to change this recipe.',
    );
    store.dispose();
  });

  test('drafts are scoped to the current account or guest', () async {
    final store = makeStore();
    store.writeDraft('guest', {
      'fields': {'title': 'Guest Draft'},
      'image': '',
      'updated': 1,
      'photoWarning': '',
    });
    expect(store.readDraft('guest')!['fields']['title'], 'Guest Draft');
    await store.signUp(name: 'A', email: 'a@example.com', password: 'secret1');
    expect(store.readDraft(store.scopeId), isNull);
    expect(store.readDraft('guest')!['fields']['title'], 'Guest Draft');
    store.deleteDraft('guest');
    expect(store.readDraft('guest'), isNull);
    store.dispose();
  });

  test('flash messages survive navigation until consumed', () {
    final store = makeStore();
    store.setFlash('Account created successfully.');
    expect(store.consumeFlash(), 'Account created successfully.');
    expect(store.consumeFlash(), isNull);
    store.dispose();
  });
}
