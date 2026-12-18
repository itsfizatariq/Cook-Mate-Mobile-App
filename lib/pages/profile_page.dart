import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../form_ui.dart';
import '../models.dart';
import '../navigation.dart';
import '../recipe_widgets.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import '../validation.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final TextEditingController _name = TextEditingController();
  String? _loadedFor;
  bool _attempted = false;
  Map<String, String> _errors = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = AppScope.of(context);
    if (_loadedFor != store.userId) {
      _loadedFor = store.userId;
      _name.text = store.userDisplayName;
      _attempted = false;
      _errors = {};
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final store = AppScope.read(context);
    final errors = validateFields(
      values: {'name': _name.text},
      fields: const [profileNameField],
      serverErrors: _errors,
    );
    setState(() {
      _attempted = true;
      _errors = {};
    });
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    final trimmed = _name.text.trim();
    _name.text = trimmed;
    store.saveProfileName(trimmed);
  }

  void _logout() {
    final store = AppScope.read(context);
    store.switchAccount(null);
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Future<void> _confirmDelete(AppStore store, Recipe recipe) async {
    final ok = await showConfirmDialog(
      context,
      'Delete “${recipe.title}”? It will also be removed from saved recipes and the meal plan. You can undo this shortly after deletion.',
    );
    if (ok) store.deleteRecipe(recipe.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final store = AppScope.of(context);
    final user = store.user;
    final visibleErrors = _attempted
        ? _computeNameErrors()
        : <String, String>{};
    final mine = store.customRecipes
        .where((r) => store.owned(r.id) != null)
        .toList();
    return SiteScaffold(
      pageKey: 'profile',
      child: CmMain(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              title: 'Your profile',
              desc: 'Manage your local account and recipes.',
            ),
            if (user != null)
              CmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CmRequiredNote(),
                    CmValidationSummary(
                      errors: visibleErrors,
                      fields: const [profileNameField],
                    ),
                    cmFieldLabel(context, 'Name', required: true),
                    TextField(
                      controller: _name,
                      maxLength: 80,
                      onChanged: (_) => setState(() => _errors = {}),
                      style: cmText(c),
                      decoration: cmInputDecoration(
                        c,
                        errorText: visibleErrors['name'],
                      ).copyWith(counterText: ''),
                    ),
                    const SizedBox(height: 18),
                    Text('Email: ${user['email']}', style: cmText(c)),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CmButton(
                          label: 'Save profile',
                          onPressed: _saveProfile,
                        ),
                        CmButton(
                          label: 'Log out',
                          secondary: true,
                          onPressed: _logout,
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              CmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('You are browsing as a guest.', style: cmText(c)),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CmButton(
                          label: 'Login',
                          onPressed: () => cmGo(context, '/login'),
                        ),
                        CmLink(
                          'Sign up',
                          minHeight: 44,
                          onTap: () => cmGo(context, '/signup'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 22),
            _AppearanceCard(
              current: store.themeMode,
              onChanged: store.setThemeMode,
            ),
            const SizedBox(height: 48),
            Text(
              'Help & About',
              style: cmText(c, size: 28, weight: FontWeight.w700, height: 1.2),
            ),
            const SizedBox(height: 16),
            Text(
              'Read about CookMate and find answers to common questions.',
              style: cmText(c, color: c.muted),
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: CmButton(
                label: 'Help & About',
                secondary: true,
                onPressed: () => cmGo(context, '/help'),
              ),
            ),
            const SizedBox(height: 48),
            Text(
              'My Recipes',
              style: cmText(c, size: 28, weight: FontWeight.w700, height: 1.2),
            ),
            const SizedBox(height: 16),
            Text(
              'Manage the recipes you have shared with CookMate.',
              style: cmText(c, color: c.muted),
            ),
            const SizedBox(height: 18),
            if (mine.isNotEmpty)
              CmGrid(
                children: [
                  for (final recipe in mine)
                    _MyRecipeCard(
                      recipe: recipe,
                      onDelete: () => _confirmDelete(store, recipe),
                    ),
                ],
              )
            else
              EmptyPanel(
                message: user != null
                    ? 'No uploaded recipes yet. Share your first recipe to see it here.'
                    : 'Log in to manage recipes you share.',
                buttonLabel: 'Share Recipe',
                onPressed: () => cmGo(context, '/share'),
              ),
          ],
        ),
      ),
    );
  }

  Map<String, String> _computeNameErrors() {
    return validateFields(
      values: {'name': _name.text},
      fields: const [profileNameField],
      serverErrors: _errors,
    );
  }
}

class _ThemeChoice {
  const _ThemeChoice(this.mode, this.label, this.icon);
  final ThemeMode mode;
  final String label;
  final IconData icon;
}

const _themeChoices = [
  _ThemeChoice(ThemeMode.system, 'System', Icons.brightness_auto_rounded),
  _ThemeChoice(ThemeMode.light, 'Light', Icons.light_mode_rounded),
  _ThemeChoice(ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
];

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.current, required this.onChanged});
  final ThemeMode current;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return CmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Appearance',
            style: cmText(c, size: 20, weight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a theme for CookMate on this device.',
            style: cmText(c, size: 15, color: c.muted),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < _themeChoices.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _ThemeTile(
                    choice: _themeChoices[i],
                    selected: current == _themeChoices[i].mode,
                    onTap: () => onChanged(_themeChoices[i].mode),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            "System follows your phone's appearance setting.",
            style: cmText(c, size: 13, color: c.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  final _ThemeChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final fg = selected ? c.onBrand : c.text;
    return Semantics(
      key: Key('theme-option-${choice.mode.name}'),
      button: true,
      selected: selected,
      label: '${choice.label} theme',
      child: ExcludeSemantics(
        child: Material(
          color: selected ? c.brand : c.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: selected ? c.brand : c.line, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    choice.icon,
                    size: 22,
                    color: selected ? c.onBrand : c.muted,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    choice.label,
                    style: cmText(
                      c,
                      size: 13,
                      weight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: fg,
                      height: 1.2,
                    ),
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

class _MyRecipeCard extends StatelessWidget {
  const _MyRecipeCard({required this.recipe, required this.onDelete});
  final Recipe recipe;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    return CmCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RecipePhoto(
            recipe: recipe,
            height: isPhone(w) ? 220 : 210,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CmTag(recipe.category),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => cmGo(
                    context,
                    '/recipe?id=${Uri.encodeQueryComponent(recipe.id)}',
                  ),
                  borderRadius: BorderRadius.circular(4),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        recipe.title,
                        style: cmText(
                          c,
                          size: 20,
                          weight: FontWeight.w700,
                          height: 1.3,
                          color: c.brand,
                          underline: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${recipe.time} minutes · Published by you',
                  style: cmText(c, color: c.muted),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    CmButton(
                      label: 'Edit',
                      small: true,
                      icon: const Icon(Icons.edit_outlined),
                      semanticLabel: 'Edit ${recipe.title}',
                      onPressed: () => cmGo(
                        context,
                        '/share?edit=${Uri.encodeQueryComponent(recipe.id)}',
                      ),
                    ),
                    CmButton(
                      label: 'Delete',
                      small: true,
                      secondary: true,
                      icon: const Icon(Icons.delete_outline),
                      semanticLabel: 'Delete ${recipe.title}',
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
