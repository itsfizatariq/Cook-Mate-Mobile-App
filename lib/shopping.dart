import 'models.dart';

class IngredientPart {
  const IngredientPart({
    required this.key,
    required this.amount,
    required this.unit,
    required this.name,
    required this.literal,
  });

  final String key;
  final double amount;
  final String unit;
  final String name;
  final bool literal;
}

class ShoppingItem {
  const ShoppingItem({
    required this.key,
    required this.amount,
    required this.unit,
    required this.name,
    required this.literal,
    required this.legacy,
    required this.text,
  });

  final String key;
  final double amount;
  final String unit;
  final String name;
  final bool literal;
  final List<String> legacy;
  final String text;
}

class _Accumulator {
  _Accumulator(IngredientPart part)
    : key = part.key,
      unit = part.unit,
      name = part.name,
      literal = part.literal,
      amount = 0,
      legacy = <String>[];

  final String key;
  final String unit;
  final String name;
  final bool literal;
  double amount;
  final List<String> legacy;
}

String formatJsNumber(num value) {
  if (value == 0) return '0';
  final raw = value.toString();
  if (raw.contains('e') || raw.contains('E')) {
    return value.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
  }
  if (!raw.contains('.')) return raw;
  var out = raw.replaceFirst(RegExp(r'0+$'), '');
  if (out.endsWith('.')) out = out.substring(0, out.length - 1);
  return out.isEmpty ? '0' : out;
}

String _numberFromFixed(double value, int digits) {
  final fixed = value.toStringAsFixed(digits);
  if (!fixed.contains('.')) return fixed;
  var out = fixed.replaceFirst(RegExp(r'0+$'), '');
  if (out.endsWith('.')) out = out.substring(0, out.length - 1);
  return out;
}

double _fraction(String value) {
  var total = 0.0;
  for (final token in value.split(' ')) {
    final parts = token.split('/');
    final numerator = double.tryParse(parts[0]) ?? 0;
    if (parts.length > 1) {
      final denominator = double.tryParse(parts[1]) ?? 0;
      total += denominator != 0 ? numerator / denominator : numerator;
    } else {
      total += numerator;
    }
  }
  return total;
}

const Map<String, String> _unitAliases = {
  'cups': 'cup',
  'tablespoon': 'tbsp',
  'tablespoons': 'tbsp',
  'teaspoon': 'tsp',
  'teaspoons': 'tsp',
  'gram': 'g',
  'grams': 'g',
  'cloves': 'clove',
  'slices': 'slice',
  'litre': 'l',
  'litres': 'l',
  'liter': 'l',
  'liters': 'l',
};

const Map<String, String> _countNouns = {
  'tomatoes': 'tomato',
  'onions': 'onion',
  'eggs': 'egg',
  'bananas': 'banana',
  'apples': 'apple',
  'oranges': 'orange',
  'carrots': 'carrot',
  'cucumbers': 'cucumber',
  'lemons': 'lemon',
  'tortillas': 'tortilla',
};

const Map<String, String> _pluralNouns = {
  'tomato': 'tomatoes',
  'onion': 'onions',
  'egg': 'eggs',
  'banana': 'bananas',
  'apple': 'apples',
  'orange': 'oranges',
  'carrot': 'carrots',
  'cucumber': 'cucumbers',
  'lemon': 'lemons',
  'tortilla': 'tortillas',
};

final RegExp _quantityPattern = RegExp(
  r'^(\d+(?:\.\d+)?(?:\/\d+)?(?: \d+\/\d+)?)\s+(.+)$',
);
final RegExp _unitPattern = RegExp(
  r'^(cups?|tbsp|tsp|tablespoons?|teaspoons?|grams?|g|kg|ml|l|litres?|liters?|cloves?|slices?)\s+(.+)$',
);

IngredientPart ingredientPart(String line) {
  final text = line.trim();
  final normalized = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final match = _quantityPattern.firstMatch(normalized);
  if (match == null) {
    return IngredientPart(
      key: 'literal:$normalized',
      amount: 1,
      unit: '',
      name: text,
      literal: true,
    );
  }
  var amount = _fraction(match.group(1)!);
  if (!amount.isFinite || amount <= 0) {
    return IngredientPart(
      key: 'literal:$normalized',
      amount: 1,
      unit: '',
      name: text,
      literal: true,
    );
  }
  var name = match.group(2)!;
  var unit = '';
  final unitMatch = _unitPattern.firstMatch(name);
  if (unitMatch != null) {
    final rawUnit = unitMatch.group(1)!;
    unit = _unitAliases[rawUnit] ?? rawUnit;
    name = unitMatch.group(2)!;
  }
  if (unit == 'kg') {
    unit = 'g';
    amount *= 1000;
  }
  if (unit == 'l') {
    unit = 'ml';
    amount *= 1000;
  }
  name = _countNouns[name] ?? name;
  return IngredientPart(
    key: 'qty:$unit:$name',
    amount: amount,
    unit: unit,
    name: name,
    literal: false,
  );
}

Map<String, ShoppingItem> shoppingItems(
  Map<String, String> plan,
  Recipe? Function(String id) find,
) {
  final items = <String, _Accumulator>{};
  for (final recipeId in plan.values) {
    final recipe = find(recipeId);
    if (recipe == null) continue;
    for (final line in recipe.ingredients) {
      final part = ingredientPart(line);
      final item = items.putIfAbsent(part.key, () => _Accumulator(part));
      item.amount += part.amount;
      item.legacy.add(line.trim().toLowerCase());
    }
  }
  final result = <String, ShoppingItem>{};
  for (final entry in items.entries) {
    final item = entry.value;
    final amount = double.parse(item.amount.toStringAsFixed(8));
    final pluralUnit =
        amount != 1 && const ['cup', 'clove', 'slice'].contains(item.unit)
        ? 's'
        : '';
    final unit = '${item.unit}$pluralUnit';
    final String text;
    if (item.literal) {
      text = amount == 1
          ? item.name
          : '${item.name} × ${formatJsNumber(amount)} recipe portions';
    } else {
      final qty = _numberFromFixed(amount, 3);
      final name = unit.isEmpty && amount != 1
          ? (_pluralNouns[item.name] ?? item.name)
          : item.name;
      text = '$qty ${unit.isNotEmpty ? '$unit ' : ''}$name';
    }
    result[entry.key] = ShoppingItem(
      key: item.key,
      amount: amount,
      unit: item.unit,
      name: item.name,
      literal: item.literal,
      legacy: List.unmodifiable(item.legacy),
      text: text,
    );
  }
  return result;
}
