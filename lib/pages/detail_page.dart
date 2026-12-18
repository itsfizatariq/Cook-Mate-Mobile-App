import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../seed_data.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({super.key, required this.recipeId});
  final String? recipeId;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  String _day = 'Monday';
  String _meal = 'Breakfast';

  Future<void> _addToPlan(AppStore store, Recipe recipe) async {
    final key = '$_day|$_meal';
    final existing = store.plan()[key];

    Future<void> add() async {
      final next = Map<String, String>.from(store.plan());
      next[key] = recipe.id;
      store.setPlan(next);
      store.toast('Recipe added to your meal plan.');
    }

    if (existing != null && existing != recipe.id) {
      final ok = await showConfirmDialog(
        context,
        'Replace the recipe already planned for this meal?',
      );
      if (ok) await add();
    } else {
      await add();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final phone = isPhone(w);
    final recipe = store.find(widget.recipeId);
    if (recipe == null) {
      return SiteScaffold(
        pageKey: 'detail',
        child: CmMain(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeading(
                title: 'Recipe not found',
                desc: 'This recipe is no longer available.',
              ),
              EmptyPanel(
                message: 'Choose another recipe',
                buttonLabel: 'Browse recipes',
                onPressed: () => Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/recipes', (route) => false),
              ),
            ],
          ),
        ),
      );
    }
    final saved = store.saved().contains(recipe.id);
    final photo = RecipePhoto(
      recipe: recipe,
      height: phone ? 260 : 390,
      borderRadius: BorderRadius.circular(18),
    );
    final planPanel = CmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add to weekly plan',
            style: cmText(c, size: 20, weight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 16),
          cmFieldLabel(context, 'Day'),
          CmDropdown(
            value: _day,
            items: cookingDays,
            onChanged: (v) => setState(() => _day = v ?? 'Monday'),
          ),
          const SizedBox(height: 18),
          cmFieldLabel(context, 'Meal'),
          CmDropdown(
            value: _meal,
            items: cookingMeals,
            onChanged: (v) => setState(() => _meal = v ?? 'Breakfast'),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CmButton(
                label: 'Add to plan',
                onPressed: () => _addToPlan(store, recipe),
              ),
              CmLink(
                'View plan',
                onTap: () => cmGo(context, '/planner'),
                minHeight: 44,
              ),
            ],
          ),
        ],
      ),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CmTag(recipe.category),
        const SizedBox(height: 10),
        Text(
          recipe.title,
          style: cmText(
            c,
            size: h1SizeFor(w),
            weight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -1.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${recipe.time} minutes · ${recipe.level} · ${recipe.servings} servings',
          style: cmText(c),
        ),
        const SizedBox(height: 18),
        CmButton(
          label: saved ? 'Saved' : 'Save recipe',
          secondary: true,
          icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
          semanticLabel: saved
              ? 'Saved: ${recipe.title}'
              : 'Save recipe: ${recipe.title}',
          onPressed: () => requestToggleSaved(context, store, recipe.id),
        ),
        SizedBox(height: sectionGap(w)),
        planPanel,
      ],
    );
    final top = phone
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [photo, const SizedBox(height: 30), info],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: photo),
              const SizedBox(width: 30),
              Expanded(child: info),
            ],
          );
    final ingredients = CmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ingredients',
            style: cmText(c, size: 28, weight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 16),
          for (final item in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    width: 18,
                    child: Text(
                      '•',
                      style: TextStyle(fontSize: 16, height: 1.6),
                    ),
                  ),
                  Expanded(child: Text(item, style: cmText(c))),
                ],
              ),
            ),
          const SizedBox(height: 14),
        ],
      ),
    );
    final steps = CmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cooking instructions',
            style: cmText(c, size: 28, weight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < recipe.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text('${i + 1}.', style: cmText(c)),
                  ),
                  Expanded(child: Text(recipe.steps[i], style: cmText(c))),
                ],
              ),
            ),
          const SizedBox(height: 14),
        ],
      ),
    );
    final lower = phone
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [ingredients, const SizedBox(height: 30), steps],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ingredients),
              const SizedBox(width: 30),
              Expanded(child: steps),
            ],
          );
    return SiteScaffold(
      pageKey: 'detail',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CmLink(
                '← Browse recipes',
                onTap: () => cmGo(context, '/recipes'),
                minHeight: phone ? 48 : 44,
              ),
            ),
            const SizedBox(height: 18),
            top,
            SizedBox(height: sectionGap(w)),
            lower,
          ],
        ),
      ),
    );
  }
}
