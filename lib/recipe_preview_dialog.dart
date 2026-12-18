import 'package:flutter/material.dart';

import 'models.dart';
import 'recipe_widgets.dart';
import 'theme.dart';
import 'ui.dart';

class RecipePreviewDialog extends StatelessWidget {
  const RecipePreviewDialog({super.key, required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final mq = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 600, maxHeight: mq.height * 0.85),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mq.width <= 360 ? 16 : 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Preview recipe',
                style: cmText(
                  c,
                  size: 28,
                  weight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              RecipePhoto(
                recipe: recipe,
                aspectRatio: 4 / 3,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(height: 16),
              Text(
                recipe.title,
                style: cmText(
                  c,
                  size: 20,
                  weight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${recipe.category} · ${recipe.time} minutes · ${recipe.servings} servings · ${recipe.level}',
                style: cmText(c),
              ),
              const SizedBox(height: 18),
              Text(
                'Ingredients',
                style: cmText(
                  c,
                  size: 20,
                  weight: FontWeight.w700,
                  height: 1.2,
                ),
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
              const SizedBox(height: 16),
              Text(
                'Cooking instructions',
                style: cmText(
                  c,
                  size: 20,
                  weight: FontWeight.w700,
                  height: 1.2,
                ),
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
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  CmButton(
                    label: 'Back to edit',
                    secondary: true,
                    autofocus: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  CmButton(
                    label: 'Publish recipe',
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
