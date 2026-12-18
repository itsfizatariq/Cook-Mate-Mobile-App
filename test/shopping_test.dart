import 'package:cookmate/models.dart';
import 'package:cookmate/seed_data.dart';
import 'package:cookmate/shopping.dart';
import 'package:flutter_test/flutter_test.dart';

Recipe? findSeed(String id) {
  for (final r in seedRecipes) {
    if (r.id == id) return r;
  }
  return null;
}

void main() {
  group('ingredientPart matches the web prototype', () {
    test('quantities and units', () {
      final part = ingredientPart('2 cups basmati rice');
      expect(part.key, 'qty:cup:basmati rice');
      expect(part.amount, 2);
      expect(part.unit, 'cup');
      expect(part.name, 'basmati rice');
      expect(part.literal, false);

      expect(ingredientPart('500 g chicken').key, 'qty:g:chicken');
      expect(ingredientPart('500 g chicken').amount, 500);
      expect(ingredientPart('1 kg chicken').key, 'qty:g:chicken');
      expect(ingredientPart('1 kg chicken').amount, 1000);
      expect(ingredientPart('1 l water').unit, 'ml');
      expect(ingredientPart('1 l water').amount, 1000);
      expect(ingredientPart('1/2 cup flour').amount, 0.5);
      expect(ingredientPart('1 1/2 cups flour').amount, 1.5);
      expect(ingredientPart('1 1/2 cups flour').unit, 'cup');
      expect(ingredientPart('0.25 tsp salt').amount, 0.25);
      expect(ingredientPart('3/4 cup sugar').amount, 0.75);
      expect(ingredientPart('2 tablespoons oil').unit, 'tbsp');
      expect(ingredientPart('2 teaspoons honey').unit, 'tsp');
      expect(ingredientPart('200 grams flour').unit, 'g');
      expect(ingredientPart('2 litres water').unit, 'ml');
      expect(ingredientPart('2 slices bread').unit, 'slice');
      expect(ingredientPart('2 cloves garlic').unit, 'clove');
    });

    test('count nouns and literals', () {
      expect(ingredientPart('2 tomatoes').key, 'qty::tomato');
      expect(ingredientPart('2 onions').key, 'qty::onion');
      expect(ingredientPart('2 eggs').key, 'qty::egg');
      expect(ingredientPart('2 bananas').key, 'qty::banana');
      expect(ingredientPart('2 apples').key, 'qty::apple');
      expect(ingredientPart('2 oranges').key, 'qty::orange');
      expect(ingredientPart('2 carrots').key, 'qty::carrot');
      expect(ingredientPart('2 cucumbers').key, 'qty::cucumber');
      expect(ingredientPart('2 lemons').key, 'qty::lemon');
      expect(ingredientPart('2 tortillas').key, 'qty::tortilla');
      final literal = ingredientPart('salt to taste');
      expect(literal.key, 'literal:salt to taste');
      expect(literal.literal, true);
      expect(literal.amount, 1);
      expect(literal.name, 'salt to taste');
      expect(ingredientPart('0 tomatoes').literal, true);
    });
  });

  group('shoppingItems groups comparable quantities', () {
    test('pancakes and omelette', () {
      final items = shoppingItems({
        'Monday|Breakfast': 'pancakes',
        'Tuesday|Breakfast': 'omelette',
      }, findSeed);
      expect(items.values.map((i) => i.text).toList(), [
        '1 cup flour',
        '1 cup milk',
        '3 eggs',
        '1 tsp baking powder',
        '1 tbsp sugar',
        '1 onion',
        '1 tbsp oil',
        '1 tbsp coriander',
      ]);
    });

    test('biryani and pasta', () {
      final items = shoppingItems({
        'Monday|Dinner': 'biryani',
        'Tuesday|Dinner': 'pasta',
      }, findSeed);
      expect(items.values.map((i) => i.text).toList(), [
        '2 cups basmati rice',
        '500 g chicken',
        '2 onions',
        '4 tomatoes',
        '3 tbsp oil',
        '1 tbsp biryani masala',
        '200 g pasta',
        '100 ml cream',
        '2 cloves garlic',
      ]);
    });

    test('repeated oats and cake', () {
      final oats = shoppingItems({
        'Monday|Breakfast': 'oats',
        'Tuesday|Breakfast': 'oats',
      }, findSeed);
      expect(oats.values.map((i) => i.text).toList(), [
        '2 cups oats',
        '2 cups milk',
        '2 bananas',
        '2 tsp honey',
      ]);
      final cake = shoppingItems({'a': 'cake', 'b': 'cake'}, findSeed);
      expect(cake.values.map((i) => i.text).toList(), [
        '8 tbsp flour',
        '4 tbsp cocoa',
        '4 tbsp sugar',
        '6 tbsp milk',
        '2 tbsp oil',
      ]);
    });

    test('unit conversion, fractions and literals', () {
      const extra = [
        Recipe(
          id: 'kg',
          title: 'KG',
          category: 'Dinner',
          time: 5,
          level: 'Easy',
          servings: 1,
          ingredients: ['1 kg chicken', '1/2 cup flour', 'salt to taste'],
          steps: ['Cook'],
          image: '',
        ),
        Recipe(
          id: 'g',
          title: 'G',
          category: 'Dinner',
          time: 5,
          level: 'Easy',
          servings: 1,
          ingredients: ['500 g chicken', '1 1/2 cups flour', 'salt to taste'],
          steps: ['Cook'],
          image: '',
        ),
      ];
      Recipe? find(String id) {
        for (final r in [...seedRecipes, ...extra]) {
          if (r.id == id) return r;
        }
        return null;
      }

      final items = shoppingItems({'a': 'kg', 'b': 'g'}, find);
      expect(items['qty:g:chicken']!.text, '1500 g chicken');
      expect(items['qty:cup:flour']!.text, '2 cups flour');
      expect(
        items['literal:salt to taste']!.text,
        'salt to taste × 2 recipe portions',
      );

      final single = shoppingItems({'a': 'kg'}, find);
      expect(single['literal:salt to taste']!.text, 'salt to taste');
      expect(single['qty:cup:flour']!.text, '0.5 cups flour');
    });
  });
}
