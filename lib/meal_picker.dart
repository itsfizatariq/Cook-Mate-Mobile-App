import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

String plannerCategory(String? category) {
  final c = (category ?? '').trim().toLowerCase();
  if (const ['breakfast', 'lunch', 'dinner'].contains(c)) {
    return c[0].toUpperCase() + c.substring(1);
  }
  if (const [
    'dessert',
    'desserts',
    'snack',
    'snacks',
    'desserts & snacks',
    'dessert & snack',
    'desserts & snack',
    'dessert & snacks',
  ].contains(c)) {
    return 'Desserts & Snacks';
  }
  return 'Other';
}

class MealPickerDialog extends StatefulWidget {
  const MealPickerDialog({super.key, required this.slotKey});
  final String slotKey;

  @override
  State<MealPickerDialog> createState() => _MealPickerDialogState();
}

class _MealPickerDialogState extends State<MealPickerDialog> {
  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final parts = widget.slotKey.split('|');
    final day = parts.isNotEmpty ? parts[0] : '';
    final meal = parts.length > 1 ? parts[1] : '';
    final selected = store.plan()[widget.slotKey];
    final q = _search.text.trim().toLowerCase();
    final recipes = store.recipes
        .where((r) => r.title.toLowerCase().contains(q))
        .toList();
    final groups = <String>[
      meal,
      ...const [
        'Breakfast',
        'Lunch',
        'Dinner',
        'Desserts & Snacks',
        'Other',
      ].where((g) => g != meal),
    ];
    final ordered = [
      for (final group in groups)
        ...recipes.where((recipe) => plannerCategory(recipe.category) == group),
    ];
    final mq = MediaQuery.sizeOf(context);
    final status = recipes.isEmpty
        ? 'No recipes found'
        : '${recipes.length} recipe${recipes.length == 1 ? '' : 's'} found';

    void choose(String id) {
      if (store.find(id) == null) return;
      Navigator.of(context).pop(id);
    }

    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 540, maxHeight: mq.height - 24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose a recipe',
                      style: cmText(
                        c,
                        size: 24,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Close recipe selector',
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all(
                          Colors.transparent,
                        ),
                        foregroundColor: WidgetStateProperty.all(c.brand),
                        side: WidgetStateProperty.all(
                          BorderSide(color: c.brand, width: 2),
                        ),
                        shape: WidgetStateProperty.all(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        minimumSize: WidgetStateProperty.all(
                          const Size(44, 44),
                        ),
                        padding: WidgetStateProperty.all(
                          const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        elevation: WidgetStateProperty.all(0),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      child: Text(
                        '×',
                        style: cmText(
                          c,
                          size: 24,
                          weight: FontWeight.w600,
                          color: c.brand,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('$day · $meal', style: cmText(c, color: c.muted)),
              const SizedBox(height: 8),
              Text(
                'Search recipes',
                style: cmText(c, weight: FontWeight.w600, height: 1.3),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _search,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: cmText(c),
                onChanged: (_) {
                  setState(() {});
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                },
                onSubmitted: (_) {
                  if (ordered.isNotEmpty) choose(ordered.first.id);
                },
                decoration: cmInputDecoration(
                  c,
                  hintText: 'Search by recipe name',
                ),
              ),
              const SizedBox(height: 8),
              Text(status, style: cmText(c, size: 14, color: c.muted)),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final group in groups)
                        ..._group(group, recipes, selected, meal, choose),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _group(
    String group,
    List<Recipe> recipes,
    String? selected,
    String meal,
    ValueChanged<String> choose,
  ) {
    final c = context.cm;
    final members = recipes
        .where((r) => plannerCategory(r.category) == group)
        .toList();
    if (members.isEmpty) return const [];
    return [
      Container(
        margin: const EdgeInsets.only(top: 8, bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.tagBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: group,
                style: cmText(
                  c,
                  size: 16,
                  weight: FontWeight.w700,
                  color: c.green,
                  height: 1.5,
                ),
              ),
              if (group == meal)
                TextSpan(
                  text: ' Recommended',
                  style: cmText(
                    c,
                    size: 15,
                    weight: FontWeight.w600,
                    color: c.green,
                    height: 1.5,
                  ),
                ),
            ],
          ),
        ),
      ),
      for (final r in members)
        _PickerOption(
          recipe: r,
          selected: r.id == selected,
          onTap: () => choose(r.id),
        ),
    ];
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.recipe,
    required this.selected,
    required this.onTap,
  });
  final Recipe recipe;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Semantics(
        button: true,
        selected: selected,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            hoverColor: c.background,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? c.tagBg : c.surface,
                border: Border.all(color: selected ? c.green : c.controlBorder),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      recipe.title,
                      style: cmText(c, weight: FontWeight.w600, color: c.text),
                    ),
                  ),
                  if (selected)
                    Text(
                      '✓ Selected',
                      style: cmText(c, size: 15, color: c.green),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
