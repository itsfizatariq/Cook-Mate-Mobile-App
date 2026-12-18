import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../seed_data.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class BrowsePage extends StatefulWidget {
  const BrowsePage({super.key});

  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  final TextEditingController _search = TextEditingController();
  String _category = '';
  String _difficulty = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Recipe> _results(AppStore store) {
    final q = _search.text.trim().toLowerCase();
    return store.recipes.where((r) {
      if (_category.isNotEmpty && r.category != _category) return false;
      if (_difficulty.isNotEmpty && r.level != _difficulty) return false;
      final haystack = [
        r.title,
        r.category,
        ...r.ingredients,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  void _clear() {
    _search.clear();
    setState(() {
      _category = '';
      _difficulty = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final phone = isPhone(w);
    final results = _results(store);
    final searchBox = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cmFieldLabel(context, 'Search recipes'),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          style: cmText(c),
          decoration: cmInputDecoration(
            c,
            hintText: 'Search title or ingredients',
          ),
        ),
      ],
    );
    final categoryBox = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cmFieldLabel(context, 'Category'),
        CmDropdown(
          value: _category.isEmpty ? 'All categories' : _category,
          items: ['All categories', ...recipeCategories],
          onChanged: (v) => setState(
            () => _category = v == 'All categories' ? '' : (v ?? ''),
          ),
        ),
      ],
    );
    final difficultyBox = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cmFieldLabel(context, 'Difficulty'),
        CmDropdown(
          value: _difficulty.isEmpty ? 'Any difficulty' : _difficulty,
          items: const ['Any difficulty', ...recipeLevels],
          onChanged: (v) => setState(
            () => _difficulty = v == 'Any difficulty' ? '' : (v ?? ''),
          ),
        ),
      ],
    );
    final clearButton = CmButton(
      label: 'Clear filters',
      secondary: true,
      onPressed: _clear,
    );
    final filters = phone
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchBox,
              const SizedBox(height: 14),
              categoryBox,
              const SizedBox(height: 14),
              difficultyBox,
              const SizedBox(height: 14),
              Align(alignment: Alignment.centerLeft, child: clearButton),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(flex: 2, child: searchBox),
              const SizedBox(width: 14),
              Expanded(child: categoryBox),
              const SizedBox(width: 14),
              Expanded(child: difficultyBox),
              const SizedBox(width: 14),
              clearButton,
            ],
          );
    return SiteScaffold(
      pageKey: 'browse',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Browse recipes',
              desc: 'Find something delicious for your next meal.',
            ),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                CmButton(
                  label: 'Saved recipes',
                  secondary: true,
                  onPressed: () => cmGo(context, '/saved'),
                ),
                CmButton(
                  label: 'Share recipe',
                  onPressed: () => cmGo(context, '/share'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 26),
              child: filters,
            ),
            Text(
              '${results.length} recipe${results.length == 1 ? '' : 's'} found',
              style: cmText(c),
            ),
            const SizedBox(height: 18),
            if (results.isEmpty)
              Text('No matching recipes. Try another search.', style: cmText(c))
            else
              CmGrid(
                children: [for (final r in results) CmRecipeCard(recipe: r)],
              ),
          ],
        ),
      ),
    );
  }
}
