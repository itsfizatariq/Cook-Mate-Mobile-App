import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../seed_data.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final phone = isPhone(w);
    final gap = sectionGap(w);
    final heroText = Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR EVERYDAY COOKING COMPANION',
            style: TextStyle(
              fontSize: phone ? 18 : 20,
              fontWeight: FontWeight.w800,
              color: c.green,
              letterSpacing: 2,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Discover. Plan.\nCook with Ease.',
            style: cmText(
              c,
              size: h1SizeFor(w),
              weight: FontWeight.w700,
              height: 1.2,
              letterSpacing: -1.6,
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 570),
            child: Text(
              'Discover delicious recipes, plan your weekly meals, and make everyday cooking simple and enjoyable.',
              style: cmText(c, size: phone ? 18 : 20, color: c.muted),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CmButton(
                label: 'Explore Recipes',
                onPressed: () => cmGo(context, '/recipes'),
              ),
              CmButton(
                label: 'Plan Your Meals',
                secondary: true,
                onPressed: () => cmGo(context, '/planner'),
              ),
            ],
          ),
        ],
      ),
    );
    final heroPhoto = ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ColoredBox(
          color: c.heroBg,
          child: Image.asset(
            heroPhotoAsset,
            fit: BoxFit.cover,
            alignment: const Alignment(0, 0.30),
            semanticLabel:
                'A dining table with assorted dishes, bread rolls and bowls of food',
            errorBuilder: (_, _, _) =>
                Image.asset(placeholderAsset, fit: BoxFit.cover),
          ),
        ),
      ),
    );
    final hero = phone
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heroText, const SizedBox(height: 24), heroPhoto],
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 530),
            child: Center(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: heroText),
                  SizedBox(width: w <= 1000 ? 24 : 50),
                  Expanded(child: heroPhoto),
                ],
              ),
            ),
          );
    final popular = store.recipes.take(3).toList();
    return SiteScaffold(
      pageKey: 'home',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            hero,
            SizedBox(height: gap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Popular recipes',
                    style: cmText(
                      c,
                      size: 28,
                      weight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
                CmLink(
                  'View all recipes →',
                  onTap: () => cmGo(context, '/recipes'),
                  minHeight: 44,
                ),
              ],
            ),
            const SizedBox(height: 6),
            CmGrid(
              children: [for (final r in popular) CmRecipeCard(recipe: r)],
            ),
            SizedBox(height: gap),
            CmGrid(
              children: [
                _StepPanel(
                  number: '01',
                  title: 'Discover',
                  copy: 'Find recipes for every meal.',
                  link: 'Browse recipes →',
                  onTap: () => cmGo(context, '/recipes'),
                ),
                _StepPanel(
                  number: '02',
                  title: 'Plan',
                  copy: 'Build a weekly menu that works for you.',
                  link: 'Open planner →',
                  onTap: () => cmGo(context, '/planner'),
                ),
                _StepPanel(
                  number: '03',
                  title: 'Shop',
                  copy: 'Turn your meal plan into a grocery checklist.',
                  link: 'Shopping list →',
                  onTap: () => cmGo(context, '/shopping'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPanel extends StatelessWidget {
  const _StepPanel({
    required this.number,
    required this.title,
    required this.copy,
    required this.link,
    required this.onTap,
  });

  final String number;
  final String title;
  final String copy;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return CmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number · $title',
            style: cmText(c, size: 20, weight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 16),
          Text(copy, style: cmText(c)),
          const SizedBox(height: 18),
          CmLink(link, onTap: onTap, minHeight: 44),
        ],
      ),
    );
  }
}
