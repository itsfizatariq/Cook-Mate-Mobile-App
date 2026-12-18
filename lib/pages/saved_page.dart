import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../store.dart';
import '../ui.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final items = store.saved().map(store.find).whereType<Recipe>().toList();
    return SiteScaffold(
      pageKey: 'saved',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Saved recipes',
              desc: 'Keep your favourite meals close.',
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  CmButton(
                    label: 'Browse recipes',
                    secondary: true,
                    onPressed: () => cmGo(context, '/recipes'),
                  ),
                  CmButton(
                    label: 'Share recipe',
                    onPressed: () => cmGo(context, '/share'),
                  ),
                ],
              ),
            ),
            if (items.isNotEmpty)
              CmGrid(children: [for (final r in items) CmRecipeCard(recipe: r)])
            else
              EmptyPanel(
                message: 'No saved recipes yet',
                buttonLabel: 'Browse recipes',
                onPressed: () => cmGo(context, '/recipes'),
              ),
          ],
        ),
      ),
    );
  }
}
