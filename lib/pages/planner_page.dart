import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../meal_picker.dart';
import '../models.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../seed_data.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  Future<void> _openPicker(String slotKey) async {
    final choice = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(
        alpha: context.cm.isDark ? 0.62 : 0.47,
      ),
      builder: (_) => MealPickerDialog(slotKey: slotKey),
    );
    if (!mounted || choice == null) return;
    final store = AppScope.read(context);
    if (store.find(choice) == null) return;
    final old = store.plan()[slotKey];
    if (old == choice) return;

    Future<void> update() async {
      if (store.find(choice) == null) {
        store.toast('This recipe is no longer available.', error: true);
        return;
      }
      final next = Map<String, String>.from(store.plan());
      next[slotKey] = choice;
      store.setPlan(next);
      store.toast('Meal plan updated.');
    }

    if (old != null) {
      final ok = await showConfirmDialog(context, 'Replace this planned meal?');
      if (ok) await update();
    } else {
      await update();
    }
  }

  Future<void> _removeSlot(String slotKey) async {
    final ok = await showConfirmDialog(
      context,
      'Remove this meal from your plan?',
    );
    if (ok && mounted) AppScope.read(context).removeMeals([slotKey]);
  }

  Future<void> _clearWeek() async {
    final ok = await showConfirmDialog(
      context,
      'Remove all meals from this week?',
    );
    if (ok && mounted) {
      final store = AppScope.read(context);
      store.removeMeals(store.plan().keys.toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final phone = isPhone(w);
    final plan = store.plan();
    return SiteScaffold(
      pageKey: 'planner',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Weekly meal planner',
              desc:
                  'Choose meals for each day. Your shopping list updates automatically.',
            ),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                CmButton(
                  label: 'View shopping list',
                  onPressed: () => cmGo(context, '/shopping'),
                ),
                CmButton(
                  label: 'Clear week',
                  secondary: true,
                  onPressed: _clearWeek,
                ),
              ],
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = phone
                    ? 1
                    : ((constraints.maxWidth + 10) / 280).floor().clamp(1, 7);
                final itemWidth = cols == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 10 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final day in cookingDays)
                      SizedBox(
                        width: itemWidth,
                        child: _DayCard(
                          day: day,
                          plan: plan,
                          store: store,
                          onPick: _openPicker,
                          onRemove: _removeSlot,
                          onOpenRecipe: (id) => cmGo(
                            context,
                            '/recipe?id=${Uri.encodeQueryComponent(id)}',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.plan,
    required this.store,
    required this.onPick,
    required this.onRemove,
    required this.onOpenRecipe,
  });

  final String day;
  final Map<String, String> plan;
  final AppStore store;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onOpenRecipe;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    final padding = w <= 360 ? 14.0 : (w <= 680 ? 18.0 : 12.0);
    return CmCard(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            day,
            style: cmText(
              c,
              size: 20,
              weight: FontWeight.w700,
              height: 1.3,
              color: c.brand,
            ),
          ),
          const SizedBox(height: 16),
          for (final meal in cookingMeals)
            _MealSlot(
              day: day,
              meal: meal,
              slotKey: '$day|$meal',
              recipe: store.find(plan['$day|$meal']),
              onPick: () => onPick('$day|$meal'),
              onRemove: () => onRemove('$day|$meal'),
              onOpenRecipe: onOpenRecipe,
            ),
        ],
      ),
    );
  }
}

class _MealSlot extends StatelessWidget {
  const _MealSlot({
    required this.day,
    required this.meal,
    required this.slotKey,
    required this.recipe,
    required this.onPick,
    required this.onRemove,
    required this.onOpenRecipe,
  });

  final String day;
  final String meal;
  final String slotKey;
  final Recipe? recipe;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final ValueChanged<String> onOpenRecipe;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    final r = recipe;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            meal,
            style: cmText(c, weight: FontWeight.w600, color: c.text),
          ),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            label: '$day $meal: ${r?.title ?? 'Not planned'}',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: InkWell(
                onTap: onPick,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.controlBorder, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r?.title ?? 'Not planned',
                          style: cmText(
                            c,
                            size: 14,
                            weight: FontWeight.w600,
                            color: c.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.expand_more, size: 18, color: c.brand),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (r != null) ...[
            const SizedBox(height: 10),
            RecipePhoto(
              recipe: r,
              aspectRatio: 4 / 3,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: CmLink(
                'View recipe',
                minHeight: w <= 760 ? 48 : 44,
                onTap: () => onOpenRecipe(r.id),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: CmButton(
                label: 'Remove',
                small: true,
                secondary: true,
                semanticLabel: 'Remove $day $meal',
                onPressed: onRemove,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
